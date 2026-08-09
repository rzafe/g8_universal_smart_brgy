import base64
from requests_toolbelt import MultipartEncoder
from helpers import parse


def _make_event(fields):
    enc = MultipartEncoder(fields=fields)
    body = enc.to_string()
    return {
        "headers": {"Content-Type": enc.content_type},
        "body": base64.b64encode(body).decode(),
        "isBase64Encoded": True,
    }


def test_parses_text_fields():
    event = _make_event({"endpoint": "login", "token": "t", "username": "henry"})
    data, files = parse.parse_event(event)
    assert data["endpoint"] == "login"
    assert data["username"] == "henry"
    assert files == []


def test_parses_file_field():
    event = _make_event({
        "endpoint": "submit_barangay_id",
        "applicant_photo": ("photo.jpg", b"\xff\xd8\xff", "image/jpeg"),
    })
    data, files = parse.parse_event(event)
    assert data["endpoint"] == "submit_barangay_id"
    assert len(files) == 1
    assert files[0]["field_name"] == "applicant_photo"
    assert files[0]["filename"] == "photo.jpg"
    assert files[0]["content"].read() == b"\xff\xd8\xff"
