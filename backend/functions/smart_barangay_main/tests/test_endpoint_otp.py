import json

import pytest

from endpoints import otp as otp_ep
from conftest import FakeCursor, FakeConn

TS = "2026-06-26 10:00:00"


@pytest.fixture(autouse=True)
def _no_real_delivery(monkeypatch):
    """Never hit the SMS/SMTP transports in unit tests."""
    monkeypatch.setattr(otp_ep, "send_sms", lambda *a, **k: {"code": 200, "status": "ACK"})
    monkeypatch.setattr(otp_ep, "send_email", lambda *a, **k: None)
    monkeypatch.setattr(otp_ep, "log_sms", lambda *a, **k: None)
    monkeypatch.setattr(otp_ep, "MASTER_OTP", "062890")


def _cur():
    cur = FakeCursor()
    FakeConn(cur)
    return cur


# ── otp_send ────────────────────────────────────────────────
def test_otp_send_first_of_day_stores_and_oks():
    cur = _cur()
    cur.queue(None)  # _daily_guard: no existing counter row
    res = otp_ep.otp_send(cur, {"mobile_number": "09171234567"}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["status"] is True
    sqls = " ".join(s for s, _ in cur.executed)
    assert "INSERT INTO app_otp_count" in sqls
    assert "INSERT INTO app_otp" in sqls


def test_otp_send_missing_mobile_400():
    cur = _cur()
    res = otp_ep.otp_send(cur, {}, [], TS)
    assert res["statusCode"] == 400


def test_otp_send_daily_cap_429():
    cur = _cur()
    cur.queue({"count": 10})  # already at the cap
    res = otp_ep.otp_send(cur, {"mobile_number": "09171234567"}, [], TS)
    assert res["statusCode"] == 429
    sqls = " ".join(s for s, _ in cur.executed)
    assert "INSERT INTO app_otp" not in sqls  # no code issued once capped


def test_otp_send_normalizes_to_09_form():
    cur = _cur()
    cur.queue(None)
    otp_ep.otp_send(cur, {"mobile_number": "+639171234567"}, [], TS)
    # The OTP row is keyed by the normalized number.
    otp_insert = [p for s, p in cur.executed if "INSERT INTO app_otp " in s][0]
    assert otp_insert[1] == "09171234567"


# ── otp_send_channel ────────────────────────────────────────
def test_otp_send_channel_sms_new_number_ok():
    cur = _cur()
    cur.queue(None)   # already-registered guard: no row
    cur.queue(None)   # daily guard: no counter
    res = otp_ep.otp_send_channel(
        cur, {"channel": "sms", "mobile_number": "09171234567"}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["channel"] == "sms"


def test_otp_send_channel_sms_existing_number_409():
    cur = _cur()
    cur.queue({"id": 5})  # number already registered
    res = otp_ep.otp_send_channel(
        cur, {"channel": "sms", "mobile_number": "09171234567"}, [], TS)
    assert res["statusCode"] == 409


def test_otp_send_channel_bad_channel_400():
    cur = _cur()
    res = otp_ep.otp_send_channel(cur, {"channel": "carrier-pigeon"}, [], TS)
    assert res["statusCode"] == 400


def test_otp_send_channel_email_new_ok():
    cur = _cur()
    cur.queue(None)   # email not registered
    cur.queue(None)   # daily guard
    res = otp_ep.otp_send_channel(
        cur, {"channel": "email", "email": "Juan@Email.com"}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["channel"] == "email"
    # email key is lowercased
    guard_params = [p for s, p in cur.executed if "FROM app_users WHERE email" in s][0]
    assert guard_params == ("juan@email.com",)


# ── otp_validation ──────────────────────────────────────────
def test_otp_validation_master_code_succeeds_returns_profile_without_mutation():
    cur = _cur()
    # Master code short-circuits the app_otp lookup; only the profile SELECT runs.
    cur.queue({"id": 42, "user_status": "NOT_VERIFIED",
               "first_name": "Henry", "last_name": "Cruz", "email": "",
               "contact_number": "09171234567"})
    res = otp_ep.otp_validation(
        cur, {"mobile_number": "09171234567", "otp_code": "062890"}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["success"] is True
    assert body["user_profile_id"] == "42"
    # Validation is a pure ownership check — it must NOT touch KYC state.
    sqls = " ".join(s for s, _ in cur.executed)
    assert "UPDATE app_users" not in sqls


def test_otp_validation_real_code_match_succeeds():
    cur = _cur()
    cur.queue({"id": 1})   # app_otp lookup -> a match
    cur.queue(None)        # profile SELECT -> no user row (still success)
    res = otp_ep.otp_validation(
        cur, {"mobile_number": "09171234567", "otp_code": "123456"}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["success"] is True


def test_otp_validation_wrong_code_returns_failure():
    cur = _cur()
    cur.queue(None)  # app_otp lookup -> no match
    res = otp_ep.otp_validation(
        cur, {"mobile_number": "09171234567", "otp_code": "000000"}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["success"] is False
    sqls = " ".join(s for s, _ in cur.executed)
    assert "UPDATE app_users" not in sqls  # no verification on a bad code


def test_otp_validation_missing_code_400():
    cur = _cur()
    res = otp_ep.otp_validation(cur, {"mobile_number": "09171234567"}, [], TS)
    assert res["statusCode"] == 400


def test_otp_validation_email_channel_matches_by_email():
    cur = _cur()
    cur.queue({"id": 7})  # app_otp lookup keyed by email
    cur.queue({"id": 7, "user_status": "VERIFIED",
               "email": "juan@email.com", "contact_number": ""})
    res = otp_ep.otp_validation(
        cur, {"channel": "email", "email": "Juan@Email.com", "otp_code": "654321"}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["success"] is True
    # OTP lookup is keyed by the lowercased email (params = otp_code, key, now).
    lookup = [p for s, p in cur.executed if "FROM app_otp" in s][0]
    assert lookup[1] == "juan@email.com"


# ── otp_send_reset (forgot-PIN send) ────────────────────────
def test_otp_send_reset_existing_account_ok():
    cur = _cur()
    cur.queue({"id": 5})  # account exists
    cur.queue(None)       # daily guard: no counter row
    res = otp_ep.otp_send_reset(
        cur, {"channel": "sms", "mobile_number": "09171234567"}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["status"] is True
    sqls = " ".join(s for s, _ in cur.executed)
    assert "INSERT INTO app_otp" in sqls


def test_otp_send_reset_unknown_account_404():
    cur = _cur()
    cur.queue(None)  # no account
    res = otp_ep.otp_send_reset(
        cur, {"channel": "sms", "mobile_number": "09171234567"}, [], TS)
    assert res["statusCode"] == 404
    sqls = " ".join(s for s, _ in cur.executed)
    assert "INSERT INTO app_otp" not in sqls  # no code issued for a non-user


def test_otp_send_reset_bad_channel_400():
    cur = _cur()
    res = otp_ep.otp_send_reset(cur, {"channel": "smoke-signal"}, [], TS)
    assert res["statusCode"] == 400


# ── reset_mpin (forgot-PIN reset) ───────────────────────────
def test_reset_mpin_success_updates_pin():
    cur = _cur()
    cur.queue({"id": 9})  # account exists
    cur.queue({"id": 1})  # app_otp lookup -> match
    res = otp_ep.reset_mpin(
        cur, {"mobile_number": "09171234567", "otp_code": "123456", "new_mpin": "4321"}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["success"] is True
    sqls = " ".join(s for s, _ in cur.executed)
    assert "UPDATE app_users SET mpin_hash" in sqls


def test_reset_mpin_master_code_success_no_otp_lookup():
    cur = _cur()
    cur.queue({"id": 9})  # account exists (master code skips the app_otp lookup)
    res = otp_ep.reset_mpin(
        cur, {"mobile_number": "09171234567", "otp_code": "062890", "new_mpin": "4321"}, [], TS)
    assert res["statusCode"] == 200
    assert json.loads(res["body"])["success"] is True
    assert not any("FROM app_otp" in s for s, _ in cur.executed)


def test_reset_mpin_bad_pin_400():
    cur = _cur()
    res = otp_ep.reset_mpin(
        cur, {"mobile_number": "09171234567", "otp_code": "123456", "new_mpin": "12"}, [], TS)
    assert res["statusCode"] == 400


def test_reset_mpin_unknown_account_404():
    cur = _cur()
    cur.queue(None)  # no account
    res = otp_ep.reset_mpin(
        cur, {"mobile_number": "09171234567", "otp_code": "123456", "new_mpin": "4321"}, [], TS)
    assert res["statusCode"] == 404


def test_reset_mpin_wrong_code_does_not_update():
    cur = _cur()
    cur.queue({"id": 9})  # account exists
    cur.queue(None)       # app_otp lookup -> no match
    res = otp_ep.reset_mpin(
        cur, {"mobile_number": "09171234567", "otp_code": "000000", "new_mpin": "4321"}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["success"] is False
    sqls = " ".join(s for s, _ in cur.executed)
    assert "UPDATE app_users SET mpin_hash" not in sqls
