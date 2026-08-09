import logging

from helpers.auth import ok, fail
from helpers.s3 import presigned_get_url, key_from_url

logger = logging.getLogger(__name__)

_EXPIRES = 300  # 5 minutes


def get_document_url(cur, data, files, ts):
    """Return a short-lived presigned GET URL for one of the caller's documents.

    Requires a user JWT. Accepts either `key` (S3 object key) or `url` (a stored
    document URL). Object keys are `{prefix}/{user_id}/{file}`, so a resident may
    only presign their own files (prevents IDOR across users).
    """
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("get_document_url: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)

    key = (data.get("key") or "").strip()
    if not key and data.get("url"):
        key = key_from_url(str(data["url"]).strip())
    if not key:
        logger.warning("get_document_url: missing key for user %s", user_id)
        return fail("Missing key or url", 400)

    # Ownership guard: keys look like '{prefix}/{user_id}/{file}'.
    parts = key.split("/")
    if len(parts) < 3 or parts[1] != str(user_id):
        logger.warning(
            "get_document_url: user %s denied access to key %s", user_id, key
        )
        return fail("Forbidden", 403)

    try:
        url = presigned_get_url(key, expires=_EXPIRES)
    except Exception:
        logger.exception("get_document_url: failed to sign key %s for user %s", key, user_id)
        return fail("Unable to generate document URL", 500)

    logger.info("get_document_url: signed %s for user %s", key, user_id)
    return ok({"status": True, "url": url, "key": key, "expires_in": _EXPIRES})
