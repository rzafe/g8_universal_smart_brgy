import json
from io import BytesIO

from endpoints import kyc


def _valid_fields():
    return {
        "_user_id": "42", "region": "ncr", "province": "metro manila",
        "municipality": "manila", "barangay": "Poblacion",
        "gov_id_type": "passport", "gov_id_number": "P1234567",
        "first_name": "henry", "middle_name": "reyes", "last_name": "cruz",
        "suffix_name": "jr", "sex": "male", "civil_status": "single",
        "date_of_birth": "1995-01-01", "email": "Henry@Example.com",
        "contact_number": "0917", "street_address": "123 Rizal St",
    }


def _files():
    return [
        {"field_name": "gov_id_front", "filename": "id_front.jpg", "content": BytesIO(b"abc")},
        {"field_name": "face_picture", "filename": "face.jpg", "content": BytesIO(b"xyz")},
    ]


def test_submit_kyc_uppercases_profile_update(cur, tmp_path, monkeypatch):
    monkeypatch.setenv("LOCAL_UPLOADS_DIR", str(tmp_path))
    monkeypatch.delenv("S3_BUCKET_NAME", raising=False)
    res = kyc.submit_kyc(cur, _valid_fields(), _files(), "2026-06-04 10:00:00")
    body = json.loads(res["body"])
    assert res["statusCode"] == 201
    assert body["status"] is True
    update_calls = [
        (sql, params) for sql, params in cur.executed
        if "UPDATE app_users" in sql
    ]
    assert len(update_calls) == 1
    sql, params = update_calls[0]
    # Included fields are uppercased.
    assert "HENRY" in params
    assert "REYES" in params
    assert "CRUZ" in params
    assert "JR" in params
    assert "MALE" in params
    assert "SINGLE" in params
    assert "NCR" in params
    assert "METRO MANILA" in params
    assert "MANILA" in params
    # Excluded fields (email, barangay, street_address) keep original casing.
    assert "Henry@Example.com" in params
    assert "Poblacion" in params
    assert "123 Rizal St" in params
    assert "HENRY@EXAMPLE.COM" not in params


def test_submit_kyc_missing_required_field_400(cur):
    fields = _valid_fields()
    del fields["gov_id_number"]
    res = kyc.submit_kyc(cur, fields, _files(), "ts")
    assert res["statusCode"] == 400


def test_submit_kyc_missing_files_400(cur):
    res = kyc.submit_kyc(cur, _valid_fields(), [], "ts")
    assert res["statusCode"] == 400
