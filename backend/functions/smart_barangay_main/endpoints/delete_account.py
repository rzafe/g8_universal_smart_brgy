import logging

from helpers.auth import ok, fail, require
from helpers.db import sanitize, transaction

logger = logging.getLogger(__name__)

# Fixed reason options shown in the app's Delete Account screen. "OTHERS"
# requires a non-empty `other_reason`.
REASONS = [
    "No longer using the app",
    "Privacy/security concerns",
    "Created a duplicate account",
    "Moved out of the barangay",
    "OTHERS",
]

_CREATE_TABLE = """
CREATE TABLE IF NOT EXISTS app_delete_account (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  reason VARCHAR(100) NOT NULL,
  other_reason TEXT DEFAULT NULL,
  requested_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  KEY idx_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
""".strip()


def _ensure_table(cur):
    """Create app_delete_account on first use.

    The dev RDS is VPC-private and this repo ships migration 017 for the
    canonical schema, but applying it needs DB access the deploy environment
    lacks. CREATE TABLE IF NOT EXISTS is idempotent and cheap, so the feature
    works the moment the code deploys even before the migration is applied.
    Run OUTSIDE any open transaction: DDL implicitly commits in MySQL.
    """
    cur.execute(_CREATE_TABLE)


def request_account_deletion(cur, data, files, ts):
    """Immediately delete the resident's own account (no admin approval).

    Authenticated (router injects `_user_id` from the JWT). Records the
    resident's reason in app_delete_account, then flips app_users.status to
    'DELETED' so login (and every other authenticated endpoint) rejects the
    account from that point on.
    """
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("request_account_deletion: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        require(data, "reason")
    except ValueError as e:
        return fail(str(e), 400)

    reason = str(data["reason"]).strip()
    if reason not in REASONS:
        return fail("Invalid reason")

    other_reason = sanitize(data.get("other_reason"))
    if reason == "OTHERS" and not other_reason:
        return fail("Please specify your reason")

    try:
        _ensure_table(cur)
        cur.execute("SELECT id FROM app_users WHERE id=%s AND status='ACTIVE'", (user_id,))
        if not cur.fetchone():
            return fail("User not found", 404)

        with transaction(cur):
            cur.execute(
                "INSERT INTO app_delete_account (user_id, reason, other_reason, requested_at) "
                "VALUES (%s, %s, %s, %s)",
                (user_id, reason, other_reason, ts),
            )
            cur.execute("UPDATE app_users SET status='DELETED' WHERE id=%s", (user_id,))
    except Exception:
        logger.exception("request_account_deletion: failed for user %s", user_id)
        raise

    logger.info("request_account_deletion: account %s deleted (reason=%s)", user_id, reason)
    return ok({"status": True, "message": "Your account has been deleted"})
