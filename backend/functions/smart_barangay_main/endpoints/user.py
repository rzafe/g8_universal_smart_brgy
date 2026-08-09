import logging

from helpers.auth import ok, fail
from helpers.db import serialize_row

logger = logging.getLogger(__name__)


def get_user(cur, data, files, ts):
    """Return the logged-in resident's profile from app_users.

    Requires a user JWT (not in PUBLIC_ENDPOINTS); the router injects
    `_user_id` from the bearer token.
    """
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("get_user: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)

    try:
        cur.execute(
            "SELECT id, first_name, middle_name, last_name, suffix_name, "
            "sex, civil_status, date_of_birth, email, contact_number, region, province, "
            "municipality, barangay, street_address, user_status, status "
            "FROM app_users WHERE id=%s",
            (user_id,),
        )
        user = cur.fetchone()
    except Exception:
        logger.exception("get_user: query failed for user %s", user_id)
        raise

    if not user:
        logger.warning("get_user: user not found: %s", user_id)
        return fail("User not found", 404)

    profile = serialize_row(user)
    full_name = " ".join(
        p for p in (user["first_name"], user["middle_name"], user["last_name"]) if p
    )

    logger.info("get_user: returned profile for user %s (%s)", user_id, user["contact_number"])
    return ok({
        "status": True,
        "user_name": user["first_name"] or "",
        "full_name": full_name,
        # Tri-state KYC status (NOT_VERIFIED / PENDING / VERIFIED / REJECTED) so
        # the app can tell "not started" from "submitted, awaiting review".
        "user_status": (user["user_status"] or "").upper(),
        "data": profile,
    })
