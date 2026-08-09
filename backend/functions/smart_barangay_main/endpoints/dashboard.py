from helpers.auth import ok, fail
from helpers.db import serialize_row


def get_dashboard(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        return fail("Unauthorized", 401)

    cur.execute("SELECT first_name FROM app_users WHERE id=%s", (user_id,))
    user = cur.fetchone()
    if not user:
        return fail("User not found", 404)

    cur.execute(
        "SELECT id, title, image_url FROM app_updates WHERE status='ACTIVE' "
        "ORDER BY posted_at DESC LIMIT 10"
    )
    updates = [serialize_row(r) for r in (cur.fetchall() or [])]

    cur.execute(
        "SELECT doc_key, label, tint FROM app_documents_catalog WHERE enabled=1 "
        "ORDER BY sort_order ASC"
    )
    documents = [
        {"id": r["doc_key"], "label": r["label"], "tint": r["tint"]}
        for r in (cur.fetchall() or [])
    ]

    return ok({
        "status": True,
        "user_name": user["first_name"] or "",
        "updates": updates,
        "documents": documents,
    })
