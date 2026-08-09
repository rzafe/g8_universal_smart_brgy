"""OTP for sign-up and forgot-PIN: send a one-time code (SMS/email), validate
it, and reset the MPIN.

Ported from the cebu_lgu `login_post` OTP flow and adapted to this DB:
  * codes live in `app_otp`, keyed by recipient (`sender_number` = normalized
    mobile for SMS, lowercased email for Email),
  * a per-recipient daily cap is tracked in `app_otp_count`,
  * validation is a pure ownership check — it does NOT touch `user_status`
    (that tracks KYC, set elsewhere).

Endpoints:
  * otp_send / otp_send_channel — sign-up sends (channel send refuses if the
    recipient already has an account),
  * otp_send_reset            — forgot-PIN send (requires the account to EXIST),
  * otp_validation            — verify a code (no mutation),
  * reset_mpin               — re-verify a code then set a new MPIN.

All are app-token gated but JWT-public (the resident has no JWT during sign-up
or PIN recovery) — see PUBLIC_ENDPOINTS in lambda_function.py.

Change-PIN (settings menu, resident is already logged in) is a separate, JWT
-required trio that never trusts a client-supplied identifier — the recipient
mobile number is always resolved server-side from the caller's own account:
  * send_change_pin_otp   — OTP the caller's own mobile number,
  * verify_change_pin_otp — verify a code (no mutation),
  * change_mpin           — re-verify the code AND the current MPIN, then set
    the new one.
"""
import logging
import os
import random
from datetime import timedelta

from helpers.auth import ok, fail, require, hash_mpin, verify_mpin
from helpers.db import sanitize, serialize_row
from helpers.notify import (
    log_sms,
    normalize_mobile,
    now_ph_dt,
    send_email,
    send_sms,
    smtp_user_for,
)

logger = logging.getLogger(__name__)

# SMS originator (Synermaxx sender ID). Must be REGISTERED/APPROVED with
# Synermaxx to actually deliver — an unapproved mask still gets an ACK but never
# reaches the handset. Overridden per environment via OTP_SENDER_NAME.
DEFAULT_SENDER = os.environ.get("OTP_SENDER_NAME", "G8 Research")
# Master OTP for QA/testing (matches the cebu_lgu reference). Set OTP_MASTER_CODE
# to an empty string in production to disable it.
MASTER_OTP = os.environ.get("OTP_MASTER_CODE", "062890")
OTP_TTL_MINUTES = 5
OTP_DAILY_LIMIT = 10

# Columns returned to the client on a successful validation — deliberately
# excludes mpin_hash / mpin_salt so secrets never leave the DB.
_PROFILE_COLS = (
    "id, first_name, middle_name, last_name, suffix_name, sex, "
    "email, contact_number, region, province, municipality, barangay, "
    "street_address, user_status, status"
)


def _gen_otp():
    return str(random.randint(100000, 999999))


def _recipient(data):
    """Resolve the OTP recipient from the request. Returns (is_email, key) where
    key is the normalized mobile (SMS) or lowercased email (Email). Raises
    ValueError if the required field for the chosen channel is missing."""
    channel = (sanitize(data.get("channel")) or "").lower()
    is_email = channel == "email" or (not data.get("mobile_number") and data.get("email"))
    if is_email:
        require(data, "email")
        return True, (sanitize(data.get("email")) or "").lower()
    require(data, "mobile_number")
    return False, normalize_mobile(data["mobile_number"])


def _account_exists(cur, is_email, key):
    col = "email" if is_email else "contact_number"
    cur.execute(
        f"SELECT id FROM app_users WHERE {col}=%s AND status NOT IN ('DEACTIVATED','DELETED')",
        (key,),
    )
    return cur.fetchone()


def _otp_matches(cur, key, otp_code):
    """True if otp_code is the (non-expired) code stored for key, or the master
    code. Does NOT consume the code (kept valid for its TTL so a validate step
    and a follow-up reset can both use it)."""
    if bool(MASTER_OTP) and otp_code == MASTER_OTP:
        return True
    now_s = now_ph_dt().strftime("%Y-%m-%d %H:%M:%S")
    cur.execute(
        "SELECT id FROM app_otp WHERE otp_code=%s AND sender_number=%s "
        "AND expiration_date>=%s ORDER BY id DESC LIMIT 1",
        (otp_code, key, now_s),
    )
    return cur.fetchone() is not None


def _daily_guard(cur, key, dt):
    """Bump (or seed) the recipient's daily counter. False when over the cap."""
    day = dt.strftime("%Y-%m-%d")
    cur.execute(
        "SELECT count FROM app_otp_count WHERE mobile_number=%s AND date_created=%s",
        (key, day),
    )
    row = cur.fetchone()
    if row:
        if int(row["count"]) >= OTP_DAILY_LIMIT:
            return False
        cur.execute(
            "UPDATE app_otp_count SET count=count+1 WHERE mobile_number=%s AND date_created=%s",
            (key, day),
        )
    else:
        cur.execute(
            "INSERT INTO app_otp_count (mobile_number, date_created, count) VALUES (%s, %s, 1)",
            (key, day),
        )
    return True


def _store_otp(cur, key, dt):
    otp = _gen_otp()
    cur.execute(
        "INSERT INTO app_otp (otp_code, sender_number, date_created, expiration_date) "
        "VALUES (%s, %s, %s, %s)",
        (
            otp,
            key,
            dt.strftime("%Y-%m-%d %H:%M:%S"),
            (dt + timedelta(minutes=OTP_TTL_MINUTES)).strftime("%Y-%m-%d %H:%M:%S"),
        ),
    )
    return otp


def _deliver(cur, channel, key, otp, sender):
    """Best-effort delivery. Logged and swallowed on failure so an outage never
    blocks the stored OTP (the resident can retry / use the master code)."""
    try:
        if channel == "email":
            body = (
                f"Your {sender} verification code is {otp}. "
                "It expires in 5 minutes. Do not share this code with anyone."
            )
            html = (
                "<html><body>"
                f"<p>Your <b>{sender}</b> verification code is "
                f'<b style="font-size:18px">{otp}</b>.</p>'
                "<p>It expires in 5 minutes. Do not share this code with anyone.</p>"
                "</body></html>"
            )
            send_email(key, f"{sender} verification code", body, html=html,
                       from_addr=smtp_user_for(sender))
        else:
            msg = f"OTP for {sender}: {otp}. Do not share."
            resp = send_sms(key, msg, sender)
            log_sms(cur, key, sender, msg, resp)
    except Exception as e:  # noqa: BLE001
        logger.error("otp: %s delivery failed for %s: %s", channel, key, e)


def _send(cur, data, channel, key, label):
    """Shared cap-check + store + deliver. Returns the ok()/fail() response."""
    dt = now_ph_dt()
    if not _daily_guard(cur, key, dt):
        logger.warning("%s: daily cap reached for %s", label, key)
        return fail("OTP limit reached for today", 429)
    otp = _store_otp(cur, key, dt)
    sender = sanitize(data.get("sender_name")) or DEFAULT_SENDER
    _deliver(cur, channel, key, otp, sender)
    logger.info("%s: %s code issued for %s", label, channel, key)
    return ok({"status": True, "message": "OTP Sent Successfully", "channel": channel})


def otp_send(cur, data, files, ts):
    """Send an SMS OTP to a mobile number (sign-up verification / resend)."""
    try:
        require(data, "mobile_number")
    except ValueError as e:
        logger.warning("otp_send: %s", e)
        return fail(str(e), 400)
    key = normalize_mobile(data["mobile_number"])
    return _send(cur, data, "sms", key, "otp_send")


def otp_send_channel(cur, data, files, ts):
    """Send a registration OTP over SMS or Email.

    Refuses (409) when the recipient already belongs to an active account, so
    this stays scoped to first-time sign-up.
    """
    channel = (sanitize(data.get("channel")) or "").lower()
    if channel not in ("sms", "email"):
        return fail("Invalid channel. Use 'sms' or 'email'.", 400)
    try:
        is_email, key = _recipient(data)
    except ValueError as e:
        return fail(str(e), 400)
    if _account_exists(cur, is_email, key):
        return fail(
            ("Email already registered" if is_email else "Mobile number already registered"),
            409,
        )
    return _send(cur, data, channel, key, "otp_send_channel")


def otp_send_reset(cur, data, files, ts):
    """Send a forgot-PIN OTP over SMS or Email.

    Mirror of `otp_send_channel` but the guard is reversed: the recipient MUST
    already belong to an active account (404 otherwise), so codes are only sent
    to real users recovering their PIN.
    """
    channel = (sanitize(data.get("channel")) or "").lower()
    if channel not in ("sms", "email"):
        return fail("Invalid channel. Use 'sms' or 'email'.", 400)
    try:
        is_email, key = _recipient(data)
    except ValueError as e:
        return fail(str(e), 400)
    if not _account_exists(cur, is_email, key):
        return fail(
            "No account found for this " + ("email" if is_email else "mobile number"),
            404,
        )
    return _send(cur, data, channel, key, "otp_send_reset")


def otp_validation(cur, data, files, ts):
    """Validate an OTP (ownership check only — no account mutation).

    SMS OTPs are matched by normalized mobile number; pass channel='email' (with
    `email`) to match an email-keyed code instead. Returns the matching account's
    read-only profile when one exists (none yet during first-time sign-up).
    """
    try:
        require(data, "otp_code")
    except ValueError as e:
        return fail(str(e), 400)
    try:
        is_email, key = _recipient(data)
    except ValueError as e:
        return fail(str(e), 400)

    if not _otp_matches(cur, key, str(data["otp_code"]).strip()):
        logger.info("otp_validation: incorrect/expired code for %s", key)
        return ok({"status": False, "success": False, "message": "OTP Expired or Incorrect"})

    col = "email" if is_email else "contact_number"
    cur.execute(
        f"SELECT {_PROFILE_COLS} FROM app_users WHERE {col}=%s ORDER BY id DESC LIMIT 1",
        (key,),
    )
    user = cur.fetchone()

    payload = {"status": True, "success": True, "message": "OTP Success", "verified": True}
    if user:
        profile = serialize_row(user)
        payload["user_profile_id"] = str(user["id"])
        payload["user_status"] = user.get("user_status") or ""
        payload["data"] = profile
    logger.info("otp_validation: success for %s", key)
    return ok(payload)


def reset_mpin(cur, data, files, ts):
    """Forgot-PIN: re-verify the OTP, then set a new 4-digit MPIN.

    Re-validating the code here (rather than trusting an earlier validate step)
    ties the reset to OTP possession, so an app-token alone can't reset a PIN.
    """
    try:
        require(data, "otp_code", "new_mpin")
    except ValueError as e:
        return fail(str(e), 400)

    new_mpin = str(data["new_mpin"]).strip()
    if not (len(new_mpin) == 4 and new_mpin.isdigit()):
        return fail("MPIN must be exactly 4 digits", 400)

    try:
        is_email, key = _recipient(data)
    except ValueError as e:
        return fail(str(e), 400)

    account = _account_exists(cur, is_email, key)
    if not account:
        return fail("No account found", 404)

    if not _otp_matches(cur, key, str(data["otp_code"]).strip()):
        logger.info("reset_mpin: incorrect/expired code for %s", key)
        return ok({"status": False, "success": False, "message": "OTP Expired or Incorrect"})

    salt, mpin_hash = hash_mpin(new_mpin)
    cur.execute(
        "UPDATE app_users SET mpin_hash=%s, mpin_salt=%s, updated_at=%s WHERE id=%s",
        (mpin_hash, salt, ts, account["id"]),
    )
    logger.info("reset_mpin: pin reset for user id=%s", account["id"])
    return ok({"status": True, "success": True, "message": "PIN reset successfully"})


def _own_contact(cur, user_id):
    """Fetch the logged-in caller's own contact number + MPIN hash/salt.

    Used by the change-PIN trio so the OTP recipient and the MPIN being
    verified/replaced are always the caller's own account, never a
    client-supplied identifier.
    """
    cur.execute(
        "SELECT contact_number, mpin_hash, mpin_salt FROM app_users WHERE id=%s",
        (user_id,),
    )
    return cur.fetchone()


def send_change_pin_otp(cur, data, files, ts):
    """Change-PIN: send an SMS OTP to the logged-in resident's own mobile number.

    Requires a user JWT (not in PUBLIC_ENDPOINTS); the router injects
    `_user_id`. The client never supplies a recipient — a caller can only ever
    OTP their own account.
    """
    user_id = data.get("_user_id")
    if not user_id:
        return fail("Unauthorized", 401)
    row = _own_contact(cur, user_id)
    if not row or not row.get("contact_number"):
        return fail("No mobile number on file for this account", 404)
    key = normalize_mobile(row["contact_number"])
    return _send(cur, data, "sms", key, "send_change_pin_otp")


def verify_change_pin_otp(cur, data, files, ts):
    """Change-PIN: verify a code against the caller's own mobile number
    (ownership check only — no mutation, mirrors `otp_validation`)."""
    user_id = data.get("_user_id")
    if not user_id:
        return fail("Unauthorized", 401)
    try:
        require(data, "otp_code")
    except ValueError as e:
        return fail(str(e), 400)
    row = _own_contact(cur, user_id)
    if not row or not row.get("contact_number"):
        return fail("No mobile number on file for this account", 404)
    key = normalize_mobile(row["contact_number"])
    if not _otp_matches(cur, key, str(data["otp_code"]).strip()):
        logger.info("verify_change_pin_otp: incorrect/expired code for user id=%s", user_id)
        return ok({"status": False, "success": False, "message": "OTP Expired or Incorrect"})
    return ok({"status": True, "success": True, "message": "OTP Success"})


def change_mpin(cur, data, files, ts):
    """Change-PIN: re-verify the OTP AND the current MPIN, then set a new one.

    Requires a user JWT. Re-validating the code here (rather than trusting the
    earlier verify step) ties the change to OTP possession, same as
    `reset_mpin`; additionally requiring the current MPIN means a stolen
    session token alone can't change it.
    """
    user_id = data.get("_user_id")
    if not user_id:
        return fail("Unauthorized", 401)
    try:
        require(data, "otp_code", "old_mpin", "new_mpin")
    except ValueError as e:
        return fail(str(e), 400)

    new_mpin = str(data["new_mpin"]).strip()
    if not (len(new_mpin) == 4 and new_mpin.isdigit()):
        return fail("MPIN must be exactly 4 digits", 400)

    row = _own_contact(cur, user_id)
    if not row or not row.get("contact_number"):
        return fail("No mobile number on file for this account", 404)

    key = normalize_mobile(row["contact_number"])
    if not _otp_matches(cur, key, str(data["otp_code"]).strip()):
        logger.info("change_mpin: incorrect/expired code for user id=%s", user_id)
        return ok({"status": False, "success": False, "message": "OTP Expired or Incorrect"})

    if not verify_mpin(str(data["old_mpin"]).strip(), row.get("mpin_salt"), row.get("mpin_hash")):
        logger.info("change_mpin: incorrect current PIN for user id=%s", user_id)
        return ok({"status": False, "success": False, "message": "Current PIN is incorrect"})

    salt, mpin_hash = hash_mpin(new_mpin)
    cur.execute(
        "UPDATE app_users SET mpin_hash=%s, mpin_salt=%s, updated_at=%s WHERE id=%s",
        (mpin_hash, salt, ts, user_id),
    )
    logger.info("change_mpin: pin changed for user id=%s", user_id)
    return ok({"status": True, "success": True, "message": "PIN changed successfully"})
