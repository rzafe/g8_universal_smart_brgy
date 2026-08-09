import logging

from pymysql.err import IntegrityError

from helpers.auth import (
    ok, fail, require, hash_mpin, issue_jwt, create_refresh_token,
)
from helpers.db import serialize_row, uppercase_except

logger = logging.getLogger(__name__)

_FIELDS = ["first_name", "middle_name", "last_name", "suffix_name", "sex", "email",
           "contact_number", "region", "province", "municipality", "barangay", "street_address"]
_UPPERCASE_EXCLUDE = {"email", "barangay", "sitio_purok", "street_address"}


def _digits(value):
    return "".join(ch for ch in str(value or "") if ch.isdigit())


def register(cur, data, files, ts):
    """Create a resident account in app_users (the table login/dashboard read).

    App-token gated, no JWT required (see PUBLIC_ENDPOINTS). On success the
    resident is auto-logged-in: returns the same shape as `login`.
    """
    try:
        require(data, "mpin", "first_name", "last_name")
    except ValueError as e:
        logger.warning("register: validation failed: %s", e)
        return fail(str(e), 400)

    mpin = str(data["mpin"]).strip()
    mobile = _digits(data.get("mobile_number") or data.get("contact_number"))
    if not mobile:
        logger.warning("register: missing mobile number")
        return fail("Mobile number is required", 400)
    if not (len(mpin) == 4 and mpin.isdigit()):
        logger.warning("register: bad MPIN format for mobile %s", mobile)
        return fail("MPIN must be exactly 4 digits", 400)

    first_name = str(data["first_name"]).strip()
    last_name = str(data["last_name"]).strip()
    middle_name = str(data.get("middle_name") or "").strip()
    suffix_name = str(data.get("suffix_name") or data.get("suffix") or "").strip()
    sex = str(data.get("sex") or data.get("gender") or "").strip()
    email = str(data.get("email") or "").strip()

    # Structured address (collected by the sign-up wizard's Address step).
    region = str(data.get("region") or "").strip()
    province = str(data.get("province") or "").strip()
    municipality = str(
        data.get("municipality") or data.get("city") or data.get("city_municipality") or ""
    ).strip()
    barangay = str(data.get("barangay") or "").strip()
    street_address = str(
        data.get("street_address") or data.get("residence_number") or ""
    ).strip()
    agree_terms = str(data.get("agree_terms") or "yes").strip() or "yes"

    resolved = {
        "first_name": first_name, "middle_name": middle_name, "last_name": last_name,
        "suffix_name": suffix_name, "sex": sex, "email": email, "contact_number": mobile,
        "region": region, "province": province, "municipality": municipality,
        "barangay": barangay, "street_address": street_address,
    }
    (first_name, middle_name, last_name, suffix_name, sex, email, mobile,
     region, province, municipality, barangay, street_address) = uppercase_except(
        resolved, _FIELDS, _UPPERCASE_EXCLUDE)

    # Duplicate pre-check; a caller retrying registration should get a clear
    # 409 instead of a raw IntegrityError from a UNIQUE constraint.
    cur.execute("SELECT id FROM app_users WHERE contact_number=%s", (mobile,))
    if cur.fetchone():
        logger.warning("register: mobile number already registered: %s", mobile)
        return fail("Mobile number already registered", 409)

    salt, mpin_hash = hash_mpin(mpin)
    try:
        cur.execute(
            "INSERT INTO app_users "
            "(mpin_hash, mpin_salt, first_name, middle_name, last_name, "
            " suffix_name, sex, email, contact_number, region, province, municipality, "
            " barangay, street_address, agree_terms, user_status, status, "
            " created_at) "
            # user_status starts NOT_VERIFIED on sign-up; `status` stays ACTIVE so
            # login works (login gates on status='ACTIVE', not user_status).
            "VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, "
            " 'NOT_VERIFIED', 'ACTIVE', %s)",
            (mpin_hash, salt, first_name, middle_name, last_name,
             suffix_name, sex, email, mobile or "", region, province, municipality,
             barangay, street_address, agree_terms, ts),
        )
    except IntegrityError:
        logger.warning("register: duplicate mobile number on insert: %s", mobile)
        return fail("Mobile number already registered", 409)
    except Exception:
        logger.exception("register: failed to create account for mobile %s", mobile)
        raise

    user_id = cur.lastrowid
    refresh = create_refresh_token(cur, user_id)
    jwt_token = issue_jwt(str(user_id))
    logger.info("register: created user %s (id=%s)", mobile, user_id)

    profile = serialize_row({
        "id": user_id,
        "first_name": first_name, "middle_name": middle_name,
        "last_name": last_name, "suffix_name": suffix_name, "sex": sex,
        "email": email, "contact_number": mobile or "",
        "region": region, "province": province, "municipality": municipality,
        "barangay": barangay, "street_address": street_address,
    })

    return ok({
        "status": True, "message": "Account created",
        "jwt": jwt_token, "refresh_token": refresh,
        "user_profile_id": str(user_id), "data": profile,
    }, 201)
