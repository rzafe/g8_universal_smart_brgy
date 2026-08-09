# Uppercase User-Submitted Text on Insert Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Uppercase user-submitted text fields when inserting into `app_document_requests` (via 4 endpoints) and `app_barangay_id_applications` (via 1 endpoint), except explicitly excluded fields, via one shared helper; and add a corrective migration for a stale schema gap discovered in `app_barangay_id_applications`.

**Architecture:** A single new helper function `uppercase_except(data, fields, exclude)` in `helpers/db.py` replaces the existing `[data.get(f) or None for f in _FIELDS]` list-comprehension in each of the 5 endpoint files. Each endpoint adds a module-level `_UPPERCASE_EXCLUDE` set naming its excluded fields. A new migration file adds the missing `region`/`province`/`city` columns to `app_barangay_id_applications` idempotently, without editing the already-applied original migration.

**Tech Stack:** Python 3 (pymysql), pytest, MySQL (InnoDB, utf8mb4).

## Global Constraints

- Uppercasing applies ONLY to each endpoint's existing `_FIELDS` list (user-submitted text) — never to system columns (`id`, `application_number`, `user_id`, `document_type`, `status`, `created_at`) or, for barangay ID, the 4 `*_url` file columns.
- Exclusion sets (exact, case-sensitive field names):
  - `app_document_requests` endpoints (clearance, indigency, residency, barangay cert): `{"email", "barangay", "street_address"}`
  - `app_barangay_id_applications` endpoint: `{"email", "barangay", "street_address", "sitio_purok"}`
- `None`/falsy values must remain `None` after the helper runs — never call `.upper()` on `None`.
- The stale migration gap must be fixed via a NEW migration file (`015_barangay_id_add_region_province_city.sql`), never by editing the already-applied `004_barangay_id_applications.sql`.
- Tests run via `cd backend && python -m pytest <path> -v` (no real MySQL connection needed — uses the `FakeCursor`/`FakeConn` harness in `backend/functions/smart_barangay_main/tests/conftest.py`).

---

### Task 1: Add `uppercase_except` helper + its unit tests

**Files:**
- Modify: `backend/functions/smart_barangay_main/helpers/db.py`
- Modify: `backend/functions/smart_barangay_main/tests/test_db_helpers.py`

**Interfaces:**
- Produces: `uppercase_except(data: dict, fields: list[str], exclude: set[str]) -> list` — for each `f` in `fields`, returns `data.get(f) or None`, uppercased via `.upper()` unless `f in exclude` or the value is `None`. Order of the returned list matches the order of `fields`. Consumed by Tasks 2-6.

- [ ] **Step 1: Write the failing tests**

Add to the end of `backend/functions/smart_barangay_main/tests/test_db_helpers.py` (existing file — append after the existing `test_generate_number_id_format` test, keeping the existing `import db` style imports already in the file untouched):

```python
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
```

- [ ] **Step 2: Run tests to verify they fail**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_db_helpers.py -v
```
Expected: FAIL with `AttributeError: module 'db' has no attribute 'uppercase_except'` (or similar) on all 4 new tests; the 4 pre-existing tests in this file still pass.

- [ ] **Step 3: Implement the helper**

In `backend/functions/smart_barangay_main/helpers/db.py`, add this function after `generate_number_id` (at the end of the file):

```python
def uppercase_except(data, fields, exclude):
    """Return data[f] for each f in fields, uppercased unless f is in exclude."""
    values = []
    for f in fields:
        v = data.get(f) or None
        if v is not None and f not in exclude:
            v = v.upper()
        values.append(v)
    return values
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_db_helpers.py -v
```
Expected: PASS (all 8 tests: 4 pre-existing + 4 new).

- [ ] **Step 5: Commit**

```bash
git add backend/functions/smart_barangay_main/helpers/db.py backend/functions/smart_barangay_main/tests/test_db_helpers.py
git commit -m "feat(backend): add uppercase_except helper for insert normalization"
```

---

### Task 2: Apply uppercasing to `clearance.py`

**Files:**
- Modify: `backend/functions/smart_barangay_main/endpoints/clearance.py`
- Modify: `backend/functions/smart_barangay_main/tests/test_endpoint_clearance.py`

**Interfaces:**
- Consumes: `helpers.db.uppercase_except(data, fields, exclude)` from Task 1.
- Produces: no change to `submit_clearance`/`list_clearance_requests` signatures or response shape — only the stored casing of inserted text fields changes.

- [ ] **Step 1: Update the test to assert uppercased values are inserted**

The current test file is `backend/functions/smart_barangay_main/tests/test_endpoint_clearance.py`. Replace its `_valid_fields()` function and `test_submit_clearance_inserts_and_returns_number` test with the versions below (leave the other 3 tests in the file — `test_submit_clearance_rolls_back_when_history_insert_fails`, `test_submit_clearance_missing_field_400`, `test_list_clearance_requests_returns_rows` — completely unchanged):

```python
def _valid_fields():
    return {
        "_user_id": "42", "requester_type": "myself", "purpose": "employment",
        "years_of_residency": "5", "relationship": "self", "first_name": "henry",
        "middle_name": "", "last_name": "cruz", "sex": "male", "civil_status": "single",
        "date_of_birth": "1995-01-01", "place_of_birth": "manila",
        "email": "Henry@Example.com", "contact_number": "0917",
        "region": "iii", "province": "bataan", "district": "1", "city": "balanga",
        "barangay": "Poblacion", "street_address": "123 Rizal St",
    }


def test_submit_clearance_inserts_and_returns_number(cur):
    cur.queue(None)   # generate_number_id collision check -> none
    res = clearance.submit_clearance(cur, _valid_fields(), [], "2026-06-04 10:00:00")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["application_number"].startswith("BC")
    assert body["document_type"] == "Barangay Clearance"
    insert_calls = [
        (sql, params) for sql, params in cur.executed
        if "INSERT INTO app_document_requests" in sql
    ]
    assert len(insert_calls) == 1
    sql, params = insert_calls[0]
    assert "document_type" in sql
    assert "CLEARANCE" in params
    # Included fields are uppercased on insert.
    assert "MYSELF" in params
    assert "EMPLOYMENT" in params
    assert "HENRY" in params
    assert "CRUZ" in params
    assert "MANILA" in params
    assert "BALANGA" in params
    # Excluded fields (email, barangay, street_address) keep their original casing.
    assert "Henry@Example.com" in params
    assert "Poblacion" in params
    assert "123 Rizal St" in params
    assert "HENRY@EXAMPLE.COM" not in params
    # A successful submission is mirrored into the cross-service history table
    # with service_type 'BARANGAY CLEARANCE'.
    history = [
        params for sql, params in cur.executed
        if "INSERT INTO app_transaction_history" in sql
    ]
    assert len(history) == 1
    assert "BARANGAY CLEARANCE" in history[0]
    assert body["application_number"] in history[0]
    # Both inserts committed as one transaction.
    assert cur.connection.committed is True
    assert cur.connection.rolled_back is False
```

- [ ] **Step 2: Run tests to verify the new assertions fail**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_clearance.py -v
```
Expected: FAIL on `test_submit_clearance_inserts_and_returns_number` — `"MYSELF" in params` (and similar) fail because the endpoint still inserts the original mixed-case values.

- [ ] **Step 3: Update the endpoint implementation**

In `backend/functions/smart_barangay_main/endpoints/clearance.py`:

Change the import line (line 4) from:
```python
from helpers.db import generate_number_id, serialize_row, transaction
```
to:
```python
from helpers.db import generate_number_id, serialize_row, transaction, uppercase_except
```

Add this constant after `_REQUIRED` (after line 15):
```python
_UPPERCASE_EXCLUDE = {"email", "barangay", "street_address"}
```

Change the `values` construction (lines 33-37) from:
```python
        values = (
            [application_number, user_id, _DOCUMENT_TYPE]
            + [data.get(f) or None for f in _FIELDS]
            + ["PENDING", ts]
        )
```
to:
```python
        values = (
            [application_number, user_id, _DOCUMENT_TYPE]
            + uppercase_except(data, _FIELDS, _UPPERCASE_EXCLUDE)
            + ["PENDING", ts]
        )
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_clearance.py -v
```
Expected: PASS (all 4 tests).

- [ ] **Step 5: Commit**

```bash
git add backend/functions/smart_barangay_main/endpoints/clearance.py backend/functions/smart_barangay_main/tests/test_endpoint_clearance.py
git commit -m "feat(backend): uppercase user-submitted fields on clearance insert"
```

---

### Task 3: Apply uppercasing to `certificate_indigency.py`

**Files:**
- Modify: `backend/functions/smart_barangay_main/endpoints/certificate_indigency.py`
- Modify: `backend/functions/smart_barangay_main/tests/test_endpoint_certificate_indigency.py`

**Interfaces:**
- Consumes: `helpers.db.uppercase_except(data, fields, exclude)` from Task 1.
- Produces: no change to `submit_certificate_indigency`/`list_certificate_indigency_requests` signatures or response shape.

- [ ] **Step 1: Update the test to assert uppercased values are inserted**

Replace `_valid_fields()` and `test_submit_inserts_and_returns_number` in `backend/functions/smart_barangay_main/tests/test_endpoint_certificate_indigency.py` (leave `test_submit_rolls_back_when_history_insert_fails`, `test_submit_missing_field_400`, `test_list_returns_rows` unchanged):

```python
def _valid_fields():
    return {
        "_user_id": "42", "requester_type": "myself", "purpose": "financial assistance",
        "years_of_residency": "5", "relationship": "self", "first_name": "henry",
        "middle_name": "", "last_name": "cruz", "sex": "male", "civil_status": "single",
        "date_of_birth": "1995-01-01", "place_of_birth": "manila",
        "email": "Henry@Example.com", "contact_number": "0917",
        "region": "iii", "province": "bataan", "district": "1", "city": "balanga",
        "barangay": "Poblacion", "street_address": "123 Rizal St",
    }


def test_submit_inserts_and_returns_number(cur):
    cur.queue(None)   # generate_number_id collision check -> none
    res = certificate_indigency.submit_certificate_indigency(
        cur, _valid_fields(), [], "2026-06-04 10:00:00")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["application_number"].startswith("CI")
    assert body["document_type"] == "Certificate of Indigency"
    insert_calls = [
        (sql, params) for sql, params in cur.executed
        if "INSERT INTO app_document_requests" in sql
    ]
    assert len(insert_calls) == 1
    sql, params = insert_calls[0]
    assert "document_type" in sql
    assert "INDIGENCY" in params
    assert "MYSELF" in params
    assert "FINANCIAL ASSISTANCE" in params
    assert "HENRY" in params
    assert "CRUZ" in params
    assert "Henry@Example.com" in params
    assert "Poblacion" in params
    assert "123 Rizal St" in params
    assert "HENRY@EXAMPLE.COM" not in params
    history = [
        params for sql, params in cur.executed
        if "INSERT INTO app_transaction_history" in sql
    ]
    assert len(history) == 1
    assert "CERTIFICATE OF INDIGENCY" in history[0]
    assert body["application_number"] in history[0]
    assert cur.connection.committed is True
    assert cur.connection.rolled_back is False
```

- [ ] **Step 2: Run tests to verify the new assertions fail**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_certificate_indigency.py -v
```
Expected: FAIL on `test_submit_inserts_and_returns_number` — uppercased-value assertions fail against the unmodified endpoint.

- [ ] **Step 3: Update the endpoint implementation**

In `backend/functions/smart_barangay_main/endpoints/certificate_indigency.py`, apply the same 3 edits as Task 2:

Import line (line 4) becomes:
```python
from helpers.db import generate_number_id, serialize_row, transaction, uppercase_except
```

Add after `_REQUIRED` (after line 15):
```python
_UPPERCASE_EXCLUDE = {"email", "barangay", "street_address"}
```

`values` construction (lines 33-37) becomes:
```python
        values = (
            [application_number, user_id, _DOCUMENT_TYPE]
            + uppercase_except(data, _FIELDS, _UPPERCASE_EXCLUDE)
            + ["PENDING", ts]
        )
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_certificate_indigency.py -v
```
Expected: PASS (all 4 tests).

- [ ] **Step 5: Commit**

```bash
git add backend/functions/smart_barangay_main/endpoints/certificate_indigency.py backend/functions/smart_barangay_main/tests/test_endpoint_certificate_indigency.py
git commit -m "feat(backend): uppercase user-submitted fields on indigency insert"
```

---

### Task 4: Apply uppercasing to `certificate_residency.py`

**Files:**
- Modify: `backend/functions/smart_barangay_main/endpoints/certificate_residency.py`
- Modify: `backend/functions/smart_barangay_main/tests/test_endpoint_certificate_residency.py`

**Interfaces:**
- Consumes: `helpers.db.uppercase_except(data, fields, exclude)` from Task 1.
- Produces: no change to `submit_certificate_residency`/`list_certificate_residency_requests` signatures or response shape.

- [ ] **Step 1: Update the test to assert uppercased values are inserted**

Replace `_valid_fields()` and `test_submit_inserts_and_returns_number` in `backend/functions/smart_barangay_main/tests/test_endpoint_certificate_residency.py` (leave `test_submit_rolls_back_when_history_insert_fails`, `test_submit_missing_field_400`, `test_list_returns_rows` unchanged):

```python
def _valid_fields():
    return {
        "_user_id": "42", "requester_type": "myself", "purpose": "residency",
        "years_of_residency": "5", "relationship": "self", "first_name": "henry",
        "middle_name": "", "last_name": "cruz", "sex": "male", "civil_status": "single",
        "date_of_birth": "1995-01-01", "place_of_birth": "manila",
        "email": "Henry@Example.com", "contact_number": "0917",
        "region": "iii", "province": "bataan", "district": "1", "city": "balanga",
        "barangay": "Poblacion", "street_address": "123 Rizal St",
    }


def test_submit_inserts_and_returns_number(cur):
    cur.queue(None)   # generate_number_id collision check -> none
    res = certificate_residency.submit_certificate_residency(
        cur, _valid_fields(), [], "2026-06-04 10:00:00")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["application_number"].startswith("CR")
    assert body["document_type"] == "Certificate of Residency"
    insert_calls = [
        (sql, params) for sql, params in cur.executed
        if "INSERT INTO app_document_requests" in sql
    ]
    assert len(insert_calls) == 1
    sql, params = insert_calls[0]
    assert "document_type" in sql
    assert "RESIDENCY" in params
    assert "MYSELF" in params
    assert "HENRY" in params
    assert "CRUZ" in params
    assert "Henry@Example.com" in params
    assert "Poblacion" in params
    assert "123 Rizal St" in params
    assert "HENRY@EXAMPLE.COM" not in params
    # A successful submission is mirrored into the cross-service history table.
    history = [
        params for sql, params in cur.executed
        if "INSERT INTO app_transaction_history" in sql
    ]
    assert len(history) == 1
    assert "CERTIFICATE OF RESIDENCY" in history[0]
    assert body["application_number"] in history[0]
    # Both inserts committed as one transaction.
    assert cur.connection.committed is True
    assert cur.connection.rolled_back is False
```

- [ ] **Step 2: Run tests to verify the new assertions fail**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_certificate_residency.py -v
```
Expected: FAIL on `test_submit_inserts_and_returns_number` — uppercased-value assertions fail against the unmodified endpoint.

- [ ] **Step 3: Update the endpoint implementation**

In `backend/functions/smart_barangay_main/endpoints/certificate_residency.py`, apply the same 3 edits:

Import line (line 4) becomes:
```python
from helpers.db import generate_number_id, serialize_row, transaction, uppercase_except
```

Add after `_REQUIRED` (after line 15):
```python
_UPPERCASE_EXCLUDE = {"email", "barangay", "street_address"}
```

`values` construction (lines 33-37) becomes:
```python
        values = (
            [application_number, user_id, _DOCUMENT_TYPE]
            + uppercase_except(data, _FIELDS, _UPPERCASE_EXCLUDE)
            + ["PENDING", ts]
        )
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_certificate_residency.py -v
```
Expected: PASS (all 4 tests).

- [ ] **Step 5: Commit**

```bash
git add backend/functions/smart_barangay_main/endpoints/certificate_residency.py backend/functions/smart_barangay_main/tests/test_endpoint_certificate_residency.py
git commit -m "feat(backend): uppercase user-submitted fields on residency insert"
```

---

### Task 5: Apply uppercasing to `certificate_barangay.py`

**Files:**
- Modify: `backend/functions/smart_barangay_main/endpoints/certificate_barangay.py`
- Modify: `backend/functions/smart_barangay_main/tests/test_endpoint_certificate_barangay.py`

**Interfaces:**
- Consumes: `helpers.db.uppercase_except(data, fields, exclude)` from Task 1.
- Produces: no change to `submit_certificate_barangay`/`list_certificate_barangay_requests` signatures or response shape.

- [ ] **Step 1: Update the test to assert uppercased values are inserted**

Replace `_valid_fields()` and `test_submit_inserts_and_returns_number` in `backend/functions/smart_barangay_main/tests/test_endpoint_certificate_barangay.py` (leave `test_submit_rolls_back_when_history_insert_fails`, `test_submit_missing_field_400`, `test_list_returns_rows` unchanged):

```python
def _valid_fields():
    return {
        "_user_id": "42", "requester_type": "myself", "purpose": "local employment",
        "years_of_residency": "5", "relationship": "self", "first_name": "henry",
        "middle_name": "", "last_name": "cruz", "sex": "male", "civil_status": "single",
        "date_of_birth": "1995-01-01", "place_of_birth": "manila",
        "email": "Henry@Example.com", "contact_number": "0917",
        "region": "iii", "province": "bataan", "district": "1", "city": "balanga",
        "barangay": "Poblacion", "street_address": "123 Rizal St",
    }


def test_submit_inserts_and_returns_number(cur):
    cur.queue(None)   # generate_number_id collision check -> none
    res = certificate_barangay.submit_certificate_barangay(
        cur, _valid_fields(), [], "2026-06-04 10:00:00")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["application_number"].startswith("BCT")
    assert body["document_type"] == "Barangay Certification"
    insert_calls = [
        (sql, params) for sql, params in cur.executed
        if "INSERT INTO app_document_requests" in sql
    ]
    assert len(insert_calls) == 1
    sql, params = insert_calls[0]
    assert "document_type" in sql
    assert "BARANGAY_CERT" in params
    assert "MYSELF" in params
    assert "LOCAL EMPLOYMENT" in params
    assert "HENRY" in params
    assert "CRUZ" in params
    assert "Henry@Example.com" in params
    assert "Poblacion" in params
    assert "123 Rizal St" in params
    assert "HENRY@EXAMPLE.COM" not in params
    history = [
        params for sql, params in cur.executed
        if "INSERT INTO app_transaction_history" in sql
    ]
    assert len(history) == 1
    assert "BARANGAY CERTIFICATION" in history[0]
    assert body["application_number"] in history[0]
    assert cur.connection.committed is True
    assert cur.connection.rolled_back is False
```

- [ ] **Step 2: Run tests to verify the new assertions fail**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_certificate_barangay.py -v
```
Expected: FAIL on `test_submit_inserts_and_returns_number` — uppercased-value assertions fail against the unmodified endpoint.

- [ ] **Step 3: Update the endpoint implementation**

In `backend/functions/smart_barangay_main/endpoints/certificate_barangay.py`, apply the same 3 edits:

Import line (line 4) becomes:
```python
from helpers.db import generate_number_id, serialize_row, transaction, uppercase_except
```

Add after `_REQUIRED` (after line 15):
```python
_UPPERCASE_EXCLUDE = {"email", "barangay", "street_address"}
```

`values` construction (lines 33-37) becomes:
```python
        values = (
            [application_number, user_id, _DOCUMENT_TYPE]
            + uppercase_except(data, _FIELDS, _UPPERCASE_EXCLUDE)
            + ["PENDING", ts]
        )
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_certificate_barangay.py -v
```
Expected: PASS (all 4 tests).

- [ ] **Step 5: Commit**

```bash
git add backend/functions/smart_barangay_main/endpoints/certificate_barangay.py backend/functions/smart_barangay_main/tests/test_endpoint_certificate_barangay.py
git commit -m "feat(backend): uppercase user-submitted fields on barangay cert insert"
```

---

### Task 6: Apply uppercasing to `barangay_id.py`

**Files:**
- Modify: `backend/functions/smart_barangay_main/endpoints/barangay_id.py`
- Modify: `backend/functions/smart_barangay_main/tests/test_endpoint_barangay_id.py`

**Interfaces:**
- Consumes: `helpers.db.uppercase_except(data, fields, exclude)` from Task 1.
- Produces: no change to `submit_barangay_id`/`list_barangay_id_applications` signatures or response shape. The 4 `*_url` columns (built from `_FILE_COLUMNS`, not `_FIELDS`) remain untouched by construction.

- [ ] **Step 1: Update the test to assert uppercased values are inserted**

The current file is `backend/functions/smart_barangay_main/tests/test_endpoint_barangay_id.py`. Replace its `_valid_fields()` function and `test_submit_barangay_id_uploads_and_inserts` test with the versions below (leave `test_submit_barangay_id_rolls_back_when_history_insert_fails`, `test_submit_barangay_id_requires_two_docs`, `test_list_barangay_id_applications_returns_rows`, and `_files()` unchanged):

```python
def _valid_fields():
    return {
        "_user_id": "42", "first_name": "henry", "middle_name": "", "last_name": "cruz",
        "sex": "male", "civil_status": "single", "date_of_birth": "1995-01-01",
        "place_of_birth": "manila", "nationality": "filipino", "email": "Henry@Example.com",
        "contact_number": "0917", "region": "ncr", "province": "metro manila",
        "city": "manila", "street_address": "123 Rizal St", "sitio_purok": "Purok 1",
        "barangay": "Poblacion", "years_of_residency": "5", "occupation": "teacher",
        "blood_type": "o+", "emergency_contact_name": "ana", "emergency_contact_number": "0918",
        "emergency_relationship": "sister",
    }


def test_submit_barangay_id_uploads_and_inserts(cur, tmp_path, monkeypatch):
    monkeypatch.setenv("LOCAL_UPLOADS_DIR", str(tmp_path))
    monkeypatch.delenv("S3_BUCKET_NAME", raising=False)
    cur.queue(None)  # number-id collision check
    res = barangay_id.submit_barangay_id(cur, _valid_fields(), _files(), "2026-06-04 10:00:00")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["application_number"].startswith("BID")
    assert body["document_type"] == "Barangay ID"
    insert_calls = [
        (sql, params) for sql, params in cur.executed
        if "INSERT INTO app_barangay_id_applications" in sql
    ]
    assert len(insert_calls) == 1
    sql, params = insert_calls[0]
    # Included fields are uppercased on insert.
    assert "HENRY" in params
    assert "CRUZ" in params
    assert "MALE" in params
    assert "FILIPINO" in params
    assert "NCR" in params
    assert "METRO MANILA" in params
    assert "MANILA" in params
    assert "TEACHER" in params
    assert "O+" in params
    assert "ANA" in params
    assert "SISTER" in params
    # Excluded fields (email, barangay, street_address, sitio_purok) keep original casing.
    assert "Henry@Example.com" in params
    assert "Poblacion" in params
    assert "123 Rizal St" in params
    assert "Purok 1" in params
    assert "HENRY@EXAMPLE.COM" not in params
    # Mirrored into history with service_type 'BARANGAY ID', committed atomically.
    history = [
        params for sql, params in cur.executed
        if "INSERT INTO app_transaction_history" in sql
    ]
    assert len(history) == 1
    assert "BARANGAY ID" in history[0]
    assert body["application_number"] in history[0]
    assert cur.connection.committed is True
```

- [ ] **Step 2: Run tests to verify the new assertions fail**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_barangay_id.py -v
```
Expected: FAIL on `test_submit_barangay_id_uploads_and_inserts` — uppercased-value assertions fail against the unmodified endpoint.

- [ ] **Step 3: Update the endpoint implementation**

In `backend/functions/smart_barangay_main/endpoints/barangay_id.py`:

Change the import line (line 4) from:
```python
from helpers.db import generate_number_id, serialize_row, transaction
```
to:
```python
from helpers.db import generate_number_id, serialize_row, transaction, uppercase_except
```

Add this constant after `_REQUIRED` (the line `_REQUIRED = ["first_name", "last_name", "barangay"]`):
```python
_UPPERCASE_EXCLUDE = {"email", "barangay", "street_address", "sitio_purok"}
```

Change the `values` construction from:
```python
        values = (
            [application_number, user_id]
            + [data.get(f) or None for f in _FIELDS]
            + [urls.get(field) for field in _FILE_COLUMNS.keys()]
            + ["PENDING", ts]
        )
```
to:
```python
        values = (
            [application_number, user_id]
            + uppercase_except(data, _FIELDS, _UPPERCASE_EXCLUDE)
            + [urls.get(field) for field in _FILE_COLUMNS.keys()]
            + ["PENDING", ts]
        )
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd backend
python -m pytest functions/smart_barangay_main/tests/test_endpoint_barangay_id.py -v
```
Expected: PASS (all 4 tests).

- [ ] **Step 5: Commit**

```bash
git add backend/functions/smart_barangay_main/endpoints/barangay_id.py backend/functions/smart_barangay_main/tests/test_endpoint_barangay_id.py
git commit -m "feat(backend): uppercase user-submitted fields on barangay ID insert"
```

---

### Task 7: Add corrective migration for missing region/province/city columns

**Files:**
- Create: `backend/database/migrations/015_barangay_id_add_region_province_city.sql`

**Interfaces:**
- Produces: `app_barangay_id_applications.region`, `.province`, `.city` columns (VARCHAR(120), nullable), matching the columns already present in `backend/database/smart_barangay_360_db.sql` and already read/written by `barangay_id.py`'s `_FIELDS` list. No interface consumed by other tasks — this is a standalone schema fix.

This task has no automated test (it's a SQL migration, not exercised by the Python test suite, same as Task 1 of the prior `unified-document-requests` plan). Verification is running it against a local MySQL instance if available, or a manual self-check otherwise.

- [ ] **Step 1: Write the migration file**

```sql
-- 015: add region/province/city to app_barangay_id_applications (idempotent + re-runnable).
-- These columns already exist in the live schema (added out-of-band, undocumented)
-- but migration 004 never captured them.
--
-- Confirmed production target is Oracle MySQL 8.4 (see smart_barangay_360_db.sql
-- line 7: "-- Server version: 8.4.7"), which has never supported
-- `ADD COLUMN IF NOT EXISTS`. Build a single ALTER containing only the columns
-- that are still missing (or a no-op when all already exist), same pattern as
-- migration 006_app_users_profile_columns.sql.
--
-- Unlike 006, these columns reference each other via AFTER (region -> province
-- -> city), so if more than one is missing in the same run, the generated
-- ALTER TABLE must list them in that exact order or the AFTER target won't
-- exist yet when MySQL processes the clause. GROUP_CONCAT does not guarantee
-- ordering unless told to, so an explicit ORDER BY on a sequence column is
-- used when building the clause list.
SET @sql := (
  SELECT IF(GROUP_CONCAT(clause ORDER BY seq SEPARATOR ', ') IS NULL,
            'DO 0',
            CONCAT('ALTER TABLE app_barangay_id_applications ', GROUP_CONCAT(clause ORDER BY seq SEPARATOR ', ')))
  FROM (
    SELECT 1 AS seq, 'ADD COLUMN `region` VARCHAR(120) DEFAULT NULL AFTER `sitio_purok`'   AS clause, 'region'   AS col
    UNION ALL SELECT 2, 'ADD COLUMN `province` VARCHAR(120) DEFAULT NULL AFTER `region`',              'province'
    UNION ALL SELECT 3, 'ADD COLUMN `city` VARCHAR(120) DEFAULT NULL AFTER `province`',                 'city'
  ) wanted
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.COLUMNS c
    WHERE c.TABLE_SCHEMA = DATABASE()
      AND c.TABLE_NAME = 'app_barangay_id_applications'
      AND c.COLUMN_NAME = wanted.col
  )
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
```

- [ ] **Step 2: Verify against a local MySQL instance if one is available**

```bash
mysql -h 127.0.0.1 -u root smart_barangay_360_db < backend/database/migrations/015_barangay_id_add_region_province_city.sql
mysql -h 127.0.0.1 -u root -e "DESCRIBE app_barangay_id_applications;" smart_barangay_360_db
```
Expected: no errors; the `DESCRIBE` output shows `region`, `province`, `city` columns present (whether they were already there or just added), positioned after `sitio_purok` and before `barangay`.

If no local MySQL instance is available, skip execution but re-read the SQL once to confirm column names/types/positions exactly match `backend/database/smart_barangay_360_db.sql`'s existing `region VARCHAR(120)`, `province VARCHAR(120)`, `city VARCHAR(120)` definitions (they should — no new column shape is being introduced, only backfilling the migration history).

- [ ] **Step 3: Commit**

```bash
git add backend/database/migrations/015_barangay_id_add_region_province_city.sql
git commit -m "fix(db): add missing region/province/city migration for app_barangay_id_applications"
```

---

### Task 8: Full test suite sanity run

**Files:** none (verification only)

**Interfaces:** none

- [ ] **Step 1: Run the entire backend test suite**

```bash
cd backend
python -m pytest --ignore=functions/smart_barangay_main/tests/test_e2e_local.py --ignore=functions/smart_barangay_main/tests/test_router.py -v
```
Expected: PASS on all tests except the 3 pre-existing, unrelated failures in `test_endpoint_auth.py` (confirmed pre-existing/out of scope in the prior `unified-document-requests` plan's Task 7 — not caused by this change). `test_e2e_local.py` and `test_router.py` are excluded here because they fail to collect in this environment due to a missing `boto3` module — a pre-existing environment gap unrelated to this change.

- [ ] **Step 2: Grep for any remaining raw (non-uppercased) insert pattern across the 5 touched endpoints**

```bash
grep -n "data.get(f) or None for f in _FIELDS" functions/smart_barangay_main/endpoints/clearance.py functions/smart_barangay_main/endpoints/certificate_indigency.py functions/smart_barangay_main/endpoints/certificate_residency.py functions/smart_barangay_main/endpoints/certificate_barangay.py functions/smart_barangay_main/endpoints/barangay_id.py
```
Expected: no output (zero matches) — confirms every one of the 5 endpoints was converted to use `uppercase_except` and none was missed.
