# Smart Barangay Backend

AWS SAM serverless backend for the STRAT360 Smart Barangay app. Mirrors the
`bataan_lgu` backend architecture, scoped to the endpoints this app calls.

## Architecture
- Single Python 3.12 Lambda (`functions/smart_barangay_main/`) routing multipart
  `POST /` by an `endpoint` field, plus JSON `POST /auth/refresh-token`.
- App-token gate (`check_token`) + per-user JWT bearer.
- Single MySQL DB `smart_barangay_360_db` (see `database/`).
- File uploads → S3 (local-dir fallback for offline dev).

## Endpoints
`login`, `register`, `otp_send`, `otp_send_channel`, `otp_send_reset`,
`otp_validation`, `reset_mpin`, `get_dashboard`, `submit_clearance`,
`list_clearance_requests`, `submit_barangay_id`, `list_barangay_id_applications`,
and `POST /auth/refresh-token`.

### OTP (sign-up + forgot-PIN)
All OTP endpoints generate a 6-digit code, store it in `app_otp` keyed by
recipient (normalized mobile for SMS, lowercased email for Email), enforce a
per-recipient daily cap in `app_otp_count`, and deliver via the Synermaxx SMS
gateway / WorkMail SMTP. They're app-token gated but JWT-public; delivery
credentials are env-only (see `template.yaml`). Schema: migration
`013_app_otp.sql`.

- `otp_send` — SMS send (no account guard).
- `otp_send_channel` (`channel=sms|email`) — **sign-up** send; **refuses (409)**
  if the recipient already has an account.
- `otp_send_reset` (`channel=sms|email`) — **forgot-PIN** send; **requires (404
  otherwise)** an existing account.
- `otp_validation` — pure ownership check of a code (honours the optional
  `OTP_MASTER_CODE` QA bypass). Does **not** mutate the account (`user_status`
  tracks KYC, set elsewhere).
- `reset_mpin` (`otp_code` + `new_mpin`) — forgot-PIN reset; **re-validates** the
  OTP server-side before changing `mpin_hash`/`mpin_salt`, so an app token alone
  can't reset a PIN.

## Local development
```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements-dev.txt
pytest -v                      # run the test suite
```
Apply DB migrations: see `database/README.md`.

## Deploy
Deploy settings live in `samconfig.toml` (stack name, region, capabilities, and
all non-secret parameters). The JWT signing secret is NOT stored there — pass it
at deploy time:
```bash
sam build       # needs Python 3.12 on PATH (the Lambda runtime)
sam deploy --parameter-overrides "AppSecret=<the-jwt-signing-secret>"
```
Then set `AppConfig.apiBaseUrl` in the Flutter app to the `ApiBaseUrl` stack output.

## Connecting the app
`lib/config/app_config.dart` → set `apiBaseUrl`. The app already sends the app token
`1234567890123smart_barangay_app_token` and `db_name=smart_barangay_360_db`, which match
this backend. (The dashboard / clearance / Barangay-ID cubits are currently mocked in the
app; wiring them to these endpoints is a separate app-side task.)
