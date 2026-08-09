#!/usr/bin/env bash
# Apply all migrations in order. Run from backend/database/.
set -euo pipefail
[ -f .env ] && set -a && . ./.env && set +a
DB="${DB_NAME:-smart_barangay_360_db}"
mysql -h "${DB_HOST}" -u "${DB_USER}" "-p${DB_PASSWORD}" \
  -e "CREATE DATABASE IF NOT EXISTS \`${DB}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
for f in $(ls migrations/*.sql | sort); do
  echo "applying ${f}"
  mysql -h "${DB_HOST}" -u "${DB_USER}" "-p${DB_PASSWORD}" "${DB}" < "${f}"
done
echo "migrations applied to ${DB}"
