import json

from endpoints import register as register_ep
from conftest import FakeCursor, FakeConn

TS = "2026-06-04 10:00:00"


def _payload(**over):
    data = {
        "mpin": "1234",
        "first_name": "henry", "last_name": "cruz", "middle_name": "reyes",
        "suffix_name": "jr", "sex": "male",
        "mobile_number": "09171234567", "email": "Henry@Example.com",
        "region": "iii", "province": "bataan", "municipality": "balanga",
        "barangay": "Poblacion", "street_address": "123 Rizal St",
    }
    data.update(over)
    return data


def _fresh():
    """A cursor wired to a connection, with the duplicate-check SELECT empty."""
    cur = FakeCursor()
    FakeConn(cur)              # sets cur.connection
    cur.lastrowid = 42
    cur.queue(None)            # SELECT id FROM app_users WHERE contact_number -> none
    return cur


def test_register_success_creates_user_and_autologs_in():
    cur = _fresh()
    res = register_ep.register(cur, _payload(), [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 201
    assert body["status"] is True
    assert body["jwt"] and body["refresh_token"]
    assert body["user_profile_id"] == "42"
    assert body["data"]["contact_number"] == "09171234567"
    # Writes to app_users only (the auth table login/dashboard read).
    tables = " ".join(sql for sql, _ in cur.executed)
    assert "INSERT INTO app_users" in tables
    assert "app_user_profile" not in tables
    insert_calls = [
        (sql, params) for sql, params in cur.executed
        if "INSERT INTO app_users" in sql
    ]
    assert len(insert_calls) == 1
    sql, params = insert_calls[0]
    # Included fields are uppercased on insert.
    assert "HENRY" in params
    assert "CRUZ" in params
    assert "REYES" in params
    assert "JR" in params
    assert "MALE" in params
    assert "III" in params
    assert "BATAAN" in params
    assert "BALANGA" in params
    # Excluded fields (email, barangay, street_address) keep original casing.
    assert "Henry@Example.com" in params
    assert "Poblacion" in params
    assert "123 Rizal St" in params
    assert "HENRY@EXAMPLE.COM" not in params


def test_register_duplicate_mobile_returns_409():
    cur = FakeCursor()
    FakeConn(cur)
    cur.queue({"id": 7})       # mobile number already registered
    res = register_ep.register(cur, _payload(), [], TS)
    assert res["statusCode"] == 409
    assert json.loads(res["body"])["status"] is False


def test_register_bad_mpin_returns_400():
    cur = _fresh()
    res = register_ep.register(cur, _payload(mpin="12"), [], TS)
    assert res["statusCode"] == 400


def test_register_missing_fields_returns_400():
    cur = _fresh()
    res = register_ep.register(cur, {"mpin": "1234"}, [], TS)
    assert res["statusCode"] == 400


def test_register_missing_mobile_returns_400():
    cur = _fresh()
    res = register_ep.register(
        cur, _payload(mobile_number="", contact_number=""), [], TS)
    assert res["statusCode"] == 400
