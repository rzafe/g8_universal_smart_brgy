import json

from endpoints import document as document_ep

TS = "2026-06-04 10:00:00"
KEY = "barangay_id/42/photo_abcd1234.jpg"


def test_get_document_url_unauthorized(cur):
    res = document_ep.get_document_url(cur, {}, [], TS)
    assert res["statusCode"] == 401


def test_get_document_url_missing_key(cur):
    res = document_ep.get_document_url(cur, {"_user_id": "42"}, [], TS)
    assert res["statusCode"] == 400


def test_get_document_url_forbidden_other_user(cur):
    # Key belongs to user 99; caller is 42 -> IDOR blocked.
    res = document_ep.get_document_url(
        cur, {"_user_id": "42", "key": "barangay_id/99/x.jpg"}, [], TS
    )
    assert res["statusCode"] == 403


def test_get_document_url_success_with_key(cur):
    res = document_ep.get_document_url(cur, {"_user_id": "42", "key": KEY}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["status"] is True
    assert body["key"] == KEY
    assert body["url"]
    assert body["expires_in"] == 300


def test_get_document_url_accepts_stored_url(cur):
    url = f"https://smart-barangay-s3.s3.amazonaws.com/{KEY}"
    res = document_ep.get_document_url(cur, {"_user_id": "42", "url": url}, [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["key"] == KEY
