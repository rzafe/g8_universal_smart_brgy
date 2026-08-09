import json
from endpoints import locations


def test_no_filter_returns_regions(cur):
    cur.queue([{"name": "REGION III"}, {"name": "REGION IV-A"}])
    res = locations.get_locations(cur, {}, [], "ts")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["level"] == "region"
    assert body["items"] == ["REGION III", "REGION IV-A"]
    # No parent filters -> only the NOT NULL / non-empty guards, no params.
    sql, params = cur.executed[0]
    assert "`region`" in sql
    assert params == []


def test_region_returns_provinces(cur):
    cur.queue([{"name": "BATAAN"}, {"name": "BULACAN"}])
    res = locations.get_locations(cur, {"region": "REGION III"}, [], "ts")
    body = json.loads(res["body"])
    assert body["level"] == "province"
    assert body["items"] == ["BATAAN", "BULACAN"]
    sql, params = cur.executed[0]
    assert "`province`" in sql
    assert "`region`=%s" in sql
    assert params == ["REGION III"]


def test_region_and_province_returns_cities(cur):
    cur.queue([{"name": "BALANGA CITY"}])
    res = locations.get_locations(
        cur, {"region": "REGION III", "province": "BATAAN"}, [], "ts"
    )
    body = json.loads(res["body"])
    assert body["level"] == "city_municipality"
    assert params_of(cur) == ["REGION III", "BATAAN"]


def test_full_chain_returns_barangays(cur):
    cur.queue([{"name": "POBLACION"}, {"name": "TENEJERO"}])
    res = locations.get_locations(
        cur,
        {
            "region": "REGION III",
            "province": "BATAAN",
            "city_municipality": "BALANGA CITY",
        },
        [],
        "ts",
    )
    body = json.loads(res["body"])
    assert body["level"] == "barangay"
    assert body["items"] == ["POBLACION", "TENEJERO"]
    assert params_of(cur) == ["REGION III", "BATAAN", "BALANGA CITY"]


def test_partial_filter_stops_at_first_gap(cur):
    # province supplied but region missing -> cannot drill past region.
    cur.queue([{"name": "REGION III"}])
    res = locations.get_locations(cur, {"province": "BATAAN"}, [], "ts")
    body = json.loads(res["body"])
    assert body["level"] == "region"
    assert params_of(cur) == []


def test_empty_result(cur):
    cur.queue([])
    res = locations.get_locations(cur, {"region": "REGION III"}, [], "ts")
    body = json.loads(res["body"])
    assert body["items"] == []


def params_of(cur):
    return cur.executed[0][1]
