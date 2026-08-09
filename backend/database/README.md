# Smart Barangay Database

Single MySQL database `smart_barangay_360_db`. Migrations are idempotent and applied in
numeric order.

## Apply migrations (local)
1. Copy `.env.example` to `.env` and fill in DB credentials.
2. Ensure the `mysql` CLI is installed and on PATH.
3. From `backend/database/`:
   - Windows: `./apply-migrations.ps1`
   - macOS/Linux: `bash apply-migrations.sh`
4. Seed a dev resident (DEV ONLY): from `backend/` with the venv active,
   `python database/seed_dev_users.py` → creates user `henry` / MPIN `1234`.

## ⚠️ Production note
`seed_dev_users.py` and the sample MPIN `1234` are for local development only.
Never run the seed script against a production database.
