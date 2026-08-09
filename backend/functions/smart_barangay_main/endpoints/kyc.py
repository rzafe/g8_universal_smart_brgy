import logging

from helpers.auth import ok, fail, require
from helpers.db import serialize_row, transaction, uppercase_except
from helpers.s3 import upload_files_from_list

logger = logging.getLogger(__name__)

# app_users profile columns the KYC wizard re-collects (Steps 1 & 2). These are
# UPDATEd on the caller's existing row — KYC never inserts an app_users record.
_USER_FIELDS = [
    "first_name", "middle_name", "last_name", "suffix_name", "sex",
    "civil_status", "date_of_birth", "email", "contact_number",
    "region", "province", "municipality", "barangay", "street_address",
]
_UPPERCASE_EXCLUDE = {"email", "barangay", "sitio_purok", "street_address"}
# KYC document slots (Step 3). Each uploaded file's URL lands in the matching
# app_kyc LONGTEXT column. gov_id_front + face_picture are required; gov_id_back
# is optional. applicant_2x2 / signature_image stay NULL (not captured by this UI).
_FILE_COLUMNS = {
    "gov_id_front": "gov_id_front",
    "gov_id_back": "gov_id_back",
    "face_picture": "face_picture",
}
# Region anchors the verified address cascade, so the whole chain is required.
_REQUIRED = [
    "region", "province", "municipality", "barangay",
    "gov_id_type", "gov_id_number",
]


def submit_kyc(cur, data, files, ts):
    """Submit identity-verification documents.

    Updates the caller's app_users profile (Steps 1 & 2) and inserts a PENDING
    row into app_kyc (Step 3), atomically. The router injects `_user_id` from
    the bearer JWT.
    """
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("submit_kyc: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        require(data, *_REQUIRED)
    except ValueError as e:
        logger.warning("submit_kyc: validation failed for user %s: %s", user_id, e)
        return fail(str(e), 400)

    field_names = {f["field_name"] for f in (files or [])}
    if "gov_id_front" not in field_names or "face_picture" not in field_names:
        logger.warning(
            "submit_kyc: missing required files for user %s (got %s)",
            user_id, sorted(field_names),
        )
        return fail("gov_id_front and face_picture are required", 400)

    try:
        urls = upload_files_from_list(files, "kyc", user_id)

        # Persist the profile update and the KYC row atomically (the pooled
        # connection is autocommit; see helpers.db.transaction).
        with transaction(cur):
            set_clause = ", ".join(f"{c}=%s" for c in _USER_FIELDS)
            user_values = uppercase_except(data, _USER_FIELDS, _UPPERCASE_EXCLUDE)
            cur.execute(
                f"UPDATE app_users SET {set_clause}, user_status='PENDING' WHERE id=%s",
                user_values + [user_id],
            )
            cur.execute(
                "INSERT INTO app_kyc "
                "(user_id, gov_id_type, gov_id_number, gov_id_front, gov_id_back, "
                " face_picture, status, submitted_at) "
                "VALUES (%s, %s, %s, %s, %s, %s, %s, %s)",
                (
                    user_id,
                    str(data.get("gov_id_type")).strip(),
                    str(data.get("gov_id_number")).strip(),
                    urls.get("gov_id_front"),
                    urls.get("gov_id_back"),
                    urls.get("face_picture"),
                    "PENDING", ts,
                ),
            )
    except Exception:
        logger.exception("submit_kyc: failed to persist for user %s", user_id)
        raise

    logger.info("submit_kyc: created PENDING submission for user %s", user_id)
    return ok({
        "status": True,
        "message": "Verification details submitted for review",
        "submission_date": ts,
    }, 201)


def get_kyc(cur, data, files, ts):
    """Return the caller's most recent KYC submission (or null)."""
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("get_kyc: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        cur.execute(
            "SELECT id, gov_id_type, gov_id_number, face_similarity_score, "
            "status, remarks, submitted_at, verified_at "
            "FROM app_kyc WHERE user_id=%s ORDER BY submitted_at DESC LIMIT 1",
            (user_id,),
        )
        row = cur.fetchone()
    except Exception:
        logger.exception("get_kyc: query failed for user %s", user_id)
        raise

    return ok({"status": True, "kyc": serialize_row(row) if row else None})
