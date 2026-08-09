"""End-to-end-ish test: drive lambda_handler for login then a protected call,
using FakeConn so no MySQL/AWS is needed. Proves the full request path wiring."""
import base64
import json
from requests_toolbelt import MultipartEncoder

import lambda_function as lf
from helpers import auth as auth_helper
from conftest import FakeCursor, FakeConn


def _event(fields, auth_header=None):
    enc = MultipartEncoder(fields=fields)
    headers = {"Content-Type": enc.content_type}
    if auth_header:
        headers["Authorization"] = auth_header
    return {"httpMethod": "POST", "path": "/", "resource": "/", "headers": headers,
            "body": base64.b64encode(enc.to_string()).decode(), "isBase64Encoded": True}


def test_login_then_dashboard_flow(monkeypatch):
    salt, hashed = auth_helper.hash_mpin("1234")
    user_row = {"id": 42, "mpin_salt": salt, "mpin_hash": hashed,
                "first_name": "Henry", "middle_name": "", "last_name": "Cruz",
                "email": "h@example.com", "contact_number": "0917"}

    login_cur = FakeCursor(); login_cur.queue(user_row)
    dash_cur = FakeCursor()
    dash_cur.queue({"first_name": "Henry"})  # user
    dash_cur.queue([{"id": "u1", "title": "Hi", "image_url": None}])  # updates
    dash_cur.queue([{"doc_key": "barangay_clearance", "label": "Barangay Clearance", "tint": "peach"}])

    conns = {"login": FakeConn(login_cur), "dash": FakeConn(dash_cur)}
    state = {"next": "login"}
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: conns[state["next"]])

    # 1) login
    res = lf.lambda_handler(_event({"endpoint": "login", "token": "t", "db_name": "smart_barangay_360_db",
                                    "mobile_number": "0917", "mpin": "1234"}), None)
    body = json.loads(res["body"])
    assert body["status"] is True and body["jwt"]
    jwt_token = body["jwt"]

    # 2) dashboard with the issued JWT
    state["next"] = "dash"
    res2 = lf.lambda_handler(_event({"endpoint": "get_dashboard", "token": "t", "db_name": "smart_barangay_360_db"},
                                    auth_header="Bearer " + jwt_token), None)
    body2 = json.loads(res2["body"])
    assert res2["statusCode"] == 200
    assert body2["user_name"] == "Henry"
    assert body2["documents"][0]["id"] == "barangay_clearance"
