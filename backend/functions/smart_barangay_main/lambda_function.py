import json
import logging

from pymysql.cursors import DictCursor

from helpers import auth
from helpers.auth import ok, fail
from helpers.db import get_conn, now_ph
from helpers.parse import parse_event
from endpoints import auth as auth_ep
from endpoints import register as register_ep
from endpoints import user as user_ep
from endpoints import document as document_ep
from endpoints import dashboard, clearance, barangay_id, locations
from endpoints import certificate_residency, certificate_indigency, certificate_barangay
from endpoints import my_requests
from endpoints import kyc as kyc_ep
from endpoints import otp as otp_ep
from endpoints import face_verify as face_verify_ep
from endpoints import profile as profile_ep
from endpoints import delete_account as delete_account_ep

logger = logging.getLogger()
logger.setLevel(logging.INFO)

ROUTES = {
    "login": auth_ep.login,
    "register": register_ep.register,
    "otp_send": otp_ep.otp_send,
    "otp_send_channel": otp_ep.otp_send_channel,
    "otp_send_reset": otp_ep.otp_send_reset,
    "otp_validation": otp_ep.otp_validation,
    "reset_mpin": otp_ep.reset_mpin,
    "send_change_pin_otp": otp_ep.send_change_pin_otp,
    "verify_change_pin_otp": otp_ep.verify_change_pin_otp,
    "change_mpin": otp_ep.change_mpin,
    "get_user": user_ep.get_user,
    "get_document_url": document_ep.get_document_url,
    "get_dashboard": dashboard.get_dashboard,
    "submit_clearance": clearance.submit_clearance,
    "list_clearance_requests": clearance.list_clearance_requests,
    "submit_barangay_id": barangay_id.submit_barangay_id,
    "list_barangay_id_applications": barangay_id.list_barangay_id_applications,
    "submit_certificate_residency": certificate_residency.submit_certificate_residency,
    "list_certificate_residency_requests": certificate_residency.list_certificate_residency_requests,
    "submit_certificate_indigency": certificate_indigency.submit_certificate_indigency,
    "list_certificate_indigency_requests": certificate_indigency.list_certificate_indigency_requests,
    "submit_certificate_barangay": certificate_barangay.submit_certificate_barangay,
    "list_certificate_barangay_requests": certificate_barangay.list_certificate_barangay_requests,
    "list_my_requests": my_requests.list_my_requests,
    "get_locations": locations.get_locations,
    "submit_kyc": kyc_ep.submit_kyc,
    "get_kyc": kyc_ep.get_kyc,
    "verify_face_match": face_verify_ep.verify_face_match,
    # Profile self-service: request changes to your own account (admin-reviewed).
    "request_profile_update": profile_ep.request_profile_update,
    "get_profile_update_requests": profile_ep.get_profile_update_requests,
    # Resident self-service: immediately delete your own account.
    "request_account_deletion": delete_account_ep.request_account_deletion,
}

# Endpoints that do NOT require a user JWT (gated only by the app token).
# `get_locations` is public so the sign-up wizard's Address step can load the
# region/province/municipality/barangay cascade before the resident has an account.
# The OTP endpoints are public too: a resident has no JWT until sign-up completes.
PUBLIC_ENDPOINTS = {
    "login", "register", "get_locations",
    "otp_send", "otp_send_channel", "otp_send_reset", "otp_validation", "reset_mpin",
}

_CORS = {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type,Authorization",
    "Access-Control-Allow-Methods": "POST,OPTIONS",
}


def _path(event):
    return event.get("path") or event.get("rawPath") or event.get("resource") or ""


def lambda_handler(event, context):
    try:
        if event.get("httpMethod") == "OPTIONS":
            return {"statusCode": 200, "headers": _CORS, "body": ""}

        # JSON refresh route.
        if _path(event).endswith("/auth/refresh-token"):
            body = json.loads(event.get("body") or "{}")
            return auth_ep.refresh_token_handler(body)

        data, files = parse_event(event)
        endpoint = data.get("endpoint")
        token = data.get("token")
        db_name = data.get("db_name")
        if not endpoint or not token:
            return fail("Missing endpoint or token")

        conn = auth.check_token(token, db_name or None)
        if conn is None:
            return fail("Access Denied", 403)

        if endpoint not in PUBLIC_ENDPOINTS:
            headers = event.get("headers") or {}
            bearer = headers.get("Authorization") or headers.get("authorization")
            user_id = auth.verify_jwt(bearer)
            if not user_id:
                return fail("Unauthorized", 401)
            data["_user_id"] = user_id

        handler = ROUTES.get(endpoint)
        if not handler:
            return fail(f"Unknown endpoint: {endpoint}")

        cur = conn.cursor(DictCursor)
        return handler(cur, data, files, now_ph())
    except Exception as e:  # noqa: BLE001
        logger.error("Server error: %s", e, exc_info=True)
        return fail(f"Server error: {e}", 500)
