# Smart Barangay Backend — Design

- **Date:** 2026-06-04
- **Status:** Approved (ready for implementation plan)
- **Author:** Claude (brainstorming session)
- **Reference architecture:** `UniversalAppLGUProject/bataan_lgu/backend`

## 1. Context

The `smart_barangay` Flutter app (STRAT360 Smart Barangay) is already built to talk to a
bataan_lgu-style serverless backend, but no backend exists yet. Its networking layer
(`lib/core/network/api_client.dart`) already implements the exact SAM multipart pattern:

- All app requests POST **multipart/form-data to `/`** with `endpoint`, `token`, `db_name` fields
  (`AppConfig.loginPath == '/'`, `AppConfig.postPath == '/'`).
- A static **app token** `1234567890123smart_barangay_app_token` is sent on every request.
- `db_name` is `smart_barangay_360_db`.
- Base URL is a placeholder: `https://example.invalid` (`AppConfig.apiBaseUrl`).
- After login, a JWT is injected as `Authorization: Bearer <jwt>`, and a `401` triggers a
  refresh against **`POST /auth/refresh-token`** (JSON `{refresh_token}` → `{access_token}`).

The app token maps precisely onto bataan's `check_token`, which compares `token[13:]`
(`1234567890123` is exactly 13 chars → remainder is `smart_barangay_app_token`). This app
was deliberately built against the bataan backend contract.

This spec defines a backend that mirrors bataan_lgu's **architecture** while scoping the
**endpoints** to what the barangay app actually needs.

## 2. Goals / Non-goals

### Goals
- Replicate bataan's backend structure: AWS SAM, Python 3.12 Lambda monolith router, MySQL
  with idempotent migrations, and the `db.py` / `auth.py` / `parse.py` / `s3.py` helper set.
- Implement only the endpoints the app calls: `login`, refresh, `get_dashboard`,
  `submit_clearance`, `submit_barangay_id`, plus two supporting `list_*` status endpoints.
- AWS specifics are CloudFormation **parameters with placeholders** — nothing real hardcoded.
- The backend also runs against a **local MySQL** for development, with a local-filesystem
  fallback for file uploads (no S3 required offline).
- Pre-seed sample residents so `login` works end-to-end without an admin portal.

### Non-goals (YAGNI — not referenced by the barangay app)
KYC / Rekognition, Gemini ID-scan, jobs / PESO, business permits, card registrations,
incident reports, legal consultations, medicines, social services, PayMongo, SMS / OTP,
and AI assistants. The helper pattern is identical to bataan's, so any of these can be added
later as a new endpoint module + migration.

## 3. Decisions (locked during brainstorming)

| Decision | Choice | Rationale |
|---|---|---|
| Endpoint scope | Mirror architecture, implement only endpoints the app calls | Barangay ≠ LGU; the app uses ~6 of bataan's ~58 endpoints |
| AWS infrastructure | Parameterized placeholders + local MySQL | No real AWS resources to bake in; must be runnable locally |
| User accounts | Pre-seeded sample residents, no public signup | Residents are provisioned by a barangay admin/portal (out of scope) |
| Database topology | **Single DB** `smart_barangay_360_db` | bataan's global-auth + tenant split is unnecessary for one barangay |
| Identity model | App-token gate **plus** JWT bearer for per-user identity | App already issues/consumes JWT + has a 401-refresh interceptor |

## 4. Architecture

```
smart_barangay/backend/
├── template.yaml                    # SAM template — parameterized, no hardcoded AWS IDs
├── README.md                        # deploy + local-dev guide
├── functions/
│   └── smart_barangay_main/
│       ├── lambda_function.py       # router: POST / (multipart) + POST /auth/refresh-token (JSON)
│       ├── requirements.txt         # pymysql, boto3, requests-toolbelt, PyJWT
│       ├── endpoints/
│       │   ├── __init__.py
│       │   ├── auth.py              # login, refresh_token
│       │   ├── dashboard.py         # get_dashboard
│       │   ├── clearance.py         # submit_clearance, list_clearance_requests
│       │   └── barangay_id.py       # submit_barangay_id, list_barangay_id_applications
│       └── helpers/
│           ├── __init__.py
│           ├── db.py                # pooled pymysql connection (bataan pattern)
│           ├── auth.py              # check_token, ok/fail/require, JWT issue/verify, MPIN hash
│           ├── parse.py             # multipart parser (requests_toolbelt)
│           └── s3.py                # uploads (+ local-dir fallback when no AWS creds)
└── database/
    ├── .env.example
    ├── .gitignore
    ├── apply-migrations.ps1 / .sh
    ├── README.md
    └── migrations/
        ├── 001_app_operations_and_users.sql
        ├── 002_dashboard.sql
        ├── 003_clearance_requests.sql
        └── 004_barangay_id_applications.sql
```

### 4.1 Request flow

1. **`POST /`** (multipart): `parse_event` → read `endpoint`, `token`, `db_name` →
   `check_token` validates the app token → for protected endpoints, verify
   `Authorization: Bearer <jwt>` and inject the resolved `user_id` into the handler input →
   dispatch via the `ROUTES` dict → JSON response (Lambda-proxy shape, `Content-Type: application/json`).
2. **`POST /auth/refresh-token`** (JSON `{refresh_token}`): the same Lambda branches on
   `event` path → validate the refresh token row in DB (not expired) → issue a new JWT →
   return `{access_token}`.
3. An invalid/expired JWT on a protected endpoint returns **401**, which triggers the app's
   existing refresh interceptor.

### 4.2 Handler signature (bataan-faithful)

```python
def handler(cur, data, files, ts):
    # cur   : pymysql DictCursor on the resolved db_name
    # data  : dict of form fields (+ injected `_user_id` for protected endpoints)
    # files : list of {'field_name', 'filename', 'content'(BytesIO)}
    # ts    : Philippine-time 'YYYY-MM-DD HH:MM:SS'
    # returns ok(...) / fail(...)
```

`ROUTES = { 'login': auth.login, 'get_dashboard': dashboard.get_dashboard, ... }` —
adding an endpoint is one dict entry + one function, exactly like bataan.

## 5. Endpoints

All responses are JSON. Success envelopes use `{'status': true, ...}`; failures use
`fail(msg, code)` → `{'status': false, 'message': msg}`. Field names below are the
**backend contract** (snake_case), chosen to map 1:1 from the app's entity fields so
un-mocking the cubits is mechanical.

### 5.1 `login` (app-token gated)
- **In:** `username`, `mpin`
- **Logic:** look up `app_users` by `username`; verify `mpin` against `mpin_hash` + `mpin_salt`
  (PBKDF2-SHA256, constant-time compare); on success issue a JWT (HS256, `APP_SECRET`,
  payload `{sub: user_profile_id, exp}`) and an opaque refresh token stored in
  `app_refresh_tokens`.
- **Out (keys the app reads — see `auth_repository_impl.dart`):**
  ```json
  { "status": true, "message": "Login successful",
    "jwt": "<access_token>", "refresh_token": "<opaque>",
    "user_profile_id": "<id>",
    "data": { "id": "...", "username": "...", "first_name": "...", "last_name": "...",
              "email": "...", "contact_number": "...", "is_verified": false } }
  ```
- **Failure:** invalid credentials → `fail('Invalid username or MPIN', 401)`.

### 5.2 `POST /auth/refresh-token` (JSON, refresh-token gated)
- **In:** `{ "refresh_token": "<opaque>" }`
- **Out:** `{ "access_token": "<new jwt>" }` (200) or `401` if missing/expired/unknown.

### 5.3 `get_dashboard` (JWT)
- **In:** — (user resolved from JWT)
- **Out:**
  ```json
  { "status": true, "user_name": "Henry", "is_verified": false,
    "updates":   [ { "id": "u1", "title": "...", "image_url": null } ],
    "documents": [ { "id": "barangay_clearance", "label": "Barangay Clearance", "tint": "peach" },
                   { "id": "certificate_of_residency", "label": "Certificate of Residency", "tint": "blue" },
                   { "id": "certificate_of_indigency", "label": "Certificate of Indigency", "tint": "pink" },
                   { "id": "barangay_certification", "label": "Barangay Certification", "tint": "green" } ] }
  ```
  `tint` ∈ {peach, blue, pink, green} to match the app's `DocumentTint` enum.

### 5.4 `submit_clearance` (JWT)
- **In (maps from `ClearanceApplication`):** `requester_type`, `purpose`, `years_of_residency`,
  `relationship`, `first_name`, `middle_name`, `last_name`, `sex`, `civil_status`,
  `date_of_birth` (YYYY-MM-DD), `place_of_birth`, `email`, `contact_number`, `region`,
  `province`, `district`, `city`, `barangay`, `street_address`.
- **Logic:** generate a 12-digit `application_number` (collision-checked, bataan's
  `generate_number_id` pattern); insert into `app_clearance_requests` with `status='PENDING'`.
- **Out:** `{ "status": true, "application_number": "BC############",
  "document_type": "Barangay Clearance", "submission_date": "<ISO>" }`.

### 5.5 `submit_barangay_id` (JWT, multipart with files)
- **In (maps from `BarangayIdApplication`):** `first_name`, `middle_name`, `last_name`, `sex`,
  `civil_status`, `date_of_birth`, `place_of_birth`, `nationality`, `email`, `contact_number`,
  `street_address`, `sitio_purok`, `barangay`, `years_of_residency`, `occupation`,
  `blood_type`, `emergency_contact_name`, `emergency_contact_number`, `emergency_relationship`.
- **Files (field names):** `applicant_photo`, `government_id`, `proof_of_residency`,
  `birth_certificate`. `applicant_photo` + `government_id` required (matches
  `requiredDocsComplete`); the other two optional.
- **Logic:** upload files via `s3.py` (or local dir offline) → store URLs; insert into
  `app_barangay_id_applications` with `status='PENDING'`.
- **Out:** `{ "status": true, "application_number": "BID############",
  "document_type": "Barangay ID", "submission_date": "<ISO>" }`.

### 5.6 `list_clearance_requests` / `list_barangay_id_applications` (JWT) — supporting
- **In:** — (user from JWT)
- **Out:** `{ "status": true, "data": [ { ...serialized row... } ] }`, newest first.

## 6. Database — `smart_barangay_360_db`

Single MySQL database, `utf8mb4_unicode_ci`. Migrations are idempotent
(`CREATE TABLE IF NOT EXISTS`, `INSERT ... ON DUPLICATE KEY UPDATE`) and applied in numeric
order by `apply-migrations.ps1` / `.sh` (bataan convention).

### 001_app_operations_and_users.sql
- `app_user_operations_tbl(value_type, value, ...)` — seeds the app token row
  (`value_type='token'`, `value='smart_barangay_app_token'`). Mirrors bataan's `check_token`.
- `app_users(id PK, username UNIQUE, mpin_hash, mpin_salt, first_name, middle_name, last_name,
  sex, civil_status, date_of_birth, email, contact_number, street_address, sitio_purok,
  barangay, is_verified TINYINT DEFAULT 0, registration_id /*FCM*/, status, created_at,
  updated_at)`. **Seeds 1–2 sample residents** (e.g. `henry` / MPIN `1234`, PBKDF2-hashed).
- `app_refresh_tokens(id PK, user_id FK, token UNIQUE, expires_at, created_at)`.

### 002_dashboard.sql
- `app_updates(id PK, title, body, image_url, posted_at, status)` — seeds a few news items.
- `app_documents_catalog(doc_key PK, label, tint, enabled TINYINT DEFAULT 1, sort_order)` —
  seeds the 4 documents (`barangay_clearance`/peach, `certificate_of_residency`/blue,
  `certificate_of_indigency`/pink, `barangay_certification`/green).

### 003_clearance_requests.sql
- `app_clearance_requests(id PK, application_number UNIQUE, user_id FK, requester_type, purpose,
  years_of_residency, relationship, first_name, middle_name, last_name, sex, civil_status,
  date_of_birth, place_of_birth, email, contact_number, region, province, district, city,
  barangay, street_address, status DEFAULT 'PENDING', created_at)`. Index on `(user_id, status)`.

### 004_barangay_id_applications.sql
- `app_barangay_id_applications(id PK, application_number UNIQUE, user_id FK, first_name,
  middle_name, last_name, sex, civil_status, date_of_birth, place_of_birth, nationality, email,
  contact_number, street_address, sitio_purok, barangay, years_of_residency, occupation,
  blood_type, emergency_contact_name, emergency_contact_number, emergency_relationship,
  applicant_photo_url, government_id_url, proof_of_residency_url, birth_certificate_url,
  status DEFAULT 'PENDING', created_at)`. Index on `(user_id, status)`.

## 7. Helpers (mirror bataan)

- **`db.py`** — `get_conn(db)` with a warm-Lambda connection cache + `ping(reconnect=True)`;
  `now_ph()`, `sanitize()`, `serialize_row()`, `generate_number_id(cur, table, prefix)`.
  Reads `DB_HOST` / `DB_USER` / `DB_PASSWORD` / `DB_NAME` from env.
- **`auth.py`** — `check_token(token, db)` (app-token gate, `token[13:]` compare); `ok()`,
  `fail()`, `require()`; `issue_jwt(user_id)`, `verify_jwt(bearer)` (PyJWT HS256 over
  `APP_SECRET`); `hash_mpin()` / `verify_mpin()` (PBKDF2-SHA256, from bataan's `common_utils`);
  refresh-token create/validate helpers.
- **`parse.py`** — `parse_event(event)` → `(data, files)` (base64 + multipart via
  `requests_toolbelt`), copied from bataan.
- **`s3.py`** — `upload_files_from_list(files, prefix, user_id)` → `{field_name: url}`;
  **local fallback**: when AWS creds are absent (or `LOCAL_UPLOADS_DIR` set), write to a local
  dir and return a `file://`-style path, so Barangay ID uploads work offline.

## 8. Deployment & local development

### template.yaml (parameterized)
- Parameters: `DbHost`, `DbUser`, `DbPassword` (NoEcho), `DbName` (default
  `smart_barangay_360_db`), `AppSecret` (NoEcho, JWT signing), `S3BucketName`, optional
  `LambdaLayerArn`.
- One function `SmartBarangayMainFunction` (Python 3.12, 512 MB, timeout 30 s) with two API
  events: `POST /` and `POST /auth/refresh-token`. CORS: methods `POST,OPTIONS`, headers
  `Content-Type,Authorization`, origin `*`.
- Dependencies bundled via `requirements.txt` (`sam build`) — **self-contained**, no
  dependency on a pre-existing Lambda layer (the optional `LambdaLayerArn` param is available
  if the user later wants one).

### Local dev
- Point `db.py` at a local MySQL (via `.env`), run `apply-migrations.ps1`, then invoke the
  handler with synthetic events.
- `s3.py` local fallback means no AWS account is needed to exercise uploads.

### Verification (definition of done)
- Run migrations against a local MySQL and confirm seeded tables/rows exist.
- Invoke `lambda_handler` with synthetic events for `login` (valid + invalid MPIN),
  `get_dashboard`, `submit_clearance`, and `submit_barangay_id` (with a dummy file), asserting
  the documented response shapes and that rows are persisted.

## 9. App wiring (mostly follow-up)

- **Required now:** set `AppConfig.apiBaseUrl` to the deployed/local URL.
- **Follow-up (optional, app-side):** the dashboard, clearance, and Barangay ID cubits are
  currently in-memory/mocked (only `login` calls the backend today). Un-mocking them to call
  `get_dashboard` / `submit_clearance` / `submit_barangay_id`, and persisting `refresh_token`
  at login (the repository currently saves `jwt` + `user_profile_id` only), are small app-side
  changes. The backend contract above is shaped to make that wiring mechanical. This spec's
  deliverable is the **backend**; app wiring will be confirmed separately.

## 10. Open questions / risks
- The seeded sample MPIN (`1234`) is for local/dev only and must not ship to production —
  documented in the migration and README.
- `APP_SECRET` must be supplied at deploy; there is no default (fail-closed).
- File uploads in production require a real S3 bucket + Lambda S3 permissions; the local
  fallback is dev-only.
