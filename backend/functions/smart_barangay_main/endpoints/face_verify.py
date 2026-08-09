"""Live face-match identity check.

Verifies a live selfie against the resident's stored KYC photo so a protected
action (requesting a document, applying for a Barangay ID) can confirm the
person holding the phone is the verified account owner — even for already
`VERIFIED` accounts.

The live selfie is compared via AWS Rekognition `compare_faces` against the
resident's stored KYC face: the `face_picture` captured at KYC, falling back to
the legacy `applicant_2x2` photo for residents who completed KYC before live
face capture was added.
"""
import logging
import os

import boto3

from helpers.auth import ok, fail
from helpers.s3 import key_from_url

logger = logging.getLogger(__name__)

# 70% similarity is strict enough to reject siblings / lookalikes while
# tolerating lighting / age differences between the KYC photo and live selfie.
_MATCH_THRESHOLD = 70


def _sniff(b):
    """Identify image bytes by magic number. Rekognition accepts only JPEG/PNG.

    A leading 0xEFBFBD (UTF-8 replacement char) means the bytes were corrupted
    by a text decode somewhere in the upload pipeline — the original image is
    unrecoverable.
    """
    if not b:
        return "empty"
    if b[:3] == b"\xff\xd8\xff":
        return "jpeg"
    if b[:8] == b"\x89PNG\r\n\x1a\n":
        return "png"
    if b[:3] == b"\xef\xbf\xbd":
        return "corrupt-utf8"
    return "unknown"


def verify_face_match(cur, data, files, ts):
    """Compare the uploaded `selfie` against the caller's stored KYC face.

    Authenticated (router injects `_user_id` from the bearer JWT). Returns
    {status, match, similarity, threshold}.
    """
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("verify_face_match: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)

    # Latest KYC submission holds the stored face photo for this resident.
    # Prefer the live `face_picture`; fall back to the legacy `applicant_2x2`.
    try:
        cur.execute(
            "SELECT face_picture, applicant_2x2 FROM app_kyc WHERE user_id=%s "
            "ORDER BY submitted_at DESC LIMIT 1",
            (user_id,),
        )
        row = cur.fetchone()
    except Exception:
        logger.exception("verify_face_match: KYC lookup failed for user %s", user_id)
        raise

    stored_url = (row or {}).get("face_picture") or (row or {}).get("applicant_2x2")
    if not stored_url:
        logger.warning("verify_face_match: no KYC photo on file for user %s", user_id)
        return fail("Please complete identity verification (KYC) first.", 400)

    selfie = next((f for f in (files or []) if f.get("field_name") == "selfie"), None)
    if not selfie:
        return fail("Missing selfie upload", 400)
    selfie["content"].seek(0)
    selfie_bytes = selfie["content"].read()

    bucket = os.environ.get("S3_BUCKET_NAME")
    if not bucket:
        logger.error("verify_face_match: S3_BUCKET_NAME not configured")
        return fail("Face check is not configured", 500)

    # Pull the stored KYC face directly from S3 via boto3 (IAM-authenticated),
    # so it works from inside the VPC.
    try:
        obj = boto3.client("s3").get_object(Bucket=bucket, Key=key_from_url(stored_url))
        stored_bytes = obj["Body"].read()
    except Exception:
        logger.exception("verify_face_match: failed to load KYC photo %s", stored_url)
        return fail("Could not load your verification photo", 500)

    # Diagnose image formats before calling Rekognition (which only accepts
    # JPEG/PNG) so we can return an actionable error instead of a generic 500.
    selfie_fmt = _sniff(selfie_bytes)
    stored_fmt = _sniff(stored_bytes)
    logger.info(
        "verify_face_match: user %s selfie=%dB/%s/%s stored=%dB/%s/%s url=%s",
        user_id, len(selfie_bytes), selfie_fmt, selfie_bytes[:4].hex(),
        len(stored_bytes), stored_fmt, stored_bytes[:4].hex(), stored_url,
    )

    valid = {"jpeg", "png"}
    if stored_fmt not in valid:
        # The stored KYC photo is unreadable (corrupt). It cannot be recovered —
        # the resident must re-submit KYC so a fresh, valid photo is stored.
        logger.warning("verify_face_match: stored photo invalid (%s) for user %s",
                       stored_fmt, user_id)
        return fail(
            "Your saved verification photo can’t be read. Please re-submit your "
            "identity verification (KYC) to continue.", 422)
    if selfie_fmt not in valid:
        return fail("Couldn’t read your selfie. Please retake it.", 422)

    rekognition = boto3.client("rekognition")
    try:
        res = rekognition.compare_faces(
            SourceImage={"Bytes": selfie_bytes},
            TargetImage={"Bytes": stored_bytes},
            SimilarityThreshold=_MATCH_THRESHOLD,
        )
    except rekognition.exceptions.InvalidParameterException:
        # Rekognition raises this when it can't detect a face in an image
        # (e.g. blurry selfie). Treat as a non-match the resident can retry.
        logger.info("verify_face_match: no face detected for user %s", user_id)
        return ok({"status": True, "match": False, "similarity": 0.0,
                   "threshold": _MATCH_THRESHOLD, "message": "No face detected"})
    except Exception:
        logger.exception("verify_face_match: rekognition compare_faces failed")
        return fail("Face comparison failed — please try again", 500)

    matches = res.get("FaceMatches") or []
    similarity = round(max((m.get("Similarity", 0) for m in matches), default=0.0), 2)

    logger.info("verify_face_match: user %s similarity=%.2f", user_id, similarity)
    return ok({
        "status": True,
        "match": similarity >= _MATCH_THRESHOLD,
        "similarity": similarity,
        "threshold": _MATCH_THRESHOLD,
    })
