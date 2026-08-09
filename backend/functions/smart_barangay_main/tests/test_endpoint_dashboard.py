import json
from endpoints import dashboard


def test_get_dashboard_shapes_response(cur):
    # 1) SELECT user
    cur.queue({"first_name": "Henry"})
    # 2) SELECT updates
    cur.queue([{"id": "u1", "title": "Clean-up drive", "image_url": None}])
    # 3) SELECT documents
    cur.queue([
        {"doc_key": "barangay_clearance", "label": "Barangay Clearance", "tint": "peach"},
        {"doc_key": "certificate_of_residency", "label": "Certificate of Residency", "tint": "blue"},
    ])
    res = dashboard.get_dashboard(cur, {"_user_id": "42"}, [], "ts")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["user_name"] == "Henry"
    assert body["updates"][0]["id"] == "u1"
    assert body["documents"][0]["id"] == "barangay_clearance"
    assert body["documents"][0]["tint"] == "peach"
