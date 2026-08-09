import json

from endpoints import my_requests


def test_list_returns_rows_across_all_document_types(cur):
    cur.queue([
        {"application_number": "CI1", "document_type": "INDIGENCY",
         "status": "PENDING", "created_at": "2026-06-09T10:00:00"},
        {"application_number": "BC1", "document_type": "CLEARANCE",
         "status": "PENDING", "created_at": "2026-06-08T09:00:00"},
    ])
    res = my_requests.list_my_requests(cur, {"_user_id": "42"}, [], "ts")
    body = json.loads(res["body"])

    assert res["statusCode"] == 200
    assert body["status"] is True
    assert len(body["data"]) == 2
    assert body["data"][0]["application_number"] == "CI1"
    assert body["data"][1]["document_type"] == "CLEARANCE"

    sql, params = cur.executed[0]
    assert "FROM app_document_requests" in sql
    assert "WHERE user_id=%s" in sql
    assert "ORDER BY created_at DESC" in sql
    assert params == ("42",)


def test_list_unauthorized_without_user_id():
    from tests.conftest import FakeCursor
    cur = FakeCursor()
    res = my_requests.list_my_requests(cur, {}, [], "ts")
    assert res["statusCode"] == 401
    assert cur.executed == []


def test_list_returns_empty_list_when_no_requests(cur):
    cur.queue([])
    res = my_requests.list_my_requests(cur, {"_user_id": "7"}, [], "ts")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["data"] == []
