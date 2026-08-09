import base64
import json
from requests_toolbelt import MultipartEncoder

import lambda_function as lf
from helpers import auth as auth_helper
from conftest import FakeCursor, FakeConn


def _multipart_event(fields, path="/", method="POST", auth_header=None):
    enc = MultipartEncoder(fields=fields)
    headers = {"Content-Type": enc.content_type}
    if auth_header:
        headers["Authorization"] = auth_header
    return {
        "httpMethod": method, "path": path, "resource": path,
        "headers": headers,
        "body": base64.b64encode(enc.to_string()).decode(),
        "isBase64Encoded": True,
    }


def _patch_conn(monkeypatch, cur):
    conn = FakeConn(cur)
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: conn)
    monkeypatch.setattr(lf, "get_conn", lambda db=None: conn)
    return conn


def test_options_returns_200():
    res = lf.lambda_handler({"httpMethod": "OPTIONS", "headers": {}}, None)
    assert res["statusCode"] == 200


def test_missing_token_or_endpoint_fails(monkeypatch):
    cur = FakeCursor()
    _patch_conn(monkeypatch, cur)
    event = _multipart_event({"endpoint": "login"})  # no token
    res = lf.lambda_handler(event, None)
    assert json.loads(res["body"])["status"] is False


def test_bad_app_token_returns_403(monkeypatch):
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: None)
    event = _multipart_event({"endpoint": "login", "token": "x", "db_name": "smart_barangay_360_db"})
    res = lf.lambda_handler(event, None)
    assert res["statusCode"] == 403


def test_public_login_dispatches(monkeypatch):
    cur = FakeCursor()
    _patch_conn(monkeypatch, cur)
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: FakeConn(cur))
    monkeypatch.setitem(lf.ROUTES, "login", lambda c, d, f, ts: auth_helper.ok({"status": True, "hit": "login"}))
    event = _multipart_event({"endpoint": "login", "token": "t", "db_name": "smart_barangay_360_db"})
    res = lf.lambda_handler(event, None)
    assert json.loads(res["body"])["hit"] == "login"


def test_protected_without_jwt_returns_401(monkeypatch):
    cur = FakeCursor()
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: FakeConn(cur))
    event = _multipart_event({"endpoint": "get_dashboard", "token": "t", "db_name": "smart_barangay_360_db"})
    res = lf.lambda_handler(event, None)
    assert res["statusCode"] == 401


def test_protected_with_valid_jwt_injects_user_id(monkeypatch):
    cur = FakeCursor()
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: FakeConn(cur))
    captured = {}
    def fake_dash(c, d, f, ts):
        captured["uid"] = d.get("_user_id")
        return auth_helper.ok({"status": True})
    monkeypatch.setitem(lf.ROUTES, "get_dashboard", fake_dash)
    token = auth_helper.issue_jwt("42")
    event = _multipart_event(
        {"endpoint": "get_dashboard", "token": "t", "db_name": "smart_barangay_360_db"},
        auth_header="Bearer " + token,
    )
    res = lf.lambda_handler(event, None)
    assert res["statusCode"] == 200
    assert captured["uid"] == "42"


def test_refresh_path_routes_to_refresh_handler(monkeypatch):
    monkeypatch.setattr(lf.auth_ep, "refresh_token_handler", lambda body: auth_helper.ok({"access_token": "new"}))
    event = {"httpMethod": "POST", "path": "/auth/refresh-token", "resource": "/auth/refresh-token",
             "headers": {"Content-Type": "application/json"},
             "body": json.dumps({"refresh_token": "r"}), "isBase64Encoded": False}
    res = lf.lambda_handler(event, None)
    assert json.loads(res["body"])["access_token"] == "new"


def test_unknown_endpoint_fails(monkeypatch):
    cur = FakeCursor()
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: FakeConn(cur))
    token = auth_helper.issue_jwt("42")
    event = _multipart_event(
        {"endpoint": "does_not_exist", "token": "t", "db_name": "smart_barangay_360_db"},
        auth_header="Bearer " + token,
    )
    res = lf.lambda_handler(event, None)
    assert json.loads(res["body"])["status"] is False
