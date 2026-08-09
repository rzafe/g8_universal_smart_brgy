# Unified Document Requests Table Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Merge `app_certificate_barangay`, `app_certificate_indigency`, `app_certificate_residency`, `app_clearance_requests` into a single `app_document_requests` table with a `document_type` discriminator column, and update the backend to match, with zero Flutter-side changes.

**Architecture:** One new migration creates `app_document_requests`, backfills it from the 4 old tables, and drops them. The full-dump schema file is updated to match for fresh installs. Each of the 4 Python endpoint files (`submit_*`/`list_*` pairs) is updated to target the new table, tag inserted rows with the correct `document_type`, and filter list queries by `document_type` so the 4 request "views" stay isolated from each other even though they share a table. Tests (using the existing `FakeCursor`/`FakeConn` harness in `conftest.py` — no real DB) are updated in lockstep.

**Tech Stack:** MySQL (InnoDB, utf8mb4), Python 3 (pymysql), pytest.

## Global Constraints

- New table name: `app_document_requests` (spec: `docs/superpowers/specs/2026-07-03-unified-document-requests-design.md`).
- `document_type` values: `'CLEARANCE'`, `'INDIGENCY'`, `'RESIDENCY'`, `'BARANGAY_CERT'` — exact strings, no others.
- `application_number` prefixes stay as-is: `BC` (clearance), `CI` (indigency), `CR` (residency), `BCT` (barangay cert).
- No changes to Flutter code, `lambda_function.py` routing, or `app_transaction_history` mirroring.
- Existing data must be preserved via `INSERT ... SELECT` backfill before the old tables are dropped, in the same migration.
- Tests run via `cd backend && pytest` (from repo root: `cd backend; pytest` in PowerShell, or `(cd backend && pytest)` in bash) — no real MySQL connection is used or required for these tests.

---

### Task 1: Migration — create `app_document_requests`, backfill, drop old tables

**Files:**
- Create: `backend/database/migrations/014_app_document_requests.sql`

**Interfaces:**
- Produces: table `app_document_requests` with columns `(id, application_number, user_id, document_type, requester_type, purpose, years_of_residency, relationship, first_name, middle_name, last_name, sex, civil_status, date_of_birth, place_of_birth, email, contact_number, region, province, district, city, barangay, street_address, status, created_at)`, `KEY idx_user_status (user_id, status)`, `KEY idx_user_type (user_id, document_type)`. Consumed by Tasks 3-6 (endpoint SQL) and Task 2 (dump file).

This task has no test harness (it's a SQL migration, not exercised by the Python test suite) — verification is running it against a local MySQL instance if available, or a syntax/structural self-check if not. Do not skip writing it correctly just because it isn't unit-tested.

- [ ] **Step 1: Write the migration file**

```sql
-- 014: merge app_certificate_barangay / app_certificate_indigency /
-- app_certificate_residency / app_clearance_requests into one table.
-- The four tables were byte-for-byte identical in schema; document_type
-- is the only thing that distinguishes rows now.
CREATE TABLE IF NOT EXISTS app_document_requests (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  application_number VARCHAR(40) NOT NULL UNIQUE,
  user_id BIGINT NOT NULL,
  document_type VARCHAR(20) NOT NULL,
  requester_type VARCHAR(60) DEFAULT NULL,
  purpose VARCHAR(120) DEFAULT NULL,
  years_of_residency VARCHAR(20) DEFAULT NULL,
  relationship VARCHAR(40) DEFAULT NULL,
  first_name VARCHAR(100) DEFAULT '',
  middle_name VARCHAR(100) DEFAULT '',
  last_name VARCHAR(100) DEFAULT '',
  sex VARCHAR(10) DEFAULT NULL,
  civil_status VARCHAR(20) DEFAULT NULL,
  date_of_birth DATE DEFAULT NULL,
  place_of_birth VARCHAR(150) DEFAULT '',
  email VARCHAR(150) DEFAULT '',
  contact_number VARCHAR(30) DEFAULT '',
  region VARCHAR(80) DEFAULT NULL,
  province VARCHAR(80) DEFAULT NULL,
  district VARCHAR(80) DEFAULT NULL,
  city VARCHAR(120) DEFAULT NULL,
  barangay VARCHAR(120) DEFAULT NULL,
  street_address VARCHAR(255) DEFAULT '',
  status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  KEY idx_user_status (user_id, status),
  KEY idx_user_type (user_id, document_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO app_document_requests
  (application_number, user_id, document_type, requester_type, purpose,
   years_of_residency, relationship, first_name, middle_name, last_name,
   sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
   region, province, district, city, barangay, street_address, status, created_at)
SELECT
  application_number, user_id, 'CLEARANCE', requester_type, purpose,
  years_of_residency, relationship, first_name, middle_name, last_name,
  sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
  region, province, district, city, barangay, street_address, status, created_at
FROM app_clearance_requests;

INSERT INTO app_document_requests
  (application_number, user_id, document_type, requester_type, purpose,
   years_of_residency, relationship, first_name, middle_name, last_name,
   sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
   region, province, district, city, barangay, street_address, status, created_at)
SELECT
  application_number, user_id, 'INDIGENCY', requester_type, purpose,
  years_of_residency, relationship, first_name, middle_name, last_name,
  sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
  region, province, district, city, barangay, street_address, status, created_at
FROM app_certificate_indigency;

INSERT INTO app_document_requests
  (application_number, user_id, document_type, requester_type, purpose,
   years_of_residency, relationship, first_name, middle_name, last_name,
   sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
   region, province, district, city, barangay, street_address, status, created_at)
SELECT
  application_number, user_id, 'RESIDENCY', requester_type, purpose,
  years_of_residency, relationship, first_name, middle_name, last_name,
  sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
  region, province, district, city, barangay, street_address, status, created_at
FROM app_certificate_residency;

INSERT INTO app_document_requests
  (application_number, user_id, document_type, requester_type, purpose,
   years_of_residency, relationship, first_name, middle_name, last_name,
   sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
   region, province, district, city, barangay, street_address, status, created_at)
SELECT
  application_number, user_id, 'BARANGAY_CERT', requester_type, purpose,
  years_of_residency, relationship, first_name, middle_name, last_name,
  sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
  region, province, district, city, barangay, street_address, status, created_at
FROM app_certificate_barangay;

DROP TABLE app_clearance_requests;
DROP TABLE app_certificate_indigency;
DROP TABLE app_certificate_residency;
DROP TABLE app_certificate_barangay;
```

- [ ] **Step 2: Verify against a local MySQL instance if one is available**

Run (adjust host/user/password/db to your local setup):
```bash
mysql -h 127.0.0.1 -u root smart_barangay_360_db < backend/database/migrations/014_app_document_requests.sql
```
Expected: no errors; `SHOW TABLES LIKE 'app_document_requests';` returns one row; `SELECT document_type, COUNT(*) FROM app_document_requests GROUP BY document_type;` shows the migrated row counts matching what the 4 old tables had before the migration; `SHOW TABLES LIKE 'app_%certificate%';` and `SHOW TABLES LIKE 'app_clearance_requests';` return zero rows.

If no local MySQL instance is available, skip execution but re-read the SQL once for column-count mismatches between each `INSERT` column list and its `SELECT` list (both must be the same 23 columns in the same order, `document_type` is the only literal).

- [ ] **Step 3: Commit**

```bash
git add backend/database/migrations/014_app_document_requests.sql
git commit -m "feat(db): merge certificate/clearance tables into app_document_requests"
```

---

### Task 2: Update the full schema dump to match

**Files:**
- Modify: `backend/database/smart_barangay_360_db.sql` (CREATE TABLE blocks ~lines 82-210, index blocks ~lines 431-461, AUTO_INCREMENT blocks ~lines 558-579 — exact line numbers will have shifted by the time this task runs; locate by table name instead)

**Interfaces:**
- Consumes: table definition from Task 1's migration (must match exactly).
- Produces: a fresh `mysql < smart_barangay_360_db.sql` import that yields the same end state as running all migrations including `014_app_document_requests.sql`.

- [ ] **Step 1: Remove the 4 old `CREATE TABLE` blocks (and their comment headers)**

Delete the `CREATE TABLE \`app_certificate_barangay\` (...)`, `\`app_certificate_indigency\``, `\`app_certificate_residency\``, and `\`app_clearance_requests\`` blocks (each with its preceding `--\n-- Table structure for table \`...\`\n--` comment) from the dump.

- [ ] **Step 2: Insert the single `app_document_requests` CREATE TABLE block in their place**

```sql
--
-- Table structure for table `app_document_requests`
--

CREATE TABLE `app_document_requests` (
  `id` bigint NOT NULL,
  `application_number` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` bigint NOT NULL,
  `document_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `requester_type` varchar(60) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `purpose` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `years_of_residency` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `relationship` varchar(40) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `first_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `middle_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `last_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `sex` varchar(10) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `civil_status` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_of_birth` date DEFAULT NULL,
  `place_of_birth` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `email` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `contact_number` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `region` varchar(80) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `province` varchar(80) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `district` varchar(80) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `city` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `barangay` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `street_address` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'PENDING',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

- [ ] **Step 3: Replace the 4 index blocks with a single one**

Delete the four `-- Indexes for table \`app_certificate_barangay\`` / `_indigency` / `_residency` / `-- Indexes for table \`app_clearance_requests\`` `ALTER TABLE ... ADD PRIMARY KEY ...` blocks. Insert in their place:

```sql
--
-- Indexes for table `app_document_requests`
--
ALTER TABLE `app_document_requests`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `application_number` (`application_number`),
  ADD KEY `idx_user_status` (`user_id`,`status`),
  ADD KEY `idx_user_type` (`user_id`,`document_type`);
```

- [ ] **Step 4: Replace the 4 AUTO_INCREMENT blocks with a single one**

Delete the four `-- AUTO_INCREMENT for table \`app_certificate_barangay\`` / `_indigency` / `_residency` / `\`app_clearance_requests\`` `ALTER TABLE ... MODIFY \`id\` bigint NOT NULL AUTO_INCREMENT;` blocks. Insert in their place:

```sql
--
-- AUTO_INCREMENT for table `app_document_requests`
--
ALTER TABLE `app_document_requests`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;
```

- [ ] **Step 5: Verify against a local MySQL instance if one is available**

Run against a scratch database:
```bash
mysql -h 127.0.0.1 -u root -e "DROP DATABASE IF EXISTS sb360_dump_check; CREATE DATABASE sb360_dump_check;"
mysql -h 127.0.0.1 -u root sb360_dump_check < backend/database/smart_barangay_360_db.sql
mysql -h 127.0.0.1 -u root -e "SHOW TABLES LIKE 'app_document_requests';" sb360_dump_check
mysql -h 127.0.0.1 -u root -e "DROP DATABASE sb360_dump_check;"
```
Expected: import completes with no errors; the `SHOW TABLES` query returns one row (`app_document_requests`).

If no local MySQL instance is available, skip execution but re-check that no remaining references to `app_certificate_barangay`, `app_certificate_indigency`, `app_certificate_residency`, or `app_clearance_requests` exist anywhere in the file (search the file for those 4 strings — zero matches expected).

- [ ] **Step 6: Commit**

```bash
git add backend/database/smart_barangay_360_db.sql
git commit -m "chore(db): sync full schema dump with app_document_requests merge"
```

---

### Task 3: Update `clearance.py` endpoint + its tests

**Files:**
- Modify: `backend/functions/smart_barangay_main/endpoints/clearance.py`
- Modify: `backend/functions/smart_barangay_main/tests/test_endpoint_clearance.py`

**Interfaces:**
- Consumes: `helpers.db.generate_number_id`, `helpers.db.serialize_row`, `helpers.db.transaction` (unchanged signatures), `conftest.py` fixture `cur` → `FakeCursor` (unchanged).
- Produces: `submit_clearance(cur, data, files, ts)` and `list_clearance_requests(cur, data, files, ts)` — same signatures and same JSON response shape as before (callers/Flutter side unaffected).

- [ ] **Step 1: Update the test file's assertions to expect the merged table**

Edit `backend/functions/smart_barangay_main/tests/test_endpoint_clearance.py`:

```python
import json

import pytest

from endpoints import clearance


def _valid_fields():
    return {
        "_user_id": "42", "requester_type": "Myself", "purpose": "Employment",
        "years_of_residency": "5", "relationship": "Self", "first_name": "Henry",
        "middle_name": "", "last_name": "Cruz", "sex": "Male", "civil_status": "Single",
        "date_of_birth": "1995-01-01", "place_of_birth": "Manila",
        "email": "h@example.com", "contact_number": "0917",
        "region": "III", "province": "Bataan", "district": "1", "city": "Balanga",
        "barangay": "Poblacion", "street_address": "123 St",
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


def test_submit_clearance_rolls_back_when_history_insert_fails(cur):
    cur.queue(None)  # generate_number_id collision check -> none
    cur.fail_on = "app_transaction_history"  # 2nd insert blows up
    with pytest.raises(Exception):
        clearance.submit_clearance(cur, _valid_fields(), [], "2026-06-04 10:00:00")
    # The clearance insert must be rolled back, not left orphaned.
    assert cur.connection.rolled_back is True
    assert cur.connection.committed is False


def test_submit_clearance_missing_field_400(cur):
    fields = _valid_fields()
    del fields["purpose"]
    res = clearance.submit_clearance(cur, fields, [], "ts")
    assert res["statusCode"] == 400


def test_list_clearance_requests_returns_rows(cur):
    cur.queue([{"application_number": "BC1", "status": "PENDING"}])
    res = clearance.list_clearance_requests(cur, {"_user_id": "42"}, [], "ts")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["data"][0]["application_number"] == "BC1"
    sql, params = cur.executed[0]
    assert "FROM app_document_requests" in sql
    assert "document_type" in sql
    assert params == ("42", "CLEARANCE")
```

- [ ] **Step 2: Run tests to verify they fail against the old implementation**

```bash
cd backend
pytest functions/smart_barangay_main/tests/test_endpoint_clearance.py -v
```
Expected: FAIL — `test_submit_clearance_inserts_and_returns_number` and `test_list_clearance_requests_returns_rows` fail because the code still inserts/selects against `app_clearance_requests`, not `app_document_requests`.

- [ ] **Step 3: Update the endpoint implementation**

Edit `backend/functions/smart_barangay_main/endpoints/clearance.py`:

```python
import logging

from helpers.auth import ok, fail, require
from helpers.db import generate_number_id, serialize_row, transaction

logger = logging.getLogger(__name__)

_DOCUMENT_TYPE = "CLEARANCE"
_FIELDS = [
    "requester_type", "purpose", "years_of_residency", "relationship",
    "first_name", "middle_name", "last_name", "sex", "civil_status",
    "date_of_birth", "place_of_birth", "email", "contact_number",
    "region", "province", "district", "city", "barangay", "street_address",
]
_REQUIRED = ["requester_type", "purpose", "first_name", "last_name", "barangay"]


def submit_clearance(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("submit_clearance: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        require(data, *_REQUIRED)
    except ValueError as e:
        logger.warning("submit_clearance: validation failed for user %s: %s", user_id, e)
        return fail(str(e), 400)

    try:
        application_number = generate_number_id(cur, "app_document_requests", prefix="BC")
        cols = ["application_number", "user_id", "document_type"] + _FIELDS + ["status", "created_at"]
        placeholders = ", ".join(["%s"] * len(cols))
        values = (
            [application_number, user_id, _DOCUMENT_TYPE]
            + [data.get(f) or None for f in _FIELDS]
            + ["PENDING", ts]
        )
        # Persist the request and its history mirror atomically: the pooled
        # connection autocommits, so without a transaction a history-insert
        # failure would leave an orphaned clearance row.
        with transaction(cur):
            cur.execute(
                f"INSERT INTO app_document_requests ({', '.join(cols)}) VALUES ({placeholders})",
                values,
            )
            cur.execute(
                "INSERT INTO app_transaction_history "
                "(user_id, application_number, service_type, status, created_at, updated_at) "
                "VALUES (%s, %s, %s, %s, %s, %s)",
                (user_id, application_number, "BARANGAY CLEARANCE", "PENDING", ts, ts),
            )
    except Exception:
        logger.exception(
            "submit_clearance: failed to persist request for user %s", user_id
        )
        raise

    logger.info(
        "submit_clearance: created %s for user %s", application_number, user_id
    )
    return ok({
        "status": True, "application_number": application_number,
        "document_type": "Barangay Clearance", "submission_date": ts,
    })


def list_clearance_requests(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("list_clearance_requests: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        cur.execute(
            "SELECT * FROM app_document_requests WHERE user_id=%s AND document_type=%s "
            "ORDER BY created_at DESC",
            (user_id, _DOCUMENT_TYPE),
        )
        rows = [serialize_row(r) for r in (cur.fetchall() or [])]
    except Exception:
        logger.exception(
            "list_clearance_requests: query failed for user %s", user_id
        )
        raise

    logger.info(
        "list_clearance_requests: returned %d row(s) for user %s", len(rows), user_id
    )
    return ok({"status": True, "data": rows})
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd backend
pytest functions/smart_barangay_main/tests/test_endpoint_clearance.py -v
```
Expected: PASS (all 4 tests).

- [ ] **Step 5: Commit**

```bash
git add backend/functions/smart_barangay_main/endpoints/clearance.py backend/functions/smart_barangay_main/tests/test_endpoint_clearance.py
git commit -m "feat(backend): point clearance endpoint at app_document_requests"
```

---

### Task 4: Update `certificate_indigency.py` endpoint + its tests

**Files:**
- Modify: `backend/functions/smart_barangay_main/endpoints/certificate_indigency.py`
- Modify: `backend/functions/smart_barangay_main/tests/test_endpoint_certificate_indigency.py`

**Interfaces:**
- Consumes: same as Task 3.
- Produces: `submit_certificate_indigency(cur, data, files, ts)` / `list_certificate_indigency_requests(cur, data, files, ts)` — unchanged signatures/response shape.

- [ ] **Step 1: Update the test file's assertions to expect the merged table**

Edit `backend/functions/smart_barangay_main/tests/test_endpoint_certificate_indigency.py`:

```python
import json

import pytest

from endpoints import certificate_indigency


def _valid_fields():
    return {
        "_user_id": "42", "requester_type": "Myself", "purpose": "Financial Assistance",
        "years_of_residency": "5", "relationship": "Self", "first_name": "Henry",
        "middle_name": "", "last_name": "Cruz", "sex": "Male", "civil_status": "Single",
        "date_of_birth": "1995-01-01", "place_of_birth": "Manila",
        "email": "h@example.com", "contact_number": "0917",
        "region": "III", "province": "Bataan", "district": "1", "city": "Balanga",
        "barangay": "Poblacion", "street_address": "123 St",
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
    history = [
        params for sql, params in cur.executed
        if "INSERT INTO app_transaction_history" in sql
    ]
    assert len(history) == 1
    assert "CERTIFICATE OF INDIGENCY" in history[0]
    assert body["application_number"] in history[0]
    assert cur.connection.committed is True
    assert cur.connection.rolled_back is False


def test_submit_rolls_back_when_history_insert_fails(cur):
    cur.queue(None)
    cur.fail_on = "app_transaction_history"
    with pytest.raises(Exception):
        certificate_indigency.submit_certificate_indigency(
            cur, _valid_fields(), [], "2026-06-04 10:00:00")
    assert cur.connection.rolled_back is True
    assert cur.connection.committed is False


def test_submit_missing_field_400(cur):
    fields = _valid_fields()
    del fields["purpose"]
    res = certificate_indigency.submit_certificate_indigency(cur, fields, [], "ts")
    assert res["statusCode"] == 400


def test_list_returns_rows(cur):
    cur.queue([{"application_number": "CI1", "status": "PENDING"}])
    res = certificate_indigency.list_certificate_indigency_requests(
        cur, {"_user_id": "42"}, [], "ts")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["data"][0]["application_number"] == "CI1"
    sql, params = cur.executed[0]
    assert "FROM app_document_requests" in sql
    assert "document_type" in sql
    assert params == ("42", "INDIGENCY")
```

- [ ] **Step 2: Run tests to verify they fail against the old implementation**

```bash
cd backend
pytest functions/smart_barangay_main/tests/test_endpoint_certificate_indigency.py -v
```
Expected: FAIL — insert/select still target `app_certificate_indigency`.

- [ ] **Step 3: Update the endpoint implementation**

Edit `backend/functions/smart_barangay_main/endpoints/certificate_indigency.py`:

```python
import logging

from helpers.auth import ok, fail, require
from helpers.db import generate_number_id, serialize_row, transaction

logger = logging.getLogger(__name__)

_DOCUMENT_TYPE = "INDIGENCY"
_FIELDS = [
    "requester_type", "purpose", "years_of_residency", "relationship",
    "first_name", "middle_name", "last_name", "sex", "civil_status",
    "date_of_birth", "place_of_birth", "email", "contact_number",
    "region", "province", "district", "city", "barangay", "street_address",
]
_REQUIRED = ["requester_type", "purpose", "first_name", "last_name", "barangay"]


def submit_certificate_indigency(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("submit_certificate_indigency: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        require(data, *_REQUIRED)
    except ValueError as e:
        logger.warning("submit_certificate_indigency: validation failed for user %s: %s", user_id, e)
        return fail(str(e), 400)

    try:
        application_number = generate_number_id(cur, "app_document_requests", prefix="CI")
        cols = ["application_number", "user_id", "document_type"] + _FIELDS + ["status", "created_at"]
        placeholders = ", ".join(["%s"] * len(cols))
        values = (
            [application_number, user_id, _DOCUMENT_TYPE]
            + [data.get(f) or None for f in _FIELDS]
            + ["PENDING", ts]
        )
        # Persist the request and its history mirror atomically: the pooled
        # connection autocommits, so without a transaction a history-insert
        # failure would leave an orphaned certificate row.
        with transaction(cur):
            cur.execute(
                f"INSERT INTO app_document_requests ({', '.join(cols)}) VALUES ({placeholders})",
                values,
            )
            cur.execute(
                "INSERT INTO app_transaction_history "
                "(user_id, application_number, service_type, status, created_at, updated_at) "
                "VALUES (%s, %s, %s, %s, %s, %s)",
                (user_id, application_number, "CERTIFICATE OF INDIGENCY", "PENDING", ts, ts),
            )
    except Exception:
        logger.exception(
            "submit_certificate_indigency: failed to persist request for user %s", user_id
        )
        raise

    logger.info(
        "submit_certificate_indigency: created %s for user %s", application_number, user_id
    )
    return ok({
        "status": True, "application_number": application_number,
        "document_type": "Certificate of Indigency", "submission_date": ts,
    })


def list_certificate_indigency_requests(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("list_certificate_indigency_requests: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        cur.execute(
            "SELECT * FROM app_document_requests WHERE user_id=%s AND document_type=%s "
            "ORDER BY created_at DESC",
            (user_id, _DOCUMENT_TYPE),
        )
        rows = [serialize_row(r) for r in (cur.fetchall() or [])]
    except Exception:
        logger.exception(
            "list_certificate_indigency_requests: query failed for user %s", user_id
        )
        raise

    logger.info(
        "list_certificate_indigency_requests: returned %d row(s) for user %s", len(rows), user_id
    )
    return ok({"status": True, "data": rows})
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd backend
pytest functions/smart_barangay_main/tests/test_endpoint_certificate_indigency.py -v
```
Expected: PASS (all 4 tests).

- [ ] **Step 5: Commit**

```bash
git add backend/functions/smart_barangay_main/endpoints/certificate_indigency.py backend/functions/smart_barangay_main/tests/test_endpoint_certificate_indigency.py
git commit -m "feat(backend): point indigency endpoint at app_document_requests"
```

---

### Task 5: Update `certificate_residency.py` endpoint + its tests

**Files:**
- Modify: `backend/functions/smart_barangay_main/endpoints/certificate_residency.py`
- Modify: `backend/functions/smart_barangay_main/tests/test_endpoint_certificate_residency.py`

**Interfaces:**
- Consumes: same as Task 3.
- Produces: `submit_certificate_residency(cur, data, files, ts)` / `list_certificate_residency_requests(cur, data, files, ts)` — unchanged signatures/response shape.

- [ ] **Step 1: Update the test file's assertions to expect the merged table**

Edit `backend/functions/smart_barangay_main/tests/test_endpoint_certificate_residency.py`:

```python
import json

import pytest

from endpoints import certificate_residency


def _valid_fields():
    return {
        "_user_id": "42", "requester_type": "Myself", "purpose": "Residency",
        "years_of_residency": "5", "relationship": "Self", "first_name": "Henry",
        "middle_name": "", "last_name": "Cruz", "sex": "Male", "civil_status": "Single",
        "date_of_birth": "1995-01-01", "place_of_birth": "Manila",
        "email": "h@example.com", "contact_number": "0917",
        "region": "III", "province": "Bataan", "district": "1", "city": "Balanga",
        "barangay": "Poblacion", "street_address": "123 St",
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


def test_submit_rolls_back_when_history_insert_fails(cur):
    cur.queue(None)  # generate_number_id collision check -> none
    cur.fail_on = "app_transaction_history"  # 2nd insert blows up
    with pytest.raises(Exception):
        certificate_residency.submit_certificate_residency(
            cur, _valid_fields(), [], "2026-06-04 10:00:00")
    assert cur.connection.rolled_back is True
    assert cur.connection.committed is False


def test_submit_missing_field_400(cur):
    fields = _valid_fields()
    del fields["purpose"]
    res = certificate_residency.submit_certificate_residency(cur, fields, [], "ts")
    assert res["statusCode"] == 400


def test_list_returns_rows(cur):
    cur.queue([{"application_number": "CR1", "status": "PENDING"}])
    res = certificate_residency.list_certificate_residency_requests(
        cur, {"_user_id": "42"}, [], "ts")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["data"][0]["application_number"] == "CR1"
    sql, params = cur.executed[0]
    assert "FROM app_document_requests" in sql
    assert "document_type" in sql
    assert params == ("42", "RESIDENCY")
```

- [ ] **Step 2: Run tests to verify they fail against the old implementation**

```bash
cd backend
pytest functions/smart_barangay_main/tests/test_endpoint_certificate_residency.py -v
```
Expected: FAIL — insert/select still target `app_certificate_residency`.

- [ ] **Step 3: Update the endpoint implementation**

Edit `backend/functions/smart_barangay_main/endpoints/certificate_residency.py`:

```python
import logging

from helpers.auth import ok, fail, require
from helpers.db import generate_number_id, serialize_row, transaction

logger = logging.getLogger(__name__)

_DOCUMENT_TYPE = "RESIDENCY"
_FIELDS = [
    "requester_type", "purpose", "years_of_residency", "relationship",
    "first_name", "middle_name", "last_name", "sex", "civil_status",
    "date_of_birth", "place_of_birth", "email", "contact_number",
    "region", "province", "district", "city", "barangay", "street_address",
]
_REQUIRED = ["requester_type", "purpose", "first_name", "last_name", "barangay"]


def submit_certificate_residency(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("submit_certificate_residency: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        require(data, *_REQUIRED)
    except ValueError as e:
        logger.warning("submit_certificate_residency: validation failed for user %s: %s", user_id, e)
        return fail(str(e), 400)

    try:
        application_number = generate_number_id(cur, "app_document_requests", prefix="CR")
        cols = ["application_number", "user_id", "document_type"] + _FIELDS + ["status", "created_at"]
        placeholders = ", ".join(["%s"] * len(cols))
        values = (
            [application_number, user_id, _DOCUMENT_TYPE]
            + [data.get(f) or None for f in _FIELDS]
            + ["PENDING", ts]
        )
        # Persist the request and its history mirror atomically: the pooled
        # connection autocommits, so without a transaction a history-insert
        # failure would leave an orphaned certificate row.
        with transaction(cur):
            cur.execute(
                f"INSERT INTO app_document_requests ({', '.join(cols)}) VALUES ({placeholders})",
                values,
            )
            cur.execute(
                "INSERT INTO app_transaction_history "
                "(user_id, application_number, service_type, status, created_at, updated_at) "
                "VALUES (%s, %s, %s, %s, %s, %s)",
                (user_id, application_number, "CERTIFICATE OF RESIDENCY", "PENDING", ts, ts),
            )
    except Exception:
        logger.exception(
            "submit_certificate_residency: failed to persist request for user %s", user_id
        )
        raise

    logger.info(
        "submit_certificate_residency: created %s for user %s", application_number, user_id
    )
    return ok({
        "status": True, "application_number": application_number,
        "document_type": "Certificate of Residency", "submission_date": ts,
    })


def list_certificate_residency_requests(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("list_certificate_residency_requests: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        cur.execute(
            "SELECT * FROM app_document_requests WHERE user_id=%s AND document_type=%s "
            "ORDER BY created_at DESC",
            (user_id, _DOCUMENT_TYPE),
        )
        rows = [serialize_row(r) for r in (cur.fetchall() or [])]
    except Exception:
        logger.exception(
            "list_certificate_residency_requests: query failed for user %s", user_id
        )
        raise

    logger.info(
        "list_certificate_residency_requests: returned %d row(s) for user %s", len(rows), user_id
    )
    return ok({"status": True, "data": rows})
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd backend
pytest functions/smart_barangay_main/tests/test_endpoint_certificate_residency.py -v
```
Expected: PASS (all 4 tests).

- [ ] **Step 5: Commit**

```bash
git add backend/functions/smart_barangay_main/endpoints/certificate_residency.py backend/functions/smart_barangay_main/tests/test_endpoint_certificate_residency.py
git commit -m "feat(backend): point residency endpoint at app_document_requests"
```

---

### Task 6: Update `certificate_barangay.py` endpoint + its tests

**Files:**
- Modify: `backend/functions/smart_barangay_main/endpoints/certificate_barangay.py`
- Modify: `backend/functions/smart_barangay_main/tests/test_endpoint_certificate_barangay.py`

**Interfaces:**
- Consumes: same as Task 3.
- Produces: `submit_certificate_barangay(cur, data, files, ts)` / `list_certificate_barangay_requests(cur, data, files, ts)` — unchanged signatures/response shape.

- [ ] **Step 1: Update the test file's assertions to expect the merged table**

Edit `backend/functions/smart_barangay_main/tests/test_endpoint_certificate_barangay.py`:

```python
import json

import pytest

from endpoints import certificate_barangay


def _valid_fields():
    return {
        "_user_id": "42", "requester_type": "Myself", "purpose": "Local Employment",
        "years_of_residency": "5", "relationship": "Self", "first_name": "Henry",
        "middle_name": "", "last_name": "Cruz", "sex": "Male", "civil_status": "Single",
        "date_of_birth": "1995-01-01", "place_of_birth": "Manila",
        "email": "h@example.com", "contact_number": "0917",
        "region": "III", "province": "Bataan", "district": "1", "city": "Balanga",
        "barangay": "Poblacion", "street_address": "123 St",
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
    history = [
        params for sql, params in cur.executed
        if "INSERT INTO app_transaction_history" in sql
    ]
    assert len(history) == 1
    assert "BARANGAY CERTIFICATION" in history[0]
    assert body["application_number"] in history[0]
    assert cur.connection.committed is True
    assert cur.connection.rolled_back is False


def test_submit_rolls_back_when_history_insert_fails(cur):
    cur.queue(None)
    cur.fail_on = "app_transaction_history"
    with pytest.raises(Exception):
        certificate_barangay.submit_certificate_barangay(
            cur, _valid_fields(), [], "2026-06-04 10:00:00")
    assert cur.connection.rolled_back is True
    assert cur.connection.committed is False


def test_submit_missing_field_400(cur):
    fields = _valid_fields()
    del fields["purpose"]
    res = certificate_barangay.submit_certificate_barangay(cur, fields, [], "ts")
    assert res["statusCode"] == 400


def test_list_returns_rows(cur):
    cur.queue([{"application_number": "BCT1", "status": "PENDING"}])
    res = certificate_barangay.list_certificate_barangay_requests(
        cur, {"_user_id": "42"}, [], "ts")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["data"][0]["application_number"] == "BCT1"
    sql, params = cur.executed[0]
    assert "FROM app_document_requests" in sql
    assert "document_type" in sql
    assert params == ("42", "BARANGAY_CERT")
```

- [ ] **Step 2: Run tests to verify they fail against the old implementation**

```bash
cd backend
pytest functions/smart_barangay_main/tests/test_endpoint_certificate_barangay.py -v
```
Expected: FAIL — insert/select still target `app_certificate_barangay`.

- [ ] **Step 3: Update the endpoint implementation**

Edit `backend/functions/smart_barangay_main/endpoints/certificate_barangay.py`:

```python
import logging

from helpers.auth import ok, fail, require
from helpers.db import generate_number_id, serialize_row, transaction

logger = logging.getLogger(__name__)

_DOCUMENT_TYPE = "BARANGAY_CERT"
_FIELDS = [
    "requester_type", "purpose", "years_of_residency", "relationship",
    "first_name", "middle_name", "last_name", "sex", "civil_status",
    "date_of_birth", "place_of_birth", "email", "contact_number",
    "region", "province", "district", "city", "barangay", "street_address",
]
_REQUIRED = ["requester_type", "purpose", "first_name", "last_name", "barangay"]


def submit_certificate_barangay(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("submit_certificate_barangay: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        require(data, *_REQUIRED)
    except ValueError as e:
        logger.warning("submit_certificate_barangay: validation failed for user %s: %s", user_id, e)
        return fail(str(e), 400)

    try:
        application_number = generate_number_id(cur, "app_document_requests", prefix="BCT")
        cols = ["application_number", "user_id", "document_type"] + _FIELDS + ["status", "created_at"]
        placeholders = ", ".join(["%s"] * len(cols))
        values = (
            [application_number, user_id, _DOCUMENT_TYPE]
            + [data.get(f) or None for f in _FIELDS]
            + ["PENDING", ts]
        )
        # Persist the request and its history mirror atomically: the pooled
        # connection autocommits, so without a transaction a history-insert
        # failure would leave an orphaned certificate row.
        with transaction(cur):
            cur.execute(
                f"INSERT INTO app_document_requests ({', '.join(cols)}) VALUES ({placeholders})",
                values,
            )
            cur.execute(
                "INSERT INTO app_transaction_history "
                "(user_id, application_number, service_type, status, created_at, updated_at) "
                "VALUES (%s, %s, %s, %s, %s, %s)",
                (user_id, application_number, "BARANGAY CERTIFICATION", "PENDING", ts, ts),
            )
    except Exception:
        logger.exception(
            "submit_certificate_barangay: failed to persist request for user %s", user_id
        )
        raise

    logger.info(
        "submit_certificate_barangay: created %s for user %s", application_number, user_id
    )
    return ok({
        "status": True, "application_number": application_number,
        "document_type": "Barangay Certification", "submission_date": ts,
    })


def list_certificate_barangay_requests(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        logger.warning("list_certificate_barangay_requests: unauthorized (no _user_id)")
        return fail("Unauthorized", 401)
    try:
        cur.execute(
            "SELECT * FROM app_document_requests WHERE user_id=%s AND document_type=%s "
            "ORDER BY created_at DESC",
            (user_id, _DOCUMENT_TYPE),
        )
        rows = [serialize_row(r) for r in (cur.fetchall() or [])]
    except Exception:
        logger.exception(
            "list_certificate_barangay_requests: query failed for user %s", user_id
        )
        raise

    logger.info(
        "list_certificate_barangay_requests: returned %d row(s) for user %s", len(rows), user_id
    )
    return ok({"status": True, "data": rows})
```

- [ ] **Step 4: Run tests to verify they pass**

```bash
cd backend
pytest functions/smart_barangay_main/tests/test_endpoint_certificate_barangay.py -v
```
Expected: PASS (all 4 tests).

- [ ] **Step 5: Commit**

```bash
git add backend/functions/smart_barangay_main/endpoints/certificate_barangay.py backend/functions/smart_barangay_main/tests/test_endpoint_certificate_barangay.py
git commit -m "feat(backend): point barangay certificate endpoint at app_document_requests"
```

---

### Task 7: Full test suite sanity run

**Files:** none (verification only)

**Interfaces:** none

- [ ] **Step 1: Run the entire backend test suite**

```bash
cd backend
pytest -v
```
Expected: PASS — all tests in `functions/smart_barangay_main/tests/` pass, including the 4 updated test files from Tasks 3-6 and every other pre-existing test file (unaffected by this change).

- [ ] **Step 2: Grep for any remaining references to the old table names in backend source (excluding migrations, which intentionally keep history)**

```bash
grep -rn "app_certificate_barangay\|app_certificate_indigency\|app_certificate_residency\|app_clearance_requests" backend/functions/ backend/database/smart_barangay_360_db.sql
```
Expected: no output (zero matches). The old table names should only remain in the historical migration files `003_clearance_requests.sql`, `007_certificate_indigency.sql`, `008_certificate_residency.sql`, `009_certificate_barangay.sql`, and the new `014_app_document_requests.sql` (which references them in its `INSERT ... SELECT ... FROM` and `DROP TABLE` statements — that's expected and correct).
