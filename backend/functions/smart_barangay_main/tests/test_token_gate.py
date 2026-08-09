import pytest
from helpers import auth
from conftest import FakeCursor, FakeConn


def test_create_refresh_token_inserts_and_returns(cur):
    token = auth.create_refresh_token(cur, "42")
    assert isinstance(token, str) and len(token) >= 16
    sql, params = cur.executed[-1]
    assert "app_refresh_tokens" in sql
    assert "42" in [str(p) for p in params]


def test_validate_refresh_token_returns_user_id(cur):
    cur.queue({"user_id": "42"})
    assert auth.validate_refresh_token(cur, "sometoken") == "42"


def test_validate_refresh_token_returns_none_when_missing(cur):
    assert auth.validate_refresh_token(cur, "bad") is None


def test_check_token_accepts_known_app_token(monkeypatch):
    fake_cur = FakeCursor()
    fake_cur.queue([{"value": "smart_barangay_app_token"}])  # fetchall row set
    fake_conn = FakeConn(fake_cur)
    monkeypatch.setattr(auth, "get_conn", lambda db=None: fake_conn)
    # app token = 13-char prefix + the stored value
    result = auth.check_token("1234567890123smart_barangay_app_token", "smart_barangay_360_db")
    assert result is fake_conn


def test_check_token_rejects_unknown(monkeypatch):
    fake_cur = FakeCursor()
    fake_cur.queue([{"value": "smart_barangay_app_token"}])
    fake_conn = FakeConn(fake_cur)
    monkeypatch.setattr(auth, "get_conn", lambda db=None: fake_conn)
    assert auth.check_token("0000000000000wrongtokenvalue", "smart_barangay_360_db") is None
