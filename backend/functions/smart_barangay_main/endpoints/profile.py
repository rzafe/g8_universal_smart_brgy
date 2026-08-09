import json
import logging

from helpers.auth import ok, fail, require
from helpers.db import sanitize, serialize_row, transaction

logger = logging.getLogger(__name__)

# Resident-editable columns on app_users. Anything outside this set is silently
# ignored so a client can't request changes to username / status / verification
# columns. Mirrors cebu_lgu's ALLOWED_FIELDS, remapped to Smart Barangay's
# app_users column names (sex, civil_status, date_of_birth, email,
# contact_number, street_address).
ALLOWED_FIELDS = [
    "first_name", "middle_name", "last_name", "suffix_name",
    "sex", "civil_status", "date_of_birth", "email", "contact_number",
    "region", "province", "district", "municipality", "barangay", "street_address",
]

_CREATE_TABLE = """
CREATE TABLE IF NOT EXISTS app_profile_update_requests (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  field_name VARCHAR(60) NOT NULL,
  current_value TEXT DEFAULT NULL,
  requested_value TEXT DEFAULT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
  admin_remarks TEXT DEFAULT NULL,
  requested_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  reviewed_at DATETIME DEFAULT NULL,
  KEY idx_user (user_id),
  KEY idx_user_status (user_id, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
""".strip()


def _ensure_table(cur):
    """Create app_profile_update_requests on first use.

    The dev RDS is VPC-private and this repo ships migration 016 for the
    canonical schema, but applying it needs DB access the deploy environment
    lacks. CREATE TABLE IF NOT EXISTS is idempotent and cheap, so the feature
    works the moment the code deploys even before the migration is applied.
    Run OUTSIDE any open transaction: DDL implicitly commits in MySQL.
    """
    cur.execute(_CREATE_TABLE)


def request_profile_update(cur, data, files, ts):
    """Queue resident-requested changes to their own profile for admin review.

    Authenticated (router injects `_user_id` from the JWT). `updates` is a JSON
    array of {field_name, requested_value}; only ALLOWED_FIELDS are recorded.
    Nothing on app_users is mutated here — a barangay admin approves each row.
    """
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("request_profile_update: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        require(data, "updates")
    except ValueError as e:
        return fail(str(e), 400)

    updates = data["updates"]
    if isinstance(updates, str):
        try:
            updates = json.loads(updates)
        except json.JSONDecodeError:
            return fail("Updates must be valid JSON")
    if not isinstance(updates, list) or not updates:
        return fail("Updates must be a non-empty array")

    try:
        _ensure_table(cur)
        cur.execute("SELECT * FROM app_users WHERE id=%s", (user_id,))
        user = cur.fetchone()
        if not user:
            return fail("User not found", 404)

        # Validate + snapshot the current value before opening a transaction, so
        # an all-invalid payload short-circuits without touching the DB.
        pending = []
        for item in updates:
            if not isinstance(item, dict):
                continue
            field_name = item.get("field_name", "")
            if field_name not in ALLOWED_FIELDS:
                continue
            pending.append((field_name, user.get(field_name, ""), item.get("requested_value", "")))

        if not pending:
            return fail("No valid fields to update")

        with transaction(cur):
            for field_name, current_value, requested_value in pending:
                cur.execute(
                    "INSERT INTO app_profile_update_requests "
                    "(user_id, field_name, current_value, requested_value, status, requested_at) "
                    "VALUES (%s, %s, %s, %s, 'PENDING', %s)",
                    (user_id, field_name, sanitize(current_value), sanitize(requested_value), ts),
                )
    except Exception:
        logger.exception("request_profile_update: failed for user %s", user_id)
        raise

    inserted = len(pending)
    logger.info("request_profile_update: %d request(s) queued for user %s", inserted, user_id)
    return ok({
        "status": True,
        "message": f"{inserted} update request(s) submitted",
        "count": inserted,
    })


def get_profile_update_requests(cur, data, files, ts):
    """Return the resident's own profile-update requests, newest first."""
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("get_profile_update_requests: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        _ensure_table(cur)
        cur.execute(
            "SELECT id, field_name, current_value, requested_value, status, "
            "admin_remarks, requested_at, reviewed_at "
            "FROM app_profile_update_requests WHERE user_id=%s ORDER BY requested_at DESC",
            (user_id,),
        )
        rows = [serialize_row(r) for r in (cur.fetchall() or [])]
    except Exception:
        logger.exception("get_profile_update_requests: query failed for user %s", user_id)
        raise

    logger.info("get_profile_update_requests: %d row(s) for user %s", len(rows), user_id)
    return ok({"status": True, "requests": rows})
