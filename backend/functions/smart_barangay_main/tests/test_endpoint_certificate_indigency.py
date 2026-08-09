import json

import pytest

from endpoints import certificate_indigency


def _valid_fields():
    return {
        "_user_id": "42", "requester_type": "myself", "purpose": "financial assistance",
        "years_of_residency": "5", "relationship": "self", "first_name": "henry",
        "middle_name": "", "last_name": "cruz", "sex": "male", "civil_status": "single",
        "date_of_birth": "1995-01-01", "place_of_birth": "manila",
        "email": "Henry@Example.com", "contact_number": "0917",
        "region": "iii", "province": "bataan", "district": "1", "city": "balanga",
        "barangay": "Poblacion", "street_address": "123 Rizal St",
    }


def test_submit_inserts_and_returns_number(cur):
    cur.queue(None)   # generate_number_id collision check -> none
    res = certificate_indigency.submit_certificate_indigency(
        cur, _valid_fields(), [], "2026-06-04 10:00:00")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["application_number"].startswith("CI")
    assert body["document_type"] == "Certificate of Indigency"
    insert_calls = [
        (sql, params) for sql, params in cur.executed
        if "INSERT INTO app_document_requests" in sql
    ]
    assert len(insert_calls) == 1
    sql, params = insert_calls[0]
    assert "document_type" in sql
    assert "INDIGENCY" in params
    assert "MYSELF" in params
    assert "FINANCIAL ASSISTANCE" in params
    assert "HENRY" in params
    assert "CRUZ" in params
    assert "Henry@Example.com" in params
    assert "Poblacion" in params
    assert "123 Rizal St" in params
    assert "HENRY@EXAMPLE.COM" not in params
    history = [
        params for sql, params in cur.executed
        if "INSERT INTO app_transaction_history" in sql
    ]
    assert len(history) == 1
    assert "CERTIFICATE OF INDIGENCY" in history[0]
    assert body["application_number"] in history[0]
    assert cur.connection.committed is True
    assert cur.connection.rolled_back is False


def test_submit_rolls_back_when_history_insert_fails(cur):
    cur.queue(None)
    cur.fail_on = "app_transaction_history"
    with pytest.raises(Exception):
        certificate_indigency.submit_certificate_indigency(
            cur, _valid_fields(), [], "2026-06-04 10:00:00")
    assert cur.connection.rolled_back is True
    assert cur.connection.committed is False


def test_submit_missing_field_400(cur):
    fields = _valid_fields()
    del fields["purpose"]
    res = certificate_indigency.submit_certificate_indigency(cur, fields, [], "ts")
    assert res["statusCode"] == 400


def test_list_returns_rows(cur):
    cur.queue([{"application_number": "CI1", "status": "PENDING"}])
    res = certificate_indigency.list_certificate_indigency_requests(
        cur, {"_user_id": "42"}, [], "ts")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["data"][0]["application_number"] == "CI1"
    sql, params = cur.executed[0]
    assert "FROM app_document_requests" in sql
    assert "document_type" in sql
    assert params == ("42", "INDIGENCY")
