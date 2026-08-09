from helpers import auth


def test_issue_and_verify_roundtrip():
    token = auth.issue_jwt("42")
    assert auth.verify_jwt("Bearer " + token) == "42"


def test_verify_without_bearer_prefix_also_works():
    token = auth.issue_jwt(7)
    assert auth.verify_jwt(token) == "7"


def test_verify_none_or_garbage_returns_none():
    assert auth.verify_jwt(None) is None
    assert auth.verify_jwt("Bearer not.a.jwt") is None


def test_expired_token_returns_none():
    token = auth.issue_jwt("42", ttl_seconds=-10)
    assert auth.verify_jwt("Bearer " + token) is None
