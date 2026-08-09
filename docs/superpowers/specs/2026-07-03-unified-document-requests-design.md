# Unified Document Requests Table — Design

## Problem

Four backend tables (`app_certificate_barangay`, `app_certificate_indigency`, `app_certificate_residency`, `app_clearance_requests`) are byte-for-byte identical in schema (24 columns each) — they only differ by table name, the `application_number` prefix used (BCT/CI/CR/BC), and the `service_type` label mirrored into `app_transaction_history`. No foreign keys reference any of them. This duplication makes schema changes 4x the work and offers no benefit. Consolidate into a single table.

## Design

### Schema: `app_document_requests`

New migration `backend/database/migrations/014_app_document_requests.sql`:

```sql
CREATE TABLE app_document_requests (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  application_number VARCHAR(40) NOT NULL UNIQUE,
  user_id BIGINT NOT NULL,
  document_type VARCHAR(20) NOT NULL,   -- 'CLEARANCE' | 'INDIGENCY' | 'RESIDENCY' | 'BARANGAY_CERT'
  requester_type VARCHAR(60) DEFAULT NULL,
  purpose VARCHAR(120) DEFAULT NULL,
  years_of_residency VARCHAR(20) DEFAULT NULL,
  relationship VARCHAR(40) DEFAULT NULL,
  first_name VARCHAR(100) DEFAULT '',
  middle_name VARCHAR(100) DEFAULT '',
  last_name VARCHAR(100) DEFAULT '',
  sex VARCHAR(10) DEFAULT NULL,
  civil_status VARCHAR(20) DEFAULT NULL,
  date_of_birth DATE DEFAULT NULL,
  place_of_birth VARCHAR(150) DEFAULT '',
  email VARCHAR(150) DEFAULT '',
  contact_number VARCHAR(30) DEFAULT '',
  region VARCHAR(80) DEFAULT NULL,
  province VARCHAR(80) DEFAULT NULL,
  district VARCHAR(80) DEFAULT NULL,
  city VARCHAR(120) DEFAULT NULL,
  barangay VARCHAR(120) DEFAULT NULL,
  street_address VARCHAR(255) DEFAULT '',
  status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  KEY idx_user_status (user_id, status),
  KEY idx_user_type (user_id, document_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

Same migration file also:
1. Backfills existing rows: `INSERT INTO app_document_requests (application_number, user_id, document_type, requester_type, purpose, years_of_residency, relationship, first_name, middle_name, last_name, sex, civil_status, date_of_birth, place_of_birth, email, contact_number, region, province, district, city, barangay, street_address, status, created_at) SELECT application_number, user_id, 'CLEARANCE', ... FROM app_clearance_requests` — one such `INSERT ... SELECT` per old table, with the literal `document_type` value set per source table (`'CLEARANCE'` for `app_clearance_requests`, `'INDIGENCY'` for `app_certificate_indigency`, `'RESIDENCY'` for `app_certificate_residency`, `'BARANGAY_CERT'` for `app_certificate_barangay`).
2. Drops the four old tables: `DROP TABLE app_clearance_requests, app_certificate_indigency, app_certificate_residency, app_certificate_barangay;`

`backend/database/smart_barangay_360_db.sql` (the full schema dump used for fresh DB setup) is updated to match: the four old `CREATE TABLE` blocks (and their indexes/AUTO_INCREMENT entries) are replaced with the single `app_document_requests` definition, so a fresh install produces the same end state as running all migrations.

### Backend (`backend/functions/smart_barangay_main/`)

The 4 existing endpoint files and their action names (`submit_clearance`, `list_clearance_requests`, `submit_certificate_indigency`, `list_certificate_indigency_requests`, `submit_certificate_residency`, `list_certificate_residency_requests`, `submit_certificate_barangay`, `list_certificate_barangay_requests`) stay as-is — no routing changes in `lambda_function.py`. Each file changes internally:

- `endpoints/clearance.py`: INSERT/SELECT target `app_document_requests` instead of `app_clearance_requests`; INSERT includes `document_type='CLEARANCE'`; `generate_number_id(cur, "app_document_requests", prefix="BC")`.
- `endpoints/certificate_indigency.py`: same pattern, `document_type='INDIGENCY'`, prefix `CI`.
- `endpoints/certificate_residency.py`: same pattern, `document_type='RESIDENCY'`, prefix `CR`.
- `endpoints/certificate_barangay.py`: same pattern, `document_type='BARANGAY_CERT'`, prefix `BCT`.

**List-endpoint fix required by the merge**: each `list_*` handler currently runs `SELECT * FROM <table> WHERE user_id=%s ORDER BY created_at DESC`. Since all four types now live in one table, this must become `SELECT * FROM app_document_requests WHERE user_id=%s AND document_type=%s ORDER BY created_at DESC` (with the type hardcoded per file) — otherwise a user listing e.g. "my clearance requests" would see indigency/residency/barangay-cert rows mixed in too.

`application_number` prefixes (BC/CI/CR/BCT) are kept as-is. `generate_number_id`'s collision check now queries the shared table for the exact random number+prefix string — collisions across the whole table are still astronomically unlikely (12 random digits), so no scoping by `document_type` is needed there.

The 4 corresponding test files (`tests/test_endpoint_clearance.py`, `tests/test_endpoint_certificate_indigency.py`, `tests/test_endpoint_certificate_residency.py`, `tests/test_endpoint_certificate_barangay.py`) are updated to assert against `app_document_requests` with the correct `document_type`, including a check that list endpoints don't leak other types.

### Flutter

No changes. Each feature's remote datasource (`ClearanceRemoteDataSource`, `CertificationRemoteDataSource`, `IndigencyRemoteDataSource`, `ResidencyRemoteDataSource`) calls the same action names as before; the merge is entirely behind those actions.

### Out of scope

- No changes to `app_transaction_history` or its mirroring logic — it already stores `application_number` + `service_type` independently of the source table.
- No admin/reporting code references the 4 old tables directly (confirmed via search), so nothing else needs updating.
