import logging

from helpers.auth import ok, fail, require
from helpers.db import generate_number_id, serialize_row, transaction, uppercase_except
from helpers.s3 import upload_files_from_list

logger = logging.getLogger(__name__)

_FIELDS = [
    "first_name", "middle_name", "last_name", "sex", "civil_status", "date_of_birth",
    "place_of_birth", "nationality", "email", "contact_number",
    "region", "province", "city", "street_address",
    "sitio_purok", "barangay", "years_of_residency", "occupation", "blood_type",
    "emergency_contact_name", "emergency_contact_number", "emergency_relationship",
]
_REQUIRED = ["first_name", "last_name", "barangay"]
_UPPERCASE_EXCLUDE = {"email", "barangay", "street_address", "sitio_purok"}
_FILE_COLUMNS = {
    "applicant_photo": "applicant_photo_url",
    "government_id": "government_id_url",
    "proof_of_residency": "proof_of_residency_url",
    "birth_certificate": "birth_certificate_url",
}


def submit_barangay_id(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("submit_barangay_id: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        require(data, *_REQUIRED)
    except ValueError as e:
        logger.warning("submit_barangay_id: validation failed for user %s: %s", user_id, e)
        return fail(str(e), 400)

    field_names = {f["field_name"] for f in (files or [])}
    if "applicant_photo" not in field_names or "government_id" not in field_names:
        logger.warning(
            "submit_barangay_id: missing required files for user %s (got %s)",
            user_id, sorted(field_names),
        )
        return fail("applicant_photo and government_id are required", 400)

    try:
        urls = upload_files_from_list(files, "barangay_id", user_id)
        application_number = generate_number_id(cur, "app_barangay_id_applications", prefix="BID")

        cols = ["application_number", "user_id"] + _FIELDS + list(_FILE_COLUMNS.values()) + ["status", "created_at"]
        values = (
            [application_number, user_id]
            + uppercase_except(data, _FIELDS, _UPPERCASE_EXCLUDE)
            + [urls.get(field) for field in _FILE_COLUMNS.keys()]
            + ["PENDING", ts]
        )
        placeholders = ", ".join(["%s"] * len(cols))
        # Persist the application and its history mirror atomically (see
        # clearance.submit_clearance for the autocommit rationale).
        with transaction(cur):
            cur.execute(
                f"INSERT INTO app_barangay_id_applications ({', '.join(cols)}) VALUES ({placeholders})",
                values,
            )
            cur.execute(
                "INSERT INTO app_transaction_history "
                "(user_id, application_number, service_type, status, created_at, updated_at) "
                "VALUES (%s, %s, %s, %s, %s, %s)",
                (user_id, application_number, "BARANGAY ID", "PENDING", ts, ts),
            )
    except Exception:
        logger.exception(
            "submit_barangay_id: failed to persist application for user %s", user_id
        )
        raise

    logger.info(
        "submit_barangay_id: created %s for user %s (%d file(s))",
        application_number, user_id, len(field_names),
    )
    return ok({
        "status": True, "application_number": application_number,
        "document_type": "Barangay ID", "submission_date": ts,
    })


def list_barangay_id_applications(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("list_barangay_id_applications: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        cur.execute(
            "SELECT * FROM app_barangay_id_applications WHERE user_id=%s ORDER BY created_at DESC",
            (user_id,),
        )
        rows = [serialize_row(r) for r in (cur.fetchall() or [])]
    except Exception:
        logger.exception(
            "list_barangay_id_applications: query failed for user %s", user_id
        )
        raise

    logger.info(
        "list_barangay_id_applications: returned %d row(s) for user %s",
        len(rows), user_id,
    )
    return ok({"status": True, "data": rows})
