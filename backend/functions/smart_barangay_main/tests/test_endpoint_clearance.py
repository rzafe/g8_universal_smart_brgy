import json

import pytest

from endpoints import clearance


def _valid_fields():
    return {
        "_user_id": "42", "requester_type": "myself", "purpose": "employment",
        "years_of_residency": "5", "relationship": "self", "first_name": "henry",
        "middle_name": "", "last_name": "cruz", "sex": "male", "civil_status": "single",
        "date_of_birth": "1995-01-01", "place_of_birth": "manila",
        "email": "Henry@Example.com", "contact_number": "0917",
        "region": "iii", "province": "bataan", "district": "1", "city": "balanga",
        "barangay": "Poblacion", "street_address": "123 Rizal St",
    }


def test_submit_clearance_inserts_and_returns_number(cur):
    cur.queue(None)   # generate_number_id collision check -> none
    res = clearance.submit_clearance(cur, _valid_fields(), [], "2026-06-04 10:00:00")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["application_number"].startswith("BC")
    assert body["document_type"] == "Barangay Clearance"
    insert_calls = [
        (sql, params) for sql, params in cur.executed
        if "INSERT INTO app_document_requests" in sql
    ]
    assert len(insert_calls) == 1
    sql, params = insert_calls[0]
    assert "document_type" in sql
    assert "CLEARANCE" in params
    # Included fields are uppercased on insert.
    assert "MYSELF" in params
    assert "EMPLOYMENT" in params
    assert "HENRY" in params
    assert "CRUZ" in params
    assert "MANILA" in params
    assert "BALANGA" in params
    # Excluded fields (email, barangay, street_address) keep their original casing.
    assert "Henry@Example.com" in params
    assert "Poblacion" in params
    assert "123 Rizal St" in params
    assert "HENRY@EXAMPLE.COM" not in params
    # A successful submission is mirrored into the cross-service history table
    # with service_type 'BARANGAY CLEARANCE'.
    history = [
        params for sql, params in cur.executed
        if "INSERT INTO app_transaction_history" in sql
    ]
    assert len(history) == 1
    assert "BARANGAY CLEARANCE" in history[0]
    assert body["application_number"] in history[0]
    # Both inserts committed as one transaction.
    assert cur.connection.committed is True
    assert cur.connection.rolled_back is False


def test_submit_clearance_rolls_back_when_history_insert_fails(cur):
    cur.queue(None)  # generate_number_id collision check -> none
    cur.fail_on = "app_transaction_history"  # 2nd insert blows up
    with pytest.raises(Exception):
        clearance.submit_clearance(cur, _valid_fields(), [], "2026-06-04 10:00:00")
    # The clearance insert must be rolled back, not left orphaned.
    assert cur.connection.rolled_back is True
    assert cur.connection.committed is False


def test_submit_clearance_missing_field_400(cur):
    fields = _valid_fields()
    del fields["purpose"]
    res = clearance.submit_clearance(cur, fields, [], "ts")
    assert res["statusCode"] == 400


def test_list_clearance_requests_returns_rows(cur):
    cur.queue([{"application_number": "BC1", "status": "PENDING"}])
    res = clearance.list_clearance_requests(cur, {"_user_id": "42"}, [], "ts")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["data"][0]["application_number"] == "BC1"
    sql, params = cur.executed[0]
    assert "FROM app_document_requests" in sql
    assert "document_type" in sql
    assert params == ("42", "CLEARANCE")
