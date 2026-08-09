import json

from endpoints import profile as profile_ep

TS = "2026-07-04 10:00:00"


def _user(**over):
    row = {
        "id": 42, "first_name": "Henry",
        "middle_name": "", "last_name": "Cruz", "suffix_name": None,
        "sex": "MALE", "civil_status": "SINGLE", "date_of_birth": "1990-01-01",
        "email": "henry@example.com", "contact_number": "09171234567",
        "region": "VII", "province": "CEBU", "district": None,
        "municipality": "CEBU CITY", "barangay": "LUZ", "street_address": "12 Mango St",
    }
    row.update(over)
    return row


# ── request_profile_update ────────────────────────────────────────────────

def test_request_without_jwt_returns_401(cur):
    res = profile_ep.request_profile_update(cur, {"updates": []}, [], TS)
    assert res["statusCode"] == 401


def test_request_missing_updates_returns_400(cur):
    res = profile_ep.request_profile_update(cur, {"_user_id": "42"}, [], TS)
    assert res["statusCode"] == 400


def test_request_unknown_user_returns_404(cur):
    cur.queue(None)  # SELECT app_users -> no row
    res = profile_ep.request_profile_update(
        cur, {"_user_id": "42", "updates": [{"field_name": "email", "requested_value": "x@y.z"}]}, [], TS
    )
    assert res["statusCode"] == 404


def test_request_inserts_only_allowed_fields(cur):
    cur.queue(_user())
    updates = [
        {"field_name": "email", "requested_value": "new@example.com"},
        {"field_name": "user_status", "requested_value": "VERIFIED"},  # not allowed -> ignored
        {"field_name": "last_name", "requested_value": "Reyes"},
    ]
    res = profile_ep.request_profile_update(
        cur, {"_user_id": "42", "updates": updates}, [], TS
    )
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["status"] is True
    assert body["count"] == 2  # email + last_name; user_status dropped

    inserts = [sql for sql, _ in cur.executed if "INSERT INTO app_profile_update_requests" in sql]
    assert len(inserts) == 2
    # current_value comes from the fetched user row (email snapshot).
    email_params = [p for sql, p in cur.executed if "INSERT" in sql and p[1] == "email"][0]
    assert email_params[2] == "henry@example.com"      # current_value
    assert email_params[3] == "new@example.com"        # requested_value


def test_request_accepts_json_string_updates(cur):
    cur.queue(_user())
    updates = json.dumps([{"field_name": "barangay", "requested_value": "SAWANG CALERO"}])
    res = profile_ep.request_profile_update(
        cur, {"_user_id": "42", "updates": updates}, [], TS
    )
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["count"] == 1


def test_request_all_invalid_fields_returns_400(cur):
    cur.queue(_user())
    res = profile_ep.request_profile_update(
        cur, {"_user_id": "42", "updates": [{"field_name": "id", "requested_value": "1"}]}, [], TS
    )
    assert res["statusCode"] == 400
    assert json.loads(res["body"])["status"] is False


# ── get_profile_update_requests ───────────────────────────────────────────

def test_get_without_jwt_returns_401(cur):
    res = profile_ep.get_profile_update_requests(cur, {}, [], TS)
    assert res["statusCode"] == 401


def test_get_returns_rows(cur):
    cur.queue([
        {"id": 1, "field_name": "email", "current_value": "a@b.c",
         "requested_value": "x@y.z", "status": "PENDING", "admin_remarks": None,
         "requested_at": "2026-07-04 09:00:00", "reviewed_at": None},
    ])
    res = profile_ep.get_profile_update_requests(cur, {"_user_id": "42"}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["status"] is True
    assert len(body["requests"]) == 1
    assert body["requests"][0]["field_name"] == "email"
    assert body["requests"][0]["admin_remarks"] == ""  # serialize_row nulls -> ""
