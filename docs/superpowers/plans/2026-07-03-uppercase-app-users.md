# Uppercase app_users on Register/KYC Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Uppercase user-submitted profile text on both `app_users` write paths — `register.py`'s INSERT and `kyc.py`'s UPDATE — except `username`, `email`, `barangay`, `sitio_purok`, `street_address`, reusing the existing shared `uppercase_except` helper.

**Architecture:** `register.py` gets a `_FIELDS`/`_UPPERCASE_EXCLUDE` pair and a single `uppercase_except` call applied to its already-resolved local variables (via a small dict, then tuple-unpacked back), since it doesn't use the `_FIELDS`-over-`data` pattern the other endpoints use. `kyc.py` already has a `_USER_FIELDS` list for its `UPDATE`, so it's a one-line swap to `uppercase_except`.

**Tech Stack:** Python 3 (pymysql), pytest, MySQL (InnoDB, utf8mb4).

## Global Constraints

- Exclusion set for BOTH endpoints (exact): `{"username", "email", "barangay", "sitio_purok", "street_address"}`.
- `agree_terms` (register.py) is NOT uppercased — it's an internal yes/no flag, not user-submitted text.
- `None`/falsy values must remain `None` (delegated to the already-implemented `uppercase_except` in `helpers/db.py` — not re-verified here, already covered by its own unit tests).
- No change to either endpoint's function signature or JSON response shape.
- No change to any other `app_users` writer (`otp.py`'s `reset_mpin`/`change_mpin` only touch `mpin_hash`/`mpin_salt`/`updated_at` — out of scope).
- Tests run via `cd backend && python -m pytest <path> -v` (no real MySQL connection needed — uses the `FakeCursor`/`FakeConn` harness in `backend/functions/smart_barangay_main/tests/conftest.py`).

---

### Task 1: Uppercase `register.py`'s INSERT into `app_users`

**Files:**
- Modify: `backend/functions/smart_barangay_main/endpoints/register.py`
- Modify: `backend/functions/smart_barangay_main/tests/test_endpoint_register.py`

**Interfaces:**
- Consumes: `helpers.db.uppercase_except(data, fields, exclude)` (already implemented, unchanged).
- Produces: no change to `register(cur, data, files, ts)`'s signature or response shape — only the stored casing of inserted text fields changes.

- [ ] **Step 1: Update the test to assert uppercased values are inserted**

Replace the full content of `backend/functions/smart_barangay_main/tests/test_endpoint_register.py` with:

```python
import json

from endpoints import register as register_ep
from conftest import FakeCursor, FakeConn

TS = "2026-06-04 10:00:00"


def _payload(**over):
    data = {
        "username": "henry", "mpin": "1234",
        "first_name": "henry", "last_name": "cruz", "middle_name": "reyes",
        "suffix_name": "jr", "sex": "male",
        "mobile_number": "09171234567", "email": "Henry@Example.com",
        "region": "iii", "province": "bataan", "municipality": "balanga",
        "barangay": "Poblacion", "street_address": "123 Rizal St",
    }
    data.update(over)
    return data


def _fresh():
    """A cursor wired to a connection, with the duplicate-check SELECT empty."""
    cur = FakeCursor()
    FakeConn(cur)              # sets cur.connection
    cur.lastrowid = 42
    cur.queue(None)            # SELECT id FROM app_users WHERE username -> none
    return cur


def test_register_success_creates_user_and_autologs_in():
    cur = _fresh()
    res = register_ep.register(cur, _payload(), [], TS)
    body = json.loads(res["body"])
    assert res["statusCode"] == 201
    assert body["status"] is True
    assert body["jwt"] and body["refresh_token"]
    assert body["user_profile_id"] == "42"
    assert body["data"]["username"] == "henry"
    assert body["data"]["is_verified"] is False
    # Writes to app_users only (the auth table login/dashboard read).
    tables = " ".join(sql for sql, _ in cur.executed)
    assert "INSERT INTO app_users" in tables
    assert "app_user_profile" not in tables
    insert_calls = [
        (sql, params) for sql, params in cur.executed
        if "INSERT INTO app_users" in sql
    ]
    assert len(insert_calls) == 1
    sql, params = insert_calls[0]
    # Included fields are uppercased on insert.
    assert "HENRY" in params
    assert "CRUZ" in params
    assert "REYES" in params
    assert "JR" in params
    assert "MALE" in params
    assert "III" in params
    assert "BATAAN" in params
    assert "BALANGA" in params
    # Excluded fields (username, email, barangay, street_address) keep original casing.
    assert "henry" in params
    assert "Henry@Example.com" in params
    assert "Poblacion" in params
    assert "123 Rizal St" in params
    assert "HENRY@EXAMPLE.COM" not in params


def test_register_duplicate_username_returns_409():
    cur = FakeCursor()
    FakeConn(cur)
    cur.queue({"id": 7})       # username already exists
    res = register_ep.register(cur, _payload(), [], TS)
    assert res["statusCode"] == 409
    assert json.loads(res["body"])["status"] is False


def test_register_bad_mpin_returns_400():
    cur = _fresh()
    res = register_ep.register(cur, _payload(mpin="12"), [], TS)
    assert res["statusCode"] == 400


def test_register_missing_fields_returns_400():
    cur = _fresh()
    res = register_ep.register(cur, {"username": "henry", "mpin": "1234"}, [], TS)
    assert res["statusCode"] == 400
```

- [ ] **Step 2: Run tests to verify the new assertions fail**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_register.py -v
```
Expected: FAIL on `test_register_success_creates_user_and_autologs_in` — e.g. `assert "HENRY" in params` fails because the endpoint still inserts `"henry"` (lowercase, as given in the fixture) unmodified. The other 3 tests still pass (they don't inspect casing).

- [ ] **Step 3: Update the endpoint implementation**

In `backend/functions/smart_barangay_main/endpoints/register.py`:

Change the import line (line 8) from:
```python
from helpers.db import serialize_row
```
to:
```python
from helpers.db import serialize_row, uppercase_except
```

Add these two module-level constants after `logger = logging.getLogger(__name__)` (before the `_digits` helper function):
```python
_FIELDS = ["first_name", "middle_name", "last_name", "suffix_name", "sex", "email",
           "contact_number", "region", "province", "municipality", "barangay", "street_address"]
_UPPERCASE_EXCLUDE = {"username", "email", "barangay", "sitio_purok", "street_address"}
```

Insert this block immediately after the line `agree_terms = str(data.get("agree_terms") or "yes").strip() or "yes"` and immediately before the line `# Duplicate pre-check; the UNIQUE index on app_users.username is the backstop.`:
```python
    resolved = {
        "first_name": first_name, "middle_name": middle_name, "last_name": last_name,
        "suffix_name": suffix_name, "sex": sex, "email": email, "contact_number": mobile,
        "region": region, "province": province, "municipality": municipality,
        "barangay": barangay, "street_address": street_address,
    }
    (first_name, middle_name, last_name, suffix_name, sex, email, mobile,
     region, province, municipality, barangay, street_address) = uppercase_except(
        resolved, _FIELDS, _UPPERCASE_EXCLUDE)
```

The rest of the file (duplicate-check `SELECT`, the `INSERT`, JWT issuance, and the `ok({...})` response) is unchanged — it already reads from these same local variables (`first_name`, `middle_name`, `last_name`, `suffix_name`, `sex`, `email`, `mobile`, `region`, `province`, `municipality`, `barangay`, `street_address`), which now hold uppercased (or excluded-and-unchanged) values.

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_register.py -v
```
Expected: PASS (all 4 tests).

- [ ] **Step 5: Commit**

```bash
git add backend/functions/smart_barangay_main/endpoints/register.py backend/functions/smart_barangay_main/tests/test_endpoint_register.py
git commit -m "feat(backend): uppercase user-submitted fields on app_users register insert"
```

---

### Task 2: Uppercase `kyc.py`'s UPDATE of `app_users`

**Files:**
- Modify: `backend/functions/smart_barangay_main/endpoints/kyc.py`
- Create: `backend/functions/smart_barangay_main/tests/test_endpoint_kyc.py`

**Interfaces:**
- Consumes: `helpers.db.uppercase_except(data, fields, exclude)` (already implemented, unchanged).
- Produces: no change to `submit_kyc(cur, data, files, ts)`/`get_kyc(cur, data, files, ts)` signatures or response shape.

- [ ] **Step 1: Write the failing test**

Create `backend/functions/smart_barangay_main/tests/test_endpoint_kyc.py`:

```python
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
```

- [ ] **Step 2: Run tests to verify the new test fails**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_kyc.py -v
```
Expected: `test_submit_kyc_uppercases_profile_update` FAILs — e.g. `assert "HENRY" in params` fails because `kyc.py`'s `UPDATE` still writes `"henry"` (lowercase, as given) unmodified. `test_submit_kyc_missing_required_field_400` and `test_submit_kyc_missing_files_400` already PASS (they don't depend on casing).

- [ ] **Step 3: Update the endpoint implementation**

In `backend/functions/smart_barangay_main/endpoints/kyc.py`:

Change the import line (line 3) from:
```python
from helpers.db import serialize_row, transaction
```
to:
```python
from helpers.db import serialize_row, transaction, uppercase_except
```

Add this constant immediately after the `_USER_FIELDS = [...]` list definition (before the `_FILE_COLUMNS` dict):
```python
_UPPERCASE_EXCLUDE = {"username", "email", "barangay", "sitio_purok", "street_address"}
```

Change the line:
```python
            user_values = [data.get(c) or None for c in _USER_FIELDS]
```
to:
```python
            user_values = uppercase_except(data, _USER_FIELDS, _UPPERCASE_EXCLUDE)
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_kyc.py -v
```
Expected: PASS (all 3 tests).

- [ ] **Step 5: Commit**

```bash
git add backend/functions/smart_barangay_main/endpoints/kyc.py backend/functions/smart_barangay_main/tests/test_endpoint_kyc.py
git commit -m "feat(backend): uppercase user-submitted fields on app_users KYC update"
```

---

### Task 3: Full test suite sanity run

**Files:** none (verification only)

**Interfaces:** none

- [ ] **Step 1: Run the entire backend test suite**

```bash
cd backend
python -m pytest --ignore=functions/smart_barangay_main/tests/test_e2e_local.py --ignore=functions/smart_barangay_main/tests/test_router.py -v
```
Expected: PASS on all tests except the 3 pre-existing, unrelated failures in `test_endpoint_auth.py` (confirmed pre-existing/out of scope in prior sessions — not caused by this change, and `auth.py`/`test_endpoint_auth.py` are untouched by this plan). `test_e2e_local.py`/`test_router.py` are excluded because they fail to collect in this environment due to a missing `boto3` module — a pre-existing environment gap, unrelated to this change.

- [ ] **Step 2: Grep for any remaining raw (non-uppercased) update pattern in kyc.py**

```bash
grep -n "data.get(c) or None for c in _USER_FIELDS" functions/smart_barangay_main/endpoints/kyc.py
```
Expected: no output (zero matches) — confirms `kyc.py`'s `UPDATE` was converted to use `uppercase_except`.
