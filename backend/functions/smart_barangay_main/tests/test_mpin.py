from helpers import auth


def test_hash_then_verify_succeeds():
    salt, hashed = auth.hash_mpin("1234")
    assert auth.verify_mpin("1234", salt, hashed) is True


def test_verify_fails_on_wrong_mpin():
    salt, hashed = auth.hash_mpin("1234")
    assert auth.verify_mpin("9999", salt, hashed) is False


def test_random_salt_makes_hashes_differ():
    s1, h1 = auth.hash_mpin("1234")
    s2, h2 = auth.hash_mpin("1234")
    assert s1 != s2 and h1 != h2


def test_fixed_salt_is_deterministic():
    _, h1 = auth.hash_mpin("1234", salt="abcd")
    _, h2 = auth.hash_mpin("1234", salt="abcd")
    assert h1 == h2
