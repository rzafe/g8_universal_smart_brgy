"""SMS + email delivery for OTP (ported from the cebu_lgu `login_post` flow).

SMS goes out via the Synermaxx HTTP gateway; email OTP via SMTP (AWS WorkMail by
default). All transport credentials come from env (see template.yaml) — never the
request body. Both senders raise on misconfiguration/failure; callers swallow the
error so a delivery outage never blocks the OTP being stored (the master OTP and
retry still work).
"""
import json
import logging
import os
import re
import smtplib
from datetime import datetime, timedelta, timezone
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText

logger = logging.getLogger(__name__)

# ── SMS (Synermaxx) ──────────────────────────────────────────
SMS_URL = os.environ.get("SYNERMAXX_SMS_URL")
SMS_KEY = os.environ.get("SYNERMAXX_APPKEY")

# ── Email (SMTP / AWS WorkMail) ──────────────────────────────
# The "From"/login mailbox is selected per request by `sender_name`: 'g8corp'
# sends from the g8research mailbox, anything else from the default mailbox.
SMTP_HOST = os.environ.get("SMTP_HOST", "smtp.mail.us-east-1.awsapps.com")
SMTP_PORT = int(os.environ.get("SMTP_PORT", "465"))
SMTP_PASSWORD = os.environ.get("SMTP_PASSWORD")
SMTP_USER_G8CORP = os.environ.get("SMTP_USER_G8CORP", "no-reply@g8research.com")
SMTP_USER_DEFAULT = os.environ.get("SMTP_USER_DEFAULT", "no-reply@e-notary.awsapps.com")


def now_ph_dt():
    """Manila-local wall clock as a naive datetime (UTC+8)."""
    return datetime.now(timezone.utc).replace(tzinfo=None) + timedelta(hours=8)


def normalize_mobile(value):
    """Canonicalize a PH mobile number to `09XXXXXXXXX`.

    Accepts +63 / 63 / 9XXXXXXXXX / 09XXXXXXXXX forms. Falls back to the bare
    digits when the input doesn't match a known pattern (lenient on purpose so a
    slightly-off number never hard-fails the OTP flow)."""
    digits = re.sub(r"[\s\-+]", "", str(value or ""))
    if digits.startswith("63") and len(digits) == 12:
        return "0" + digits[2:]
    if digits.startswith("9") and len(digits) == 10:
        return "0" + digits
    if digits.startswith("09") and len(digits) == 11:
        return digits
    return digits


def smtp_user_for(sender_name):
    return SMTP_USER_G8CORP if sender_name == "g8corp" else SMTP_USER_DEFAULT


def send_sms(mobile, message, sender):
    """POST one SMS to the Synermaxx gateway. Raises on missing key or non-ACK."""
    if not SMS_KEY or not SMS_URL:
        raise ValueError("SMS gateway not configured")
    import requests  # transitive dep of requests-toolbelt; imported lazily

    mobile = normalize_mobile(mobile)
    resp = requests.post(
        SMS_URL,
        headers={"Content-Type": "application/json", "appkey": SMS_KEY},
        json={"mobilenum": mobile, "originator": sender, "fullmesg": message, "format": "json"},
        timeout=15,
    )
    data = resp.json()
    if data.get("code") == 200 and str(data.get("status", "")).upper() == "ACK":
        return data
    raise Exception(f"SMS failed: {data}")


def log_sms(cur, mobile, sender, msg, resp):
    cur.execute(
        "INSERT INTO sms_outbox (mobilenum, originator, message, provider_code, "
        "provider_status, transid, provider_response_json, date_created) "
        "VALUES (%s, %s, %s, %s, %s, %s, CAST(%s AS JSON), %s)",
        (mobile, sender, msg, resp.get("code"), resp.get("status"),
         resp.get("transid"), json.dumps(resp),
         now_ph_dt().strftime("%Y-%m-%d %H:%M:%S")),
    )


def send_email(to_addr, subject, body, html=None, from_addr=None):
    """Send a MIME multipart (plain + HTML) message over implicit-SSL SMTP."""
    from_addr = from_addr or SMTP_USER_DEFAULT
    if not from_addr or not SMTP_PASSWORD:
        raise ValueError("SMTP credentials not configured")
    message = MIMEMultipart("alternative")
    message["Subject"] = subject
    message["From"] = from_addr
    message["To"] = to_addr
    message.attach(MIMEText(body, "plain"))
    message.attach(MIMEText(html or f"<html><body>{body}</body></html>", "html"))
    server = smtplib.SMTP_SSL(SMTP_HOST, SMTP_PORT)
    try:
        server.login(from_addr, SMTP_PASSWORD)
        server.sendmail(from_addr, to_addr, message.as_string())
    finally:
        try:
            server.quit()
        except Exception:
            pass
