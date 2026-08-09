import logging

from helpers.auth import ok, fail
from helpers.db import serialize_row

logger = logging.getLogger(__name__)


def list_my_requests(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("list_my_requests: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        cur.execute(
            "SELECT application_number, document_type, status, created_at "
            "FROM app_document_requests WHERE user_id=%s ORDER BY created_at DESC",
            (user_id,),
        )
        rows = [serialize_row(r) for r in (cur.fetchall() or [])]
    except Exception:
        logger.exception("list_my_requests: query failed for user %s", user_id)
        raise

    logger.info("list_my_requests: returned %d row(s) for user %s", len(rows), user_id)
    return ok({"status": True, "data": rows})
