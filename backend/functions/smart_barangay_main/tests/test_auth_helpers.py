import json
import pytest
from helpers import auth


def test_ok_wraps_body_and_headers():
    res = auth.ok({"status": True, "x": 1})
    assert res["statusCode"] == 200
    assert res["headers"]["Content-Type"] == "application/json"
    assert json.loads(res["body"]) == {"status": True, "x": 1}


def test_fail_sets_status_false_and_code():
    res = auth.fail("nope", 403)
    assert res["statusCode"] == 403
    assert json.loads(res["body"]) == {"status": False, "message": "nope"}


def test_require_passes_when_present():
    auth.require({"a": "1", "b": "2"}, "a", "b")  # no raise


def test_require_raises_on_missing_or_empty():
    with pytest.raises(ValueError):
        auth.require({"a": "1", "b": ""}, "a", "b")
    with pytest.raises(ValueError):
        auth.require({"a": "1"}, "a", "c")
