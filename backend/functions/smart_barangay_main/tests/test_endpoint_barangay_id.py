import json
from io import BytesIO

import pytest

from endpoints import barangay_id


def _valid_fields():
    return {
        "_user_id": "42", "first_name": "henry", "middle_name": "", "last_name": "cruz",
        "sex": "male", "civil_status": "single", "date_of_birth": "1995-01-01",
        "place_of_birth": "manila", "nationality": "filipino", "email": "Henry@Example.com",
        "contact_number": "0917", "region": "ncr", "province": "metro manila",
        "city": "manila", "street_address": "123 Rizal St", "sitio_purok": "Purok 1",
        "barangay": "Poblacion", "years_of_residency": "5", "occupation": "teacher",
        "blood_type": "o+", "emergency_contact_name": "ana", "emergency_contact_number": "0918",
        "emergency_relationship": "sister",
    }


def _files():
    return [
        {"field_name": "applicant_photo", "filename": "p.jpg", "content": BytesIO(b"abc")},
        {"field_name": "government_id", "filename": "id.jpg", "content": BytesIO(b"xyz")},
    ]


def test_submit_barangay_id_uploads_and_inserts(cur, tmp_path, monkeypatch):
    monkeypatch.setenv("LOCAL_UPLOADS_DIR", str(tmp_path))
    monkeypatch.delenv("S3_BUCKET_NAME", raising=False)
    cur.queue(None)  # number-id collision check
    res = barangay_id.submit_barangay_id(cur, _valid_fields(), _files(), "2026-06-04 10:00:00")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["application_number"].startswith("BID")
    assert body["document_type"] == "Barangay ID"
    insert_calls = [
        (sql, params) for sql, params in cur.executed
        if "INSERT INTO app_barangay_id_applications" in sql
    ]
    assert len(insert_calls) == 1
    sql, params = insert_calls[0]
    # Included fields are uppercased on insert.
    assert "HENRY" in params
    assert "CRUZ" in params
    assert "MALE" in params
    assert "FILIPINO" in params
    assert "NCR" in params
    assert "METRO MANILA" in params
    assert "MANILA" in params
    assert "TEACHER" in params
    assert "O+" in params
    assert "ANA" in params
    assert "SISTER" in params
    # Excluded fields (email, barangay, street_address, sitio_purok) keep original casing.
    assert "Henry@Example.com" in params
    assert "Poblacion" in params
    assert "123 Rizal St" in params
    assert "Purok 1" in params
    assert "HENRY@EXAMPLE.COM" not in params
    # Mirrored into history with service_type 'BARANGAY ID', committed atomically.
    history = [
        params for sql, params in cur.executed
        if "INSERT INTO app_transaction_history" in sql
    ]
    assert len(history) == 1
    assert "BARANGAY ID" in history[0]
    assert body["application_number"] in history[0]
    assert cur.connection.committed is True


def test_submit_barangay_id_rolls_back_when_history_insert_fails(
    cur, tmp_path, monkeypatch
):
    monkeypatch.setenv("LOCAL_UPLOADS_DIR", str(tmp_path))
    monkeypatch.delenv("S3_BUCKET_NAME", raising=False)
    cur.queue(None)  # number-id collision check
    cur.fail_on = "app_transaction_history"
    with pytest.raises(Exception):
        barangay_id.submit_barangay_id(cur, _valid_fields(), _files(), "ts")
    assert cur.connection.rolled_back is True
    assert cur.connection.committed is False


def test_submit_barangay_id_requires_two_docs(cur):
    res = barangay_id.submit_barangay_id(cur, _valid_fields(), [], "ts")
    assert res["statusCode"] == 400


def test_list_barangay_id_applications_returns_rows(cur):
    cur.queue([{"application_number": "BID1", "status": "PENDING"}])
    res = barangay_id.list_barangay_id_applications(cur, {"_user_id": "42"}, [], "ts")
    body = json.loads(res["body"])
    assert body["data"][0]["application_number"] == "BID1"
