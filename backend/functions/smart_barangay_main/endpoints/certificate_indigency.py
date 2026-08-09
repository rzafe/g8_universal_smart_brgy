import logging

from helpers.auth import ok, fail, require
from helpers.db import generate_number_id, serialize_row, transaction, uppercase_except

logger = logging.getLogger(__name__)

_DOCUMENT_TYPE = "INDIGENCY"
_FIELDS = [
    "requester_type", "purpose", "years_of_residency", "relationship",
    "first_name", "middle_name", "last_name", "sex", "civil_status",
    "date_of_birth", "place_of_birth", "email", "contact_number",
    "region", "province", "district", "city", "barangay", "street_address",
]
_REQUIRED = ["requester_type", "purpose", "first_name", "last_name", "barangay"]
_UPPERCASE_EXCLUDE = {"email", "barangay", "street_address"}


def submit_certificate_indigency(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("submit_certificate_indigency: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        require(data, *_REQUIRED)
    except ValueError as e:
        logger.warning("submit_certificate_indigency: validation failed for user %s: %s", user_id, e)
        return fail(str(e), 400)

    try:
        application_number = generate_number_id(cur, "app_document_requests", prefix="CI")
        cols = ["application_number", "user_id", "document_type"] + _FIELDS + ["status", "created_at"]
        placeholders = ", ".join(["%s"] * len(cols))
        values = (
            [application_number, user_id, _DOCUMENT_TYPE]
            + uppercase_except(data, _FIELDS, _UPPERCASE_EXCLUDE)
            + ["PENDING", ts]
        )
        # Persist the request and its history mirror atomically: the pooled
        # connection autocommits, so without a transaction a history-insert
        # failure would leave an orphaned certificate row.
        with transaction(cur):
            cur.execute(
                f"INSERT INTO app_document_requests ({', '.join(cols)}) VALUES ({placeholders})",
                values,
            )
            cur.execute(
                "INSERT INTO app_transaction_history "
                "(user_id, application_number, service_type, status, created_at, updated_at) "
                "VALUES (%s, %s, %s, %s, %s, %s)",
                (user_id, application_number, "CERTIFICATE OF INDIGENCY", "PENDING", ts, ts),
            )
    except Exception:
        logger.exception(
            "submit_certificate_indigency: failed to persist request for user %s", user_id
        )
        raise

    logger.info(
        "submit_certificate_indigency: created %s for user %s", application_number, user_id
    )
    return ok({
        "status": True, "application_number": application_number,
        "document_type": "Certificate of Indigency", "submission_date": ts,
    })


def list_certificate_indigency_requests(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("list_certificate_indigency_requests: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        cur.execute(
            "SELECT * FROM app_document_requests WHERE user_id=%s AND document_type=%s "
            "ORDER BY created_at DESC",
            (user_id, _DOCUMENT_TYPE),
        )
        rows = [serialize_row(r) for r in (cur.fetchall() or [])]
    except Exception:
        logger.exception(
            "list_certificate_indigency_requests: query failed for user %s", user_id
        )
        raise

    logger.info(
        "list_certificate_indigency_requests: returned %d row(s) for user %s", len(rows), user_id
    )
    return ok({"status": True, "data": rows})
