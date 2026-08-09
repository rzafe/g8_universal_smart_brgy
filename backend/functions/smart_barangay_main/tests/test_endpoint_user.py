import json

from endpoints import user as user_ep

TS = "2026-06-04 10:00:00"


def _row(**over):
    row = {
        "id": 42, "first_name": "Henry",
        "middle_name": "", "last_name": "Cruz", "suffix_name": None,
        "email": "henry@example.com", "contact_number": "09171234567",
        "user_status": "NOT_VERIFIED", "status": "ACTIVE",
    }
    row.update(over)
    return row


def test_get_user_returns_profile_and_name(cur):
    cur.queue(_row())
    res = user_ep.get_user(cur, {"_user_id": "42"}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["status"] is True
    assert body["user_name"] == "Henry"
    assert body["full_name"] == "Henry Cruz"
    assert body["data"]["contact_number"] == "09171234567"
    assert body["data"]["user_status"] == "NOT_VERIFIED"


def test_get_user_without_jwt_returns_401(cur):
    res = user_ep.get_user(cur, {}, [], TS)
    assert res["statusCode"] == 401


def test_get_user_unknown_id_returns_404(cur):
    cur.queue(None)
    res = user_ep.get_user(cur, {"_user_id": "999"}, [], TS)
    assert res["statusCode"] == 404
