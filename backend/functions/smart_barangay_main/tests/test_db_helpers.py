import datetime
from helpers import db


def test_now_ph_format():
    s = db.now_ph()
    # 'YYYY-MM-DD HH:MM:SS'
    datetime.datetime.strptime(s, "%Y-%m-%d %H:%M:%S")


def test_sanitize_trims_and_nulls_empty():
    assert db.sanitize("  hi  ") == "hi"
    assert db.sanitize("   ") is None
    assert db.sanitize(None) is None


def test_serialize_row_converts_dates_and_nulls():
    row = {"a": datetime.date(2026, 6, 4), "b": None, "c": "x"}
    out = db.serialize_row(row)
    assert out["a"] == "2026-06-04"
    assert out["b"] == ""
    assert out["c"] == "x"


def test_generate_number_id_format(cur):
    cur.queue(None)  # no collision on first try
    num = db.generate_number_id(cur, "app_document_requests", prefix="BC", length=12)
    assert num.startswith("BC")
    assert num[2:].isdigit() and len(num[2:]) == 12


def test_uppercase_except_uppercases_included_fields():
    data = {"first_name": "henry", "last_name": "cruz"}
    result = db.uppercase_except(data, ["first_name", "last_name"], set())
    assert result == ["HENRY", "CRUZ"]


def test_uppercase_except_leaves_excluded_fields_as_is():
    data = {"first_name": "henry", "email": "Henry@Example.com"}
    result = db.uppercase_except(data, ["first_name", "email"], {"email"})
    assert result == ["HENRY", "Henry@Example.com"]


def test_uppercase_except_passes_through_none_and_empty():
    data = {"middle_name": "", "relationship": None}
    result = db.uppercase_except(data, ["middle_name", "relationship"], set())
    assert result == [None, None]


def test_uppercase_except_preserves_field_order():
    data = {"a": "x", "b": "y", "c": "z"}
    result = db.uppercase_except(data, ["c", "a", "b"], set())
    assert result == ["Z", "X", "Y"]
