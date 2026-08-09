import logging

from pymysql.cursors import DictCursor

from helpers.auth import (
    ok, fail, verify_mpin, issue_jwt,
    create_refresh_token, validate_refresh_token,
)
from helpers.db import get_conn, serialize_row

logger = logging.getLogger(__name__)


def _digits(value):
    return "".join(ch for ch in str(value or "") if ch.isdigit())


def login(cur, data, files, ts):
    # Residents log in with their mobile number.
    mobile = _digits(data.get("mobile_number") or data.get("username") or data.get("contact_number"))
    mpin = str(data.get("mpin") or "").strip()
    if not mobile or not mpin:
        logger.warning("login: missing mobile number or MPIN")
        return fail("Mobile number and MPIN are required", 400)

    try:
        cur.execute(
            "SELECT id, mpin_salt, mpin_hash, first_name, middle_name, "
            "last_name, email, contact_number "
            "FROM app_users WHERE contact_number=%s AND status='ACTIVE'",
            (mobile,),
        )
        user = cur.fetchone()
    except Exception:
        logger.exception("login: query failed for mobile %s", mobile)
        raise

    if not user or not verify_mpin(mpin, user["mpin_salt"], user["mpin_hash"]):
        # A non-ACTIVE account (e.g. deleted) also fails the query above, which
        # would otherwise surface as a generic "wrong MPIN" — check separately
        # so a deleted resident gets a message that actually explains why.
        if not user:
            cur.execute(
                "SELECT status FROM app_users WHERE contact_number=%s",
                (mobile,),
            )
            existing = cur.fetchone()
            if existing and existing["status"] == "DELETED":
                logger.info("login: attempt on deleted account for %s", mobile)
                return fail("This account has been deleted", 403)
        logger.warning("login: invalid mobile number or MPIN for %s", mobile)
        return fail("Invalid mobile number or MPIN", 401)

    user_id = str(user["id"])
    jwt_token = issue_jwt(user_id)
    refresh = create_refresh_token(cur, user_id)
    logger.info("login: success for user %s (id=%s)", user["contact_number"], user_id)

    profile = serialize_row({
        "id": user["id"],
        "first_name": user["first_name"], "middle_name": user["middle_name"],
        "last_name": user["last_name"], "email": user["email"],
        "contact_number": user["contact_number"],
    })

    return ok({
        "status": True, "message": "Login successful",
        "jwt": jwt_token, "refresh_token": refresh,
        "user_profile_id": user_id, "data": profile,
    })


def refresh_token_handler(body):
    token = (body or {}).get("refresh_token")
    if not token:
        logger.warning("refresh_token: missing refresh_token")
        return fail("Missing refresh_token", 401)
    conn = get_conn()
    cur = conn.cursor(DictCursor)
    user_id = validate_refresh_token(cur, token)
    if not user_id:
        logger.warning("refresh_token: invalid or expired token")
        return fail("Invalid or expired refresh token", 401)
    logger.info("refresh_token: issued new access token for user %s", user_id)
    return ok({"access_token": issue_jwt(user_id)})
