import json
import pytest
from helpers import auth as auth_helper
from endpoints import auth as auth_ep
from conftest import FakeCursor, FakeConn


def _user_row(mpin="1234"):
    salt, hashed = auth_helper.hash_mpin(mpin)
    return {
        "id": 42, "mpin_salt": salt, "mpin_hash": hashed,
        "first_name": "Henry", "middle_name": "", "last_name": "Cruz",
        "email": "henry@example.com", "contact_number": "0917",
    }


def test_login_success_returns_jwt_and_profile(cur):
    cur.queue(_user_row())          # SELECT user
    res = auth_ep.login(cur, {"mobile_number": "0917", "mpin": "1234"}, [], "2026-06-04 10:00:00")
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["status"] is True
    assert body["jwt"] and body["refresh_token"]
    assert body["user_profile_id"] == "42"
    assert body["data"]["contact_number"] == "0917"


def test_login_wrong_mpin_returns_401(cur):
    cur.queue(_user_row())
    res = auth_ep.login(cur, {"mobile_number": "0917", "mpin": "0000"}, [], "ts")
    assert res["statusCode"] == 401


def test_login_unknown_user_returns_401(cur):
    cur.queue(None)
    res = auth_ep.login(cur, {"mobile_number": "0000", "mpin": "1234"}, [], "ts")
    assert res["statusCode"] == 401


def test_login_missing_fields_returns_400(cur):
    res = auth_ep.login(cur, {"mobile_number": "0917"}, [], "ts")
    assert res["statusCode"] == 400


def test_refresh_handler_issues_new_access_token(monkeypatch):
    fake_cur = FakeCursor()
    fake_cur.queue({"user_id": "42"})   # validate_refresh_token SELECT
    fake_conn = FakeConn(fake_cur)
    monkeypatch.setattr(auth_ep, "get_conn", lambda db=None: fake_conn)
    res = auth_ep.refresh_token_handler({"refresh_token": "good"})
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["access_token"]


def test_refresh_handler_bad_token_401(monkeypatch):
    fake_cur = FakeCursor()
    fake_cur.queue(None)
    fake_conn = FakeConn(fake_cur)
    monkeypatch.setattr(auth_ep, "get_conn", lambda db=None: fake_conn)
    res = auth_ep.refresh_token_handler({"refresh_token": "bad"})
    assert res["statusCode"] == 401
