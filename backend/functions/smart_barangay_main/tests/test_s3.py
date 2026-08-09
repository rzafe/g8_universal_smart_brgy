from io import BytesIO
from helpers import s3


def test_generate_key_shape():
    key = s3.generate_key("barangay_id", 42, "photo.jpg")
    assert key.startswith("barangay_id/42/")
    assert key.endswith(".jpg")


def test_local_fallback_writes_files(tmp_path, monkeypatch):
    monkeypatch.setenv("LOCAL_UPLOADS_DIR", str(tmp_path))
    monkeypatch.delenv("S3_BUCKET_NAME", raising=False)
    files = [
        {"field_name": "applicant_photo", "filename": "p.jpg", "content": BytesIO(b"abc")},
        {"field_name": "government_id", "filename": "id.png", "content": BytesIO(b"xyz")},
    ]
    urls = s3.upload_files_from_list(files, "barangay_id", 42)
    assert set(urls.keys()) == {"applicant_photo", "government_id"}
    # files actually written under tmp_path
    written = list(tmp_path.rglob("*"))
    assert any(p.is_file() for p in written)
