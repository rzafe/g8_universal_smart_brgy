# Smart Barangay Backend Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build an AWS SAM serverless backend for the `smart_barangay` Flutter app, mirroring the `bataan_lgu` backend's architecture but scoped to the six endpoints the app actually calls.

**Architecture:** A single Python 3.12 Lambda monolith router receives multipart/form-data at `POST /` (dispatched by an `endpoint` field via a `ROUTES` dict) and JSON at `POST /auth/refresh-token`. Requests are gated by a static app token (`check_token`), and protected endpoints additionally verify a JWT bearer for per-user identity. Data lives in a single MySQL database (`smart_barangay_360_db`) created by idempotent migrations. File uploads go to S3 in production with a local-filesystem fallback for offline dev.

**Tech Stack:** Python 3.12, AWS SAM, `pymysql`, `boto3`, `requests-toolbelt`, `PyJWT`, MySQL 8, `pytest`.

**Reference:** `UniversalAppLGUProject/bataan_lgu/backend`. **Spec:** `docs/superpowers/specs/2026-06-04-smart-barangay-backend-design.md`.

---

## File Structure

All paths are relative to `smart_barangay/` (the Flutter project root, which is also a git repo on branch `development`).

**Function code** — `backend/functions/smart_barangay_main/`
- `lambda_function.py` — router: path branching, token gate, JWT injection, `ROUTES`, OPTIONS/error handling.
- `requirements.txt` — runtime deps (`pymysql`, `boto3`, `requests-toolbelt`, `PyJWT`).
- `helpers/__init__.py` — empty package marker.
- `helpers/db.py` — `get_conn`, `now_ph`, `sanitize`, `serialize_row`, `generate_number_id`.
- `helpers/auth.py` — `ok`, `fail`, `require`, `hash_mpin`, `verify_mpin`, `issue_jwt`, `verify_jwt`, `create_refresh_token`, `validate_refresh_token`, `check_token`.
- `helpers/parse.py` — `parse_event`.
- `helpers/s3.py` — `generate_key`, `upload_files_from_list`.
- `endpoints/__init__.py` — empty package marker.
- `endpoints/auth.py` — `login`, `refresh_token_handler`.
- `endpoints/dashboard.py` — `get_dashboard`.
- `endpoints/clearance.py` — `submit_clearance`, `list_clearance_requests`.
- `endpoints/barangay_id.py` — `submit_barangay_id`, `list_barangay_id_applications`.
- `tests/conftest.py` — `FakeCursor`, `FakeConn` fixtures + test env.
- `tests/test_*.py` — one test module per source module.

**Database** — `backend/database/`
- `migrations/001_app_operations_and_users.sql` … `004_barangay_id_applications.sql`
- `apply-migrations.ps1`, `apply-migrations.sh`, `seed_dev_users.py`, `.env.example`, `.gitignore`, `README.md`

**Deploy** — `backend/`
- `template.yaml`, `pytest.ini`, `requirements-dev.txt`, `README.md`

### Locked interfaces (used across tasks — keep names exact)

```python
# helpers/db.py
get_conn(db=None) -> pymysql.connections.Connection
now_ph() -> str                       # 'YYYY-MM-DD HH:MM:SS' at UTC+8
sanitize(val) -> str | None
serialize_row(row: dict) -> dict
generate_number_id(cur, table, prefix='', length=12) -> str

# helpers/auth.py
ok(data: dict, code: int = 200) -> dict
fail(msg: str, code: int = 400) -> dict
require(data: dict, *keys) -> None     # raises ValueError(missing key)
hash_mpin(mpin: str, salt: str | None = None) -> tuple[str, str]   # (salt_hex, hash_hex)
verify_mpin(mpin: str, salt: str, hashed: str) -> bool
issue_jwt(user_id, ttl_seconds: int = 3600) -> str
verify_jwt(bearer: str | None) -> str | None        # returns user_id (sub) or None
create_refresh_token(cur, user_id, ttl_days: int = 30) -> str
validate_refresh_token(cur, token: str) -> str | None
check_token(token: str | None, db: str) -> pymysql.connections.Connection | None

# helpers/parse.py
parse_event(event: dict) -> tuple[dict, list]        # (data, files); file = {field_name, filename, content}

# helpers/s3.py
generate_key(prefix: str, user_id, filename: str) -> str
upload_files_from_list(files: list, prefix: str, user_id) -> dict     # {field_name: url}

# endpoint handlers all share the signature:
handler(cur, data: dict, files: list, ts: str) -> dict
# (router injects data['_user_id'] for protected endpoints)
refresh_token_handler(body: dict) -> dict            # opens its own connection
```

---

## Task 1: Scaffolding, Python env, and test harness

**Files:**
- Create: `backend/functions/smart_barangay_main/requirements.txt`
- Create: `backend/functions/smart_barangay_main/helpers/__init__.py` (empty)
- Create: `backend/functions/smart_barangay_main/endpoints/__init__.py` (empty)
- Create: `backend/requirements-dev.txt`
- Create: `backend/pytest.ini`
- Create: `backend/functions/smart_barangay_main/tests/conftest.py`
- Create: `backend/functions/smart_barangay_main/tests/test_smoke.py`

- [ ] **Step 1: Create the runtime requirements file**

`backend/functions/smart_barangay_main/requirements.txt`:
```
pymysql>=1.1.0
requests-toolbelt>=1.0.0
PyJWT>=2.8.0
# NOTE: boto3/botocore are provided by the AWS Lambda Python runtime, so they are
# NOT bundled here. helpers/s3.py lazy-imports boto3 only on the S3 upload path;
# local dev/tests use the local-filesystem fallback and never import boto3.
```

- [ ] **Step 2: Create the empty package markers**

Create `backend/functions/smart_barangay_main/helpers/__init__.py` and `backend/functions/smart_barangay_main/endpoints/__init__.py`, each containing a single comment line:
```python
# package marker
```

- [ ] **Step 3: Create the dev requirements file**

`backend/requirements-dev.txt`:
```
-r functions/smart_barangay_main/requirements.txt
pytest>=8.0.0
```

- [ ] **Step 4: Create the pytest config**

`backend/pytest.ini`:
```ini
[pytest]
pythonpath = functions/smart_barangay_main
testpaths = functions/smart_barangay_main/tests
python_files = test_*.py
```

- [ ] **Step 5: Create the test fixtures (FakeCursor / FakeConn + env)**

`backend/functions/smart_barangay_main/tests/conftest.py`:
```python
import os
import pytest

# Deterministic signing secret for JWT tests.
os.environ.setdefault("APP_SECRET", "test-app-secret-do-not-use-in-prod")
os.environ.setdefault("DB_NAME", "smart_barangay_360_db")


class FakeCursor:
    """Minimal DictCursor stand-in.

    Tests push rows onto `results` (a queue of return values). Each call to
    fetchone()/fetchall() pops the next queued value. Every execute() is
    recorded in `executed` as (sql, params).
    """

    def __init__(self):
        self.executed = []
        self.results = []          # queue of values returned by fetchone/fetchall
        self.lastrowid = 1
        self.connection = None

    def queue(self, value):
        self.results.append(value)
        return self

    def execute(self, sql, params=None):
        self.executed.append((sql, params))
        return 1

    def fetchone(self):
        return self.results.pop(0) if self.results else None

    def fetchall(self):
        val = self.results.pop(0) if self.results else []
        return val

    def close(self):
        pass


class FakeConn:
    def __init__(self, cursor=None):
        self._cursor = cursor or FakeCursor()
        self._cursor.connection = self
        self.committed = False
        self.closed = False

    def cursor(self, *args, **kwargs):
        return self._cursor

    def commit(self):
        self.committed = True

    def ping(self, reconnect=True):
        return True

    def close(self):
        self.closed = True


@pytest.fixture
def cur():
    return FakeCursor()


@pytest.fixture
def conn(cur):
    return FakeConn(cur)
```

- [ ] **Step 6: Create a smoke test**

`backend/functions/smart_barangay_main/tests/test_smoke.py`:
```python
def test_fake_cursor_queue(cur):
    cur.queue({"id": 1})
    assert cur.fetchone() == {"id": 1}
    assert cur.fetchone() is None
    cur.execute("SELECT 1", (5,))
    assert cur.executed[-1] == ("SELECT 1", (5,))
```

- [ ] **Step 7: Create the venv and install dependencies (PowerShell)**

Run from `backend/`:
```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements-dev.txt
```
Expected: all packages install successfully. All deps (pymysql, PyJWT, requests-toolbelt, pytest) are pure-Python — no compiler and no boto3 needed locally (Lambda provides boto3 at runtime). Works on Python 3.12–3.14.

- [ ] **Step 8: Run the smoke test to verify the harness**

Run from `backend/` (venv active):
```powershell
pytest -v
```
Expected: `test_smoke.py::test_fake_cursor_queue PASSED`.

- [ ] **Step 9: Add a backend .gitignore and commit**

`backend/.gitignore`:
```
.venv/
__pycache__/
*.pyc
.pytest_cache/
.aws-sam/
database/.env
uploads_local/
```

Commit:
```powershell
git add backend/.gitignore backend/pytest.ini backend/requirements-dev.txt backend/functions
git commit -m "chore: scaffold smart barangay backend + pytest harness"
```

---

## Task 2: `auth.py` — response & validation helpers

**Files:**
- Create: `backend/functions/smart_barangay_main/helpers/auth.py`
- Test: `backend/functions/smart_barangay_main/tests/test_auth_helpers.py`

- [ ] **Step 1: Write the failing test**

`backend/functions/smart_barangay_main/tests/test_auth_helpers.py`:
```python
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest functions/smart_barangay_main/tests/test_auth_helpers.py -v`
Expected: FAIL — `ModuleNotFoundError: No module named 'helpers.auth'` (or AttributeError).

- [ ] **Step 3: Write minimal implementation**

`backend/functions/smart_barangay_main/helpers/auth.py`:
```python
import json

_CORS = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type,Authorization",
    "Access-Control-Allow-Methods": "POST,OPTIONS",
}


def ok(data, code=200):
    return {"statusCode": code, "headers": _CORS, "body": json.dumps(data, default=str)}


def fail(msg, code=400):
    return ok({"status": False, "message": msg}, code)


def require(data, *keys):
    for k in keys:
        if not data.get(k):
            raise ValueError(f"Missing required field: {k}")
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest functions/smart_barangay_main/tests/test_auth_helpers.py -v`
Expected: 4 passed.

- [ ] **Step 5: Commit**

```powershell
git add backend/functions/smart_barangay_main/helpers/auth.py backend/functions/smart_barangay_main/tests/test_auth_helpers.py
git commit -m "feat(backend): add ok/fail/require response helpers"
```

---

## Task 3: `auth.py` — MPIN hashing

**Files:**
- Modify: `backend/functions/smart_barangay_main/helpers/auth.py` (append)
- Test: `backend/functions/smart_barangay_main/tests/test_mpin.py`

- [ ] **Step 1: Write the failing test**

`backend/functions/smart_barangay_main/tests/test_mpin.py`:
```python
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest functions/smart_barangay_main/tests/test_mpin.py -v`
Expected: FAIL — `AttributeError: module 'helpers.auth' has no attribute 'hash_mpin'`.

- [ ] **Step 3: Write minimal implementation**

Append to `backend/functions/smart_barangay_main/helpers/auth.py`:
```python
import hashlib
import hmac
import os

_PBKDF2_ITERATIONS = 120_000


def hash_mpin(mpin, salt=None):
    """PBKDF2-SHA256 hash of an MPIN. Returns (salt_hex, hash_hex)."""
    if salt is None:
        salt = os.urandom(16).hex()
    dk = hashlib.pbkdf2_hmac("sha256", str(mpin).encode(), salt.encode(), _PBKDF2_ITERATIONS)
    return salt, dk.hex()


def verify_mpin(mpin, salt, hashed):
    """Constant-time MPIN verification."""
    if not salt or not hashed:
        return False
    _, candidate = hash_mpin(mpin, salt)
    return hmac.compare_digest(candidate, hashed)
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest functions/smart_barangay_main/tests/test_mpin.py -v`
Expected: 4 passed.

- [ ] **Step 5: Commit**

```powershell
git add backend/functions/smart_barangay_main/helpers/auth.py backend/functions/smart_barangay_main/tests/test_mpin.py
git commit -m "feat(backend): add PBKDF2 MPIN hashing"
```

---

## Task 4: `auth.py` — JWT issue & verify

**Files:**
- Modify: `backend/functions/smart_barangay_main/helpers/auth.py` (append)
- Test: `backend/functions/smart_barangay_main/tests/test_jwt.py`

- [ ] **Step 1: Write the failing test**

`backend/functions/smart_barangay_main/tests/test_jwt.py`:
```python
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest functions/smart_barangay_main/tests/test_jwt.py -v`
Expected: FAIL — `AttributeError: ... has no attribute 'issue_jwt'`.

- [ ] **Step 3: Write minimal implementation**

Append to `backend/functions/smart_barangay_main/helpers/auth.py`:
```python
from datetime import datetime, timedelta, timezone
import jwt as _jwt

_JWT_ALG = "HS256"


def _app_secret():
    secret = os.environ.get("APP_SECRET")
    if not secret:
        raise RuntimeError("APP_SECRET is not configured")
    return secret


def issue_jwt(user_id, ttl_seconds=3600):
    now = datetime.now(timezone.utc)
    payload = {"sub": str(user_id), "iat": now, "exp": now + timedelta(seconds=ttl_seconds)}
    return _jwt.encode(payload, _app_secret(), algorithm=_JWT_ALG)


def verify_jwt(bearer):
    if not bearer:
        return None
    token = bearer[7:] if bearer.startswith("Bearer ") else bearer
    try:
        payload = _jwt.decode(token, _app_secret(), algorithms=[_JWT_ALG])
        return payload.get("sub")
    except Exception:
        return None
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest functions/smart_barangay_main/tests/test_jwt.py -v`
Expected: 4 passed.

- [ ] **Step 5: Commit**

```powershell
git add backend/functions/smart_barangay_main/helpers/auth.py backend/functions/smart_barangay_main/tests/test_jwt.py
git commit -m "feat(backend): add JWT issue/verify"
```

---

## Task 5: `auth.py` — refresh tokens & `check_token`

**Files:**
- Modify: `backend/functions/smart_barangay_main/helpers/auth.py` (append)
- Test: `backend/functions/smart_barangay_main/tests/test_token_gate.py`

- [ ] **Step 1: Write the failing test**

`backend/functions/smart_barangay_main/tests/test_token_gate.py`:
```python
import pytest
from helpers import auth
from conftest import FakeCursor, FakeConn


def test_create_refresh_token_inserts_and_returns(cur):
    token = auth.create_refresh_token(cur, "42")
    assert isinstance(token, str) and len(token) >= 16
    sql, params = cur.executed[-1]
    assert "app_refresh_tokens" in sql
    assert "42" in [str(p) for p in params]


def test_validate_refresh_token_returns_user_id(cur):
    cur.queue({"user_id": "42"})
    assert auth.validate_refresh_token(cur, "sometoken") == "42"


def test_validate_refresh_token_returns_none_when_missing(cur):
    assert auth.validate_refresh_token(cur, "bad") is None


def test_check_token_accepts_known_app_token(monkeypatch):
    fake_cur = FakeCursor()
    fake_cur.queue([{"value": "smart_barangay_app_token"}])  # fetchall row set
    fake_conn = FakeConn(fake_cur)
    monkeypatch.setattr(auth, "get_conn", lambda db=None: fake_conn)
    # app token = 13-char prefix + the stored value
    result = auth.check_token("1234567890123smart_barangay_app_token", "smart_barangay_360_db")
    assert result is fake_conn


def test_check_token_rejects_unknown(monkeypatch):
    fake_cur = FakeCursor()
    fake_cur.queue([{"value": "smart_barangay_app_token"}])
    fake_conn = FakeConn(fake_cur)
    monkeypatch.setattr(auth, "get_conn", lambda db=None: fake_conn)
    assert auth.check_token("0000000000000wrongtokenvalue", "smart_barangay_360_db") is None
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest functions/smart_barangay_main/tests/test_token_gate.py -v`
Expected: FAIL — `AttributeError: ... has no attribute 'create_refresh_token'`.

- [ ] **Step 3: Write minimal implementation**

Append to `backend/functions/smart_barangay_main/helpers/auth.py`:
```python
import secrets
from pymysql.cursors import DictCursor
from helpers.db import get_conn, now_ph


def create_refresh_token(cur, user_id, ttl_days=30):
    token = secrets.token_urlsafe(32)
    expires_at = (datetime.now(timezone.utc) + timedelta(hours=8) + timedelta(days=ttl_days)).strftime("%Y-%m-%d %H:%M:%S")
    cur.execute(
        "INSERT INTO app_refresh_tokens (user_id, token, expires_at, created_at) VALUES (%s, %s, %s, %s)",
        (user_id, token, expires_at, now_ph()),
    )
    return token


def validate_refresh_token(cur, token):
    if not token:
        return None
    cur.execute(
        "SELECT user_id FROM app_refresh_tokens WHERE token=%s AND expires_at > %s",
        (token, now_ph()),
    )
    row = cur.fetchone()
    return str(row["user_id"]) if row else None


def check_token(token, db):
    """App-token gate (bataan pattern): compares token[13:] against stored tokens."""
    if not token:
        return None
    conn = get_conn(db)
    cur = conn.cursor(DictCursor)
    cur.execute("SELECT value FROM app_user_operations_tbl WHERE value_type='token'")
    for row in cur.fetchall():
        if token[13:] == row["value"]:
            return conn
    return None
```

> Note: this introduces `from helpers.db import get_conn, now_ph` — `db.py` is created in Task 6. Run Task 6's tests too after this task, or implement Task 6 first if your runner imports eagerly. The tests in this task monkeypatch `auth.get_conn`, so they pass once `db.py` exists.

- [ ] **Step 4: Run test to verify it passes**

Run Task 6 first if `helpers.db` does not yet exist, then:
`pytest functions/smart_barangay_main/tests/test_token_gate.py -v`
Expected: 5 passed.

- [ ] **Step 5: Commit**

```powershell
git add backend/functions/smart_barangay_main/helpers/auth.py backend/functions/smart_barangay_main/tests/test_token_gate.py
git commit -m "feat(backend): add refresh-token helpers + app-token gate"
```

---

## Task 6: `db.py` — data helpers + connection

**Files:**
- Create: `backend/functions/smart_barangay_main/helpers/db.py`
- Test: `backend/functions/smart_barangay_main/tests/test_db_helpers.py`

> Implement this task **before or alongside Task 5** (Task 5 imports from `db.py`).

- [ ] **Step 1: Write the failing test**

`backend/functions/smart_barangay_main/tests/test_db_helpers.py`:
```python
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
    num = db.generate_number_id(cur, "app_clearance_requests", prefix="BC", length=12)
    assert num.startswith("BC")
    assert num[2:].isdigit() and len(num[2:]) == 12
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest functions/smart_barangay_main/tests/test_db_helpers.py -v`
Expected: FAIL — `ModuleNotFoundError: No module named 'helpers.db'`.

- [ ] **Step 3: Write minimal implementation**

`backend/functions/smart_barangay_main/helpers/db.py`:
```python
import os
import random
from datetime import datetime, timedelta, timezone

import pymysql

DB_HOST = os.environ.get("DB_HOST", "127.0.0.1")
DB_USER = os.environ.get("DB_USER", "root")
DB_PASSWORD = os.environ.get("DB_PASSWORD", "")
DB_NAME = os.environ.get("DB_NAME", "smart_barangay_360_db")

_CONN_CACHE = {}


def get_conn(db=None):
    """Return a pooled MySQL connection, reconnecting if stale."""
    key = db or DB_NAME
    cached = _CONN_CACHE.get(key)
    if cached is not None:
        try:
            cached.ping(reconnect=True)
            return cached
        except Exception:
            _CONN_CACHE.pop(key, None)
    fresh = pymysql.connect(
        host=DB_HOST, user=DB_USER, password=DB_PASSWORD, database=key,
        charset="utf8mb4", autocommit=True,
        connect_timeout=5, read_timeout=25, write_timeout=25,
    )
    _CONN_CACHE[key] = fresh
    return fresh


def now_ph():
    return (datetime.now(timezone.utc) + timedelta(hours=8)).strftime("%Y-%m-%d %H:%M:%S")


def sanitize(val):
    if val is None:
        return None
    s = str(val).strip()
    return s if s else None


def serialize_row(row):
    out = {}
    for k, v in row.items():
        if v is None:
            out[k] = ""
        elif hasattr(v, "isoformat"):
            out[k] = v.isoformat()
        else:
            out[k] = v
    return out


def generate_number_id(cur, table, prefix="", length=12):
    while True:
        num = "".join(random.choices("0123456789", k=length))
        candidate = f"{prefix}{num}"
        cur.execute(f"SELECT 1 FROM {table} WHERE application_number=%s", (candidate,))
        if not cur.fetchone():
            return candidate
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest functions/smart_barangay_main/tests/test_db_helpers.py -v`
Expected: 4 passed.

- [ ] **Step 5: Commit**

```powershell
git add backend/functions/smart_barangay_main/helpers/db.py backend/functions/smart_barangay_main/tests/test_db_helpers.py
git commit -m "feat(backend): add db connection + data helpers"
```

---

## Task 7: `parse.py` — multipart event parser

**Files:**
- Create: `backend/functions/smart_barangay_main/helpers/parse.py`
- Test: `backend/functions/smart_barangay_main/tests/test_parse.py`

- [ ] **Step 1: Write the failing test**

`backend/functions/smart_barangay_main/tests/test_parse.py`:
```python
import base64
from requests_toolbelt import MultipartEncoder
from helpers import parse


def _make_event(fields):
    enc = MultipartEncoder(fields=fields)
    body = enc.to_string()
    return {
        "headers": {"Content-Type": enc.content_type},
        "body": base64.b64encode(body).decode(),
        "isBase64Encoded": True,
    }


def test_parses_text_fields():
    event = _make_event({"endpoint": "login", "token": "t", "username": "henry"})
    data, files = parse.parse_event(event)
    assert data["endpoint"] == "login"
    assert data["username"] == "henry"
    assert files == []


def test_parses_file_field():
    event = _make_event({
        "endpoint": "submit_barangay_id",
        "applicant_photo": ("photo.jpg", b"\xff\xd8\xff", "image/jpeg"),
    })
    data, files = parse.parse_event(event)
    assert data["endpoint"] == "submit_barangay_id"
    assert len(files) == 1
    assert files[0]["field_name"] == "applicant_photo"
    assert files[0]["filename"] == "photo.jpg"
    assert files[0]["content"].read() == b"\xff\xd8\xff"
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest functions/smart_barangay_main/tests/test_parse.py -v`
Expected: FAIL — `ModuleNotFoundError: No module named 'helpers.parse'`.

- [ ] **Step 3: Write minimal implementation**

`backend/functions/smart_barangay_main/helpers/parse.py`:
```python
import base64
from io import BytesIO

from requests_toolbelt.multipart import decoder


def _header_value(headers, name):
    name = name.lower()
    for k, v in (headers or {}).items():
        if k.lower() == name:
            return v
    return None


def parse_event(event):
    """Parse an API Gateway multipart/form-data event into (data, files)."""
    headers = event.get("headers") or {}
    content_type = _header_value(headers, "content-type") or ""
    body = event.get("body") or ""
    if event.get("isBase64Encoded"):
        body = base64.b64decode(body)
    elif isinstance(body, str):
        body = body.encode()

    data, files = {}, []
    multipart = decoder.MultipartDecoder(body, content_type)
    for part in multipart.parts:
        disposition = part.headers.get(b"Content-Disposition", b"").decode()
        params = {}
        for piece in disposition.split(";"):
            piece = piece.strip()
            if "=" in piece:
                k, v = piece.split("=", 1)
                params[k.strip()] = v.strip().strip('"')
        field_name = params.get("name")
        if not field_name:
            continue
        if "filename" in params and params["filename"]:
            files.append({
                "field_name": field_name,
                "filename": params["filename"],
                "content": BytesIO(part.content),
            })
        else:
            data[field_name] = part.text
    return data, files
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest functions/smart_barangay_main/tests/test_parse.py -v`
Expected: 2 passed.

- [ ] **Step 5: Commit**

```powershell
git add backend/functions/smart_barangay_main/helpers/parse.py backend/functions/smart_barangay_main/tests/test_parse.py
git commit -m "feat(backend): add multipart event parser"
```

---

## Task 8: `s3.py` — uploads with local fallback

**Files:**
- Create: `backend/functions/smart_barangay_main/helpers/s3.py`
- Test: `backend/functions/smart_barangay_main/tests/test_s3.py`

- [ ] **Step 1: Write the failing test**

`backend/functions/smart_barangay_main/tests/test_s3.py`:
```python
from io import BytesIO
from helpers import s3


def test_generate_key_shape():
    key = s3.generate_key("barangay_id", 42, "photo.jpg")
    assert key.startswith("barangay_id/42/")
    assert key.endswith(".jpg")


def test_local_fallback_writes_files(tmp_path, monkeypatch):
    monkeypatch.setenv("LOCAL_UPLOADS_DIR", str(tmp_path))
    monkeypatch.delenv("S3_BUCKET_NAME", raising=False)
    files = [
        {"field_name": "applicant_photo", "filename": "p.jpg", "content": BytesIO(b"abc")},
        {"field_name": "government_id", "filename": "id.png", "content": BytesIO(b"xyz")},
    ]
    urls = s3.upload_files_from_list(files, "barangay_id", 42)
    assert set(urls.keys()) == {"applicant_photo", "government_id"}
    # files actually written under tmp_path
    written = list(tmp_path.rglob("*"))
    assert any(p.is_file() for p in written)
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest functions/smart_barangay_main/tests/test_s3.py -v`
Expected: FAIL — `ModuleNotFoundError: No module named 'helpers.s3'`.

- [ ] **Step 3: Write minimal implementation**

`backend/functions/smart_barangay_main/helpers/s3.py`:
```python
import os
import uuid

BUCKET = os.environ.get("S3_BUCKET_NAME")


def generate_key(prefix, user_id, filename):
    name, _, ext = filename.rpartition(".")
    name = name or "file"
    unique = uuid.uuid4().hex[:8]
    suffix = f".{ext}" if ext else ""
    return f"{prefix}/{user_id}/{name}_{unique}{suffix}"


def _upload_one(content, key, content_type):
    """Upload to S3 when configured; otherwise write to LOCAL_UPLOADS_DIR."""
    content.seek(0)
    body = content.read()
    local_dir = os.environ.get("LOCAL_UPLOADS_DIR")
    if BUCKET and not local_dir:
        import boto3
        boto3.client("s3").put_object(Bucket=BUCKET, Key=key, Body=body, ContentType=content_type)
        return f"https://{BUCKET}.s3.amazonaws.com/{key}"
    # local fallback
    base = local_dir or os.path.join(os.getcwd(), "uploads_local")
    path = os.path.join(base, key.replace("/", os.sep))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as fh:
        fh.write(body)
    return "file://" + path.replace(os.sep, "/")


def upload_files_from_list(files, prefix, user_id):
    urls = {}
    for f in files:
        key = generate_key(prefix, user_id, f.get("filename") or "file")
        ctype = "image/jpeg" if key.endswith((".jpg", ".jpeg")) else "application/octet-stream"
        urls[f["field_name"]] = _upload_one(f["content"], key, ctype)
    return urls
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest functions/smart_barangay_main/tests/test_s3.py -v`
Expected: 2 passed.

- [ ] **Step 5: Commit**

```powershell
git add backend/functions/smart_barangay_main/helpers/s3.py backend/functions/smart_barangay_main/tests/test_s3.py
git commit -m "feat(backend): add s3 upload helper with local fallback"
```

---

## Task 9: `endpoints/auth.py` — login + refresh

**Files:**
- Create: `backend/functions/smart_barangay_main/endpoints/auth.py`
- Test: `backend/functions/smart_barangay_main/tests/test_endpoint_auth.py`

- [ ] **Step 1: Write the failing test**

`backend/functions/smart_barangay_main/tests/test_endpoint_auth.py`:
```python
import json
import pytest
from helpers import auth as auth_helper
from endpoints import auth as auth_ep
from conftest import FakeCursor, FakeConn


def _user_row(mpin="1234"):
    salt, hashed = auth_helper.hash_mpin(mpin)
    return {
        "id": 42, "username": "henry", "mpin_salt": salt, "mpin_hash": hashed,
        "first_name": "Henry", "middle_name": "", "last_name": "Cruz",
        "email": "henry@example.com", "contact_number": "0917", "is_verified": 0,
    }


def test_login_success_returns_jwt_and_profile(cur):
    cur.queue(_user_row())          # SELECT user
    res = auth_ep.login(cur, {"username": "henry", "mpin": "1234"}, [], "2026-06-04 10:00:00")
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["status"] is True
    assert body["jwt"] and body["refresh_token"]
    assert body["user_profile_id"] == "42"
    assert body["data"]["username"] == "henry"


def test_login_wrong_mpin_returns_401(cur):
    cur.queue(_user_row())
    res = auth_ep.login(cur, {"username": "henry", "mpin": "0000"}, [], "ts")
    assert res["statusCode"] == 401
    assert json.loads(res["body"])["status"] is False


def test_login_unknown_user_returns_401(cur):
    cur.queue(None)
    res = auth_ep.login(cur, {"username": "ghost", "mpin": "1234"}, [], "ts")
    assert res["statusCode"] == 401


def test_login_missing_fields_returns_400(cur):
    res = auth_ep.login(cur, {"username": "henry"}, [], "ts")
    assert res["statusCode"] == 400


def test_refresh_handler_issues_new_access_token(monkeypatch):
    fake_cur = FakeCursor()
    fake_cur.queue({"user_id": "42"})   # validate_refresh_token SELECT
    fake_conn = FakeConn(fake_cur)
    monkeypatch.setattr(auth_ep, "get_conn", lambda db=None: fake_conn)
    res = auth_ep.refresh_token_handler({"refresh_token": "good"})
    body = json.loads(res["body"])
    assert res["statusCode"] == 200
    assert body["access_token"]


def test_refresh_handler_bad_token_401(monkeypatch):
    fake_cur = FakeCursor()
    fake_cur.queue(None)
    fake_conn = FakeConn(fake_cur)
    monkeypatch.setattr(auth_ep, "get_conn", lambda db=None: fake_conn)
    res = auth_ep.refresh_token_handler({"refresh_token": "bad"})
    assert res["statusCode"] == 401
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest functions/smart_barangay_main/tests/test_endpoint_auth.py -v`
Expected: FAIL — `ModuleNotFoundError: No module named 'endpoints.auth'`.

- [ ] **Step 3: Write minimal implementation**

`backend/functions/smart_barangay_main/endpoints/auth.py`:
```python
from pymysql.cursors import DictCursor

from helpers.auth import (
    ok, fail, require, verify_mpin, issue_jwt,
    create_refresh_token, validate_refresh_token,
)
from helpers.db import get_conn, serialize_row


def login(cur, data, files, ts):
    try:
        require(data, "username", "mpin")
    except ValueError as e:
        return fail(str(e), 400)

    cur.execute(
        "SELECT id, username, mpin_salt, mpin_hash, first_name, middle_name, "
        "last_name, email, contact_number, is_verified "
        "FROM app_users WHERE username=%s AND status='ACTIVE'",
        (data["username"],),
    )
    user = cur.fetchone()
    if not user or not verify_mpin(data["mpin"], user["mpin_salt"], user["mpin_hash"]):
        return fail("Invalid username or MPIN", 401)

    user_id = str(user["id"])
    jwt_token = issue_jwt(user_id)
    refresh = create_refresh_token(cur, user_id)

    profile = serialize_row({
        "id": user["id"], "username": user["username"],
        "first_name": user["first_name"], "middle_name": user["middle_name"],
        "last_name": user["last_name"], "email": user["email"],
        "contact_number": user["contact_number"],
        "is_verified": bool(user["is_verified"]),
    })
    profile["is_verified"] = bool(user["is_verified"])  # keep boolean, not ""

    return ok({
        "status": True, "message": "Login successful",
        "jwt": jwt_token, "refresh_token": refresh,
        "user_profile_id": user_id, "data": profile,
    })


def refresh_token_handler(body):
    token = (body or {}).get("refresh_token")
    if not token:
        return fail("Missing refresh_token", 401)
    conn = get_conn()
    cur = conn.cursor(DictCursor)
    user_id = validate_refresh_token(cur, token)
    if not user_id:
        return fail("Invalid or expired refresh token", 401)
    return ok({"access_token": issue_jwt(user_id)})
```

> Note on the `status='ACTIVE'` filter: Task 14's migration seeds users with `status='ACTIVE'`.

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest functions/smart_barangay_main/tests/test_endpoint_auth.py -v`
Expected: 6 passed.

- [ ] **Step 5: Commit**

```powershell
git add backend/functions/smart_barangay_main/endpoints/auth.py backend/functions/smart_barangay_main/tests/test_endpoint_auth.py
git commit -m "feat(backend): add login + refresh endpoints"
```

---

## Task 10: `endpoints/dashboard.py` — get_dashboard

**Files:**
- Create: `backend/functions/smart_barangay_main/endpoints/dashboard.py`
- Test: `backend/functions/smart_barangay_main/tests/test_endpoint_dashboard.py`

- [ ] **Step 1: Write the failing test**

`backend/functions/smart_barangay_main/tests/test_endpoint_dashboard.py`:
```python
import json
from endpoints import dashboard


def test_get_dashboard_shapes_response(cur):
    # 1) SELECT user
    cur.queue({"first_name": "Henry", "is_verified": 0})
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
    assert body["is_verified"] is False
    assert body["updates"][0]["id"] == "u1"
    assert body["documents"][0]["id"] == "barangay_clearance"
    assert body["documents"][0]["tint"] == "peach"
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest functions/smart_barangay_main/tests/test_endpoint_dashboard.py -v`
Expected: FAIL — `ModuleNotFoundError: No module named 'endpoints.dashboard'`.

- [ ] **Step 3: Write minimal implementation**

`backend/functions/smart_barangay_main/endpoints/dashboard.py`:
```python
from helpers.auth import ok, fail
from helpers.db import serialize_row


def get_dashboard(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        return fail("Unauthorized", 401)

    cur.execute("SELECT first_name, is_verified FROM app_users WHERE id=%s", (user_id,))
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
        "is_verified": bool(user["is_verified"]),
        "updates": updates,
        "documents": documents,
    })
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest functions/smart_barangay_main/tests/test_endpoint_dashboard.py -v`
Expected: 1 passed.

- [ ] **Step 5: Commit**

```powershell
git add backend/functions/smart_barangay_main/endpoints/dashboard.py backend/functions/smart_barangay_main/tests/test_endpoint_dashboard.py
git commit -m "feat(backend): add get_dashboard endpoint"
```

---

## Task 11: `endpoints/clearance.py` — submit + list

**Files:**
- Create: `backend/functions/smart_barangay_main/endpoints/clearance.py`
- Test: `backend/functions/smart_barangay_main/tests/test_endpoint_clearance.py`

- [ ] **Step 1: Write the failing test**

`backend/functions/smart_barangay_main/tests/test_endpoint_clearance.py`:
```python
import json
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
    assert any("INSERT INTO app_clearance_requests" in sql for sql, _ in cur.executed)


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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest functions/smart_barangay_main/tests/test_endpoint_clearance.py -v`
Expected: FAIL — `ModuleNotFoundError: No module named 'endpoints.clearance'`.

- [ ] **Step 3: Write minimal implementation**

`backend/functions/smart_barangay_main/endpoints/clearance.py`:
```python
from helpers.auth import ok, fail, require
from helpers.db import generate_number_id, serialize_row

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
        return fail("Unauthorized", 401)
    try:
        require(data, *_REQUIRED)
    except ValueError as e:
        return fail(str(e), 400)

    application_number = generate_number_id(cur, "app_clearance_requests", prefix="BC")
    cols = ["application_number", "user_id"] + _FIELDS + ["status", "created_at"]
    placeholders = ", ".join(["%s"] * len(cols))
    values = [application_number, user_id] + [data.get(f) or None for f in _FIELDS] + ["PENDING", ts]
    cur.execute(
        f"INSERT INTO app_clearance_requests ({', '.join(cols)}) VALUES ({placeholders})",
        values,
    )

    return ok({
        "status": True, "application_number": application_number,
        "document_type": "Barangay Clearance", "submission_date": ts,
    })


def list_clearance_requests(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        return fail("Unauthorized", 401)
    cur.execute(
        "SELECT * FROM app_clearance_requests WHERE user_id=%s ORDER BY created_at DESC",
        (user_id,),
    )
    rows = [serialize_row(r) for r in (cur.fetchall() or [])]
    return ok({"status": True, "data": rows})
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest functions/smart_barangay_main/tests/test_endpoint_clearance.py -v`
Expected: 3 passed.

- [ ] **Step 5: Commit**

```powershell
git add backend/functions/smart_barangay_main/endpoints/clearance.py backend/functions/smart_barangay_main/tests/test_endpoint_clearance.py
git commit -m "feat(backend): add clearance submit + list endpoints"
```

---

## Task 12: `endpoints/barangay_id.py` — submit + list

**Files:**
- Create: `backend/functions/smart_barangay_main/endpoints/barangay_id.py`
- Test: `backend/functions/smart_barangay_main/tests/test_endpoint_barangay_id.py`

- [ ] **Step 1: Write the failing test**

`backend/functions/smart_barangay_main/tests/test_endpoint_barangay_id.py`:
```python
import json
from io import BytesIO
from endpoints import barangay_id


def _valid_fields():
    return {
        "_user_id": "42", "first_name": "Henry", "middle_name": "", "last_name": "Cruz",
        "sex": "Male", "civil_status": "Single", "date_of_birth": "1995-01-01",
        "place_of_birth": "Manila", "nationality": "Filipino", "email": "h@example.com",
        "contact_number": "0917", "street_address": "123 St", "sitio_purok": "Purok 1",
        "barangay": "Poblacion", "years_of_residency": "5", "occupation": "Teacher",
        "blood_type": "O+", "emergency_contact_name": "Ana", "emergency_contact_number": "0918",
        "emergency_relationship": "Sister",
    }


def _files():
    return [
        {"field_name": "applicant_photo", "filename": "p.jpg", "content": BytesIO(b"abc")},
        {"field_name": "government_id", "filename": "id.jpg", "content": BytesIO(b"xyz")},
    ]


def test_submit_barangay_id_uploads_and_inserts(cur, tmp_path, monkeypatch):
    monkeypatch.setenv("LOCAL_UPLOADS_DIR", str(tmp_path))
    monkeypatch.delenv("S3_BUCKET_NAME", raising=False)
    cur.queue(None)  # number-id collision check
    res = barangay_id.submit_barangay_id(cur, _valid_fields(), _files(), "2026-06-04 10:00:00")
    body = json.loads(res["body"])
    assert body["status"] is True
    assert body["application_number"].startswith("BID")
    assert body["document_type"] == "Barangay ID"
    assert any("INSERT INTO app_barangay_id_applications" in sql for sql, _ in cur.executed)


def test_submit_barangay_id_requires_two_docs(cur):
    res = barangay_id.submit_barangay_id(cur, _valid_fields(), [], "ts")
    assert res["statusCode"] == 400


def test_list_barangay_id_applications_returns_rows(cur):
    cur.queue([{"application_number": "BID1", "status": "PENDING"}])
    res = barangay_id.list_barangay_id_applications(cur, {"_user_id": "42"}, [], "ts")
    body = json.loads(res["body"])
    assert body["data"][0]["application_number"] == "BID1"
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest functions/smart_barangay_main/tests/test_endpoint_barangay_id.py -v`
Expected: FAIL — `ModuleNotFoundError: No module named 'endpoints.barangay_id'`.

- [ ] **Step 3: Write minimal implementation**

`backend/functions/smart_barangay_main/endpoints/barangay_id.py`:
```python
from helpers.auth import ok, fail, require
from helpers.db import generate_number_id, serialize_row
from helpers.s3 import upload_files_from_list

_FIELDS = [
    "first_name", "middle_name", "last_name", "sex", "civil_status", "date_of_birth",
    "place_of_birth", "nationality", "email", "contact_number", "street_address",
    "sitio_purok", "barangay", "years_of_residency", "occupation", "blood_type",
    "emergency_contact_name", "emergency_contact_number", "emergency_relationship",
]
_REQUIRED = ["first_name", "last_name", "barangay"]
_FILE_COLUMNS = {
    "applicant_photo": "applicant_photo_url",
    "government_id": "government_id_url",
    "proof_of_residency": "proof_of_residency_url",
    "birth_certificate": "birth_certificate_url",
}


def submit_barangay_id(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        return fail("Unauthorized", 401)
    try:
        require(data, *_REQUIRED)
    except ValueError as e:
        return fail(str(e), 400)

    field_names = {f["field_name"] for f in (files or [])}
    if "applicant_photo" not in field_names or "government_id" not in field_names:
        return fail("applicant_photo and government_id are required", 400)

    urls = upload_files_from_list(files, "barangay_id", user_id)
    application_number = generate_number_id(cur, "app_barangay_id_applications", prefix="BID")

    cols = ["application_number", "user_id"] + _FIELDS + list(_FILE_COLUMNS.values()) + ["status", "created_at"]
    values = (
        [application_number, user_id]
        + [data.get(f) or None for f in _FIELDS]
        + [urls.get(field) for field in _FILE_COLUMNS.keys()]
        + ["PENDING", ts]
    )
    placeholders = ", ".join(["%s"] * len(cols))
    cur.execute(
        f"INSERT INTO app_barangay_id_applications ({', '.join(cols)}) VALUES ({placeholders})",
        values,
    )

    return ok({
        "status": True, "application_number": application_number,
        "document_type": "Barangay ID", "submission_date": ts,
    })


def list_barangay_id_applications(cur, data, files, ts):
    user_id = data.get("_user_id")
    if not user_id:
        return fail("Unauthorized", 401)
    cur.execute(
        "SELECT * FROM app_barangay_id_applications WHERE user_id=%s ORDER BY created_at DESC",
        (user_id,),
    )
    rows = [serialize_row(r) for r in (cur.fetchall() or [])]
    return ok({"status": True, "data": rows})
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest functions/smart_barangay_main/tests/test_endpoint_barangay_id.py -v`
Expected: 3 passed.

- [ ] **Step 5: Commit**

```powershell
git add backend/functions/smart_barangay_main/endpoints/barangay_id.py backend/functions/smart_barangay_main/tests/test_endpoint_barangay_id.py
git commit -m "feat(backend): add barangay ID submit + list endpoints"
```

---

## Task 13: `lambda_function.py` — router

**Files:**
- Create: `backend/functions/smart_barangay_main/lambda_function.py`
- Test: `backend/functions/smart_barangay_main/tests/test_router.py`

- [ ] **Step 1: Write the failing test**

`backend/functions/smart_barangay_main/tests/test_router.py`:
```python
import base64
import json
from requests_toolbelt import MultipartEncoder

import lambda_function as lf
from helpers import auth as auth_helper
from conftest import FakeCursor, FakeConn


def _multipart_event(fields, path="/", method="POST", auth_header=None):
    enc = MultipartEncoder(fields=fields)
    headers = {"Content-Type": enc.content_type}
    if auth_header:
        headers["Authorization"] = auth_header
    return {
        "httpMethod": method, "path": path, "resource": path,
        "headers": headers,
        "body": base64.b64encode(enc.to_string()).decode(),
        "isBase64Encoded": True,
    }


def _patch_conn(monkeypatch, cur):
    conn = FakeConn(cur)
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: conn)
    monkeypatch.setattr(lf, "get_conn", lambda db=None: conn)
    return conn


def test_options_returns_200():
    res = lf.lambda_handler({"httpMethod": "OPTIONS", "headers": {}}, None)
    assert res["statusCode"] == 200


def test_missing_token_or_endpoint_fails(monkeypatch):
    cur = FakeCursor()
    _patch_conn(monkeypatch, cur)
    event = _multipart_event({"endpoint": "login"})  # no token
    res = lf.lambda_handler(event, None)
    assert json.loads(res["body"])["status"] is False


def test_bad_app_token_returns_403(monkeypatch):
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: None)
    event = _multipart_event({"endpoint": "login", "token": "x", "db_name": "smart_barangay_360_db"})
    res = lf.lambda_handler(event, None)
    assert res["statusCode"] == 403


def test_public_login_dispatches(monkeypatch):
    cur = FakeCursor()
    _patch_conn(monkeypatch, cur)
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: FakeConn(cur))
    monkeypatch.setitem(lf.ROUTES, "login", lambda c, d, f, ts: auth_helper.ok({"status": True, "hit": "login"}))
    event = _multipart_event({"endpoint": "login", "token": "t", "db_name": "smart_barangay_360_db"})
    res = lf.lambda_handler(event, None)
    assert json.loads(res["body"])["hit"] == "login"


def test_protected_without_jwt_returns_401(monkeypatch):
    cur = FakeCursor()
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: FakeConn(cur))
    event = _multipart_event({"endpoint": "get_dashboard", "token": "t", "db_name": "smart_barangay_360_db"})
    res = lf.lambda_handler(event, None)
    assert res["statusCode"] == 401


def test_protected_with_valid_jwt_injects_user_id(monkeypatch):
    cur = FakeCursor()
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: FakeConn(cur))
    captured = {}
    def fake_dash(c, d, f, ts):
        captured["uid"] = d.get("_user_id")
        return auth_helper.ok({"status": True})
    monkeypatch.setitem(lf.ROUTES, "get_dashboard", fake_dash)
    token = auth_helper.issue_jwt("42")
    event = _multipart_event(
        {"endpoint": "get_dashboard", "token": "t", "db_name": "smart_barangay_360_db"},
        auth_header="Bearer " + token,
    )
    res = lf.lambda_handler(event, None)
    assert res["statusCode"] == 200
    assert captured["uid"] == "42"


def test_refresh_path_routes_to_refresh_handler(monkeypatch):
    monkeypatch.setattr(lf.auth_ep, "refresh_token_handler", lambda body: auth_helper.ok({"access_token": "new"}))
    event = {"httpMethod": "POST", "path": "/auth/refresh-token", "resource": "/auth/refresh-token",
             "headers": {"Content-Type": "application/json"},
             "body": json.dumps({"refresh_token": "r"}), "isBase64Encoded": False}
    res = lf.lambda_handler(event, None)
    assert json.loads(res["body"])["access_token"] == "new"


def test_unknown_endpoint_fails(monkeypatch):
    cur = FakeCursor()
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: FakeConn(cur))
    token = auth_helper.issue_jwt("42")
    event = _multipart_event(
        {"endpoint": "does_not_exist", "token": "t", "db_name": "smart_barangay_360_db"},
        auth_header="Bearer " + token,
    )
    res = lf.lambda_handler(event, None)
    assert json.loads(res["body"])["status"] is False
```

- [ ] **Step 2: Run test to verify it fails**

Run: `pytest functions/smart_barangay_main/tests/test_router.py -v`
Expected: FAIL — `ModuleNotFoundError: No module named 'lambda_function'`.

- [ ] **Step 3: Write minimal implementation**

`backend/functions/smart_barangay_main/lambda_function.py`:
```python
import json
import logging

from pymysql.cursors import DictCursor

from helpers import auth
from helpers.auth import ok, fail
from helpers.db import get_conn, now_ph
from helpers.parse import parse_event
from endpoints import auth as auth_ep
from endpoints import dashboard, clearance, barangay_id

logger = logging.getLogger()
logger.setLevel(logging.INFO)

ROUTES = {
    "login": auth_ep.login,
    "get_dashboard": dashboard.get_dashboard,
    "submit_clearance": clearance.submit_clearance,
    "list_clearance_requests": clearance.list_clearance_requests,
    "submit_barangay_id": barangay_id.submit_barangay_id,
    "list_barangay_id_applications": barangay_id.list_barangay_id_applications,
}

# Endpoints that do NOT require a user JWT (gated only by the app token).
PUBLIC_ENDPOINTS = {"login"}

_CORS = {
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type,Authorization",
    "Access-Control-Allow-Methods": "POST,OPTIONS",
}


def _path(event):
    return event.get("path") or event.get("rawPath") or event.get("resource") or ""


def lambda_handler(event, context):
    try:
        if event.get("httpMethod") == "OPTIONS":
            return {"statusCode": 200, "headers": _CORS, "body": ""}

        # JSON refresh route.
        if _path(event).endswith("/auth/refresh-token"):
            body = json.loads(event.get("body") or "{}")
            return auth_ep.refresh_token_handler(body)

        data, files = parse_event(event)
        endpoint = data.get("endpoint")
        token = data.get("token")
        db_name = data.get("db_name")
        if not endpoint or not token:
            return fail("Missing endpoint or token")

        conn = auth.check_token(token, db_name or None)
        if conn is None:
            return fail("Access Denied", 403)

        if endpoint not in PUBLIC_ENDPOINTS:
            headers = event.get("headers") or {}
            bearer = headers.get("Authorization") or headers.get("authorization")
            user_id = auth.verify_jwt(bearer)
            if not user_id:
                return fail("Unauthorized", 401)
            data["_user_id"] = user_id

        handler = ROUTES.get(endpoint)
        if not handler:
            return fail(f"Unknown endpoint: {endpoint}")

        cur = conn.cursor(DictCursor)
        return handler(cur, data, files, now_ph())
    except Exception as e:  # noqa: BLE001
        logger.error("Server error: %s", e, exc_info=True)
        return fail(f"Server error: {e}", 500)
```

- [ ] **Step 4: Run test to verify it passes**

Run: `pytest functions/smart_barangay_main/tests/test_router.py -v`
Expected: 8 passed.

- [ ] **Step 5: Run the FULL suite**

Run from `backend/`: `pytest -v`
Expected: all tests pass (Tasks 1–13).

- [ ] **Step 6: Commit**

```powershell
git add backend/functions/smart_barangay_main/lambda_function.py backend/functions/smart_barangay_main/tests/test_router.py
git commit -m "feat(backend): add lambda router with token gate + JWT injection"
```

---

## Task 14: Database migrations + dev seed

**Files:**
- Create: `backend/database/migrations/001_app_operations_and_users.sql`
- Create: `backend/database/migrations/002_dashboard.sql`
- Create: `backend/database/migrations/003_clearance_requests.sql`
- Create: `backend/database/migrations/004_barangay_id_applications.sql`
- Create: `backend/database/.env.example`
- Create: `backend/database/.gitignore`
- Create: `backend/database/apply-migrations.ps1`
- Create: `backend/database/apply-migrations.sh`
- Create: `backend/database/seed_dev_users.py`
- Create: `backend/database/README.md`

- [ ] **Step 1: Write migration 001 (operations, users, refresh tokens)**

`backend/database/migrations/001_app_operations_and_users.sql`:
```sql
-- 001: app operations table (app token gate), users, refresh tokens.
CREATE TABLE IF NOT EXISTS app_user_operations_tbl (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  value_type VARCHAR(50) NOT NULL,
  value VARCHAR(255) NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_type_value (value_type, value)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- App token gate: app sends '1234567890123smart_barangay_app_token'; check_token
-- compares token[13:] == 'smart_barangay_app_token'.
INSERT INTO app_user_operations_tbl (value_type, value)
VALUES ('token', 'smart_barangay_app_token')
ON DUPLICATE KEY UPDATE value = VALUES(value);

CREATE TABLE IF NOT EXISTS app_users (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(100) NOT NULL UNIQUE,
  mpin_hash VARCHAR(255) NOT NULL,
  mpin_salt VARCHAR(64) NOT NULL,
  first_name VARCHAR(100) DEFAULT '',
  middle_name VARCHAR(100) DEFAULT '',
  last_name VARCHAR(100) DEFAULT '',
  sex VARCHAR(10) DEFAULT NULL,
  civil_status VARCHAR(20) DEFAULT NULL,
  date_of_birth DATE DEFAULT NULL,
  email VARCHAR(150) DEFAULT '',
  contact_number VARCHAR(30) DEFAULT '',
  street_address VARCHAR(255) DEFAULT '',
  sitio_purok VARCHAR(100) DEFAULT '',
  barangay VARCHAR(120) DEFAULT '',
  is_verified TINYINT(1) NOT NULL DEFAULT 0,
  registration_id VARCHAR(255) DEFAULT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS app_refresh_tokens (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  token VARCHAR(255) NOT NULL UNIQUE,
  expires_at DATETIME NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  KEY idx_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

- [ ] **Step 2: Write migration 002 (dashboard content)**

`backend/database/migrations/002_dashboard.sql`:
```sql
-- 002: dashboard updates feed + document catalog.
CREATE TABLE IF NOT EXISTS app_updates (
  id VARCHAR(40) PRIMARY KEY,
  title VARCHAR(200) DEFAULT '',
  body TEXT,
  image_url VARCHAR(500) DEFAULT NULL,
  posted_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO app_updates (id, title, body, status) VALUES
  ('u1', 'Community Clean-up Drive', 'Join us this Saturday.', 'ACTIVE'),
  ('u2', 'Free Medical Mission', 'Health center, 8AM-12PM.', 'ACTIVE'),
  ('u3', 'Barangay Assembly', 'Monthly assembly announcement.', 'ACTIVE')
ON DUPLICATE KEY UPDATE title = VALUES(title), body = VALUES(body);

CREATE TABLE IF NOT EXISTS app_documents_catalog (
  doc_key VARCHAR(60) PRIMARY KEY,
  label VARCHAR(120) NOT NULL,
  tint VARCHAR(20) NOT NULL,
  enabled TINYINT(1) NOT NULL DEFAULT 1,
  sort_order INT NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO app_documents_catalog (doc_key, label, tint, sort_order) VALUES
  ('barangay_clearance', 'Barangay Clearance', 'peach', 1),
  ('certificate_of_residency', 'Certificate of Residency', 'blue', 2),
  ('certificate_of_indigency', 'Certificate of Indigency', 'pink', 3),
  ('barangay_certification', 'Barangay Certification', 'green', 4)
ON DUPLICATE KEY UPDATE label = VALUES(label), tint = VALUES(tint), sort_order = VALUES(sort_order);
```

- [ ] **Step 3: Write migration 003 (clearance requests)**

`backend/database/migrations/003_clearance_requests.sql`:
```sql
-- 003: barangay clearance requests.
CREATE TABLE IF NOT EXISTS app_clearance_requests (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  application_number VARCHAR(40) NOT NULL UNIQUE,
  user_id BIGINT NOT NULL,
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
  KEY idx_user_status (user_id, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

- [ ] **Step 4: Write migration 004 (barangay ID applications)**

`backend/database/migrations/004_barangay_id_applications.sql`:
```sql
-- 004: barangay ID applications (with uploaded document URLs).
CREATE TABLE IF NOT EXISTS app_barangay_id_applications (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  application_number VARCHAR(40) NOT NULL UNIQUE,
  user_id BIGINT NOT NULL,
  first_name VARCHAR(100) DEFAULT '',
  middle_name VARCHAR(100) DEFAULT '',
  last_name VARCHAR(100) DEFAULT '',
  sex VARCHAR(10) DEFAULT NULL,
  civil_status VARCHAR(20) DEFAULT NULL,
  date_of_birth DATE DEFAULT NULL,
  place_of_birth VARCHAR(150) DEFAULT '',
  nationality VARCHAR(80) DEFAULT '',
  email VARCHAR(150) DEFAULT '',
  contact_number VARCHAR(30) DEFAULT '',
  street_address VARCHAR(255) DEFAULT '',
  sitio_purok VARCHAR(100) DEFAULT '',
  barangay VARCHAR(120) DEFAULT NULL,
  years_of_residency VARCHAR(20) DEFAULT NULL,
  occupation VARCHAR(120) DEFAULT '',
  blood_type VARCHAR(8) DEFAULT NULL,
  emergency_contact_name VARCHAR(120) DEFAULT '',
  emergency_contact_number VARCHAR(30) DEFAULT '',
  emergency_relationship VARCHAR(40) DEFAULT NULL,
  applicant_photo_url VARCHAR(500) DEFAULT NULL,
  government_id_url VARCHAR(500) DEFAULT NULL,
  proof_of_residency_url VARCHAR(500) DEFAULT NULL,
  birth_certificate_url VARCHAR(500) DEFAULT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  KEY idx_user_status (user_id, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
```

- [ ] **Step 5: Write the .env example and .gitignore**

`backend/database/.env.example`:
```
DB_HOST=127.0.0.1
DB_USER=root
DB_PASSWORD=
DB_NAME=smart_barangay_360_db
```

`backend/database/.gitignore`:
```
.env
```

- [ ] **Step 6: Write the dev seed script**

`backend/database/seed_dev_users.py`:
```python
"""Seed a dev resident so login works end-to-end. DEV ONLY — do not run in prod.

Usage (from backend/, venv active):
    python database/seed_dev_users.py
Reads DB_* from environment (or database/.env if python-dotenv is installed).
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "functions", "smart_barangay_main"))

import pymysql
from helpers.auth import hash_mpin

DEV_USERS = [
    {"username": "henry", "mpin": "1234", "first_name": "Henry", "last_name": "Cruz",
     "email": "henry@example.com", "contact_number": "09170000000", "barangay": "Poblacion"},
]


def main():
    conn = pymysql.connect(
        host=os.environ.get("DB_HOST", "127.0.0.1"),
        user=os.environ.get("DB_USER", "root"),
        password=os.environ.get("DB_PASSWORD", ""),
        database=os.environ.get("DB_NAME", "smart_barangay_360_db"),
        charset="utf8mb4", autocommit=True,
    )
    cur = conn.cursor()
    for u in DEV_USERS:
        salt, hashed = hash_mpin(u["mpin"])
        cur.execute(
            "INSERT INTO app_users (username, mpin_hash, mpin_salt, first_name, last_name, "
            "email, contact_number, barangay, is_verified, status) "
            "VALUES (%s,%s,%s,%s,%s,%s,%s,%s,0,'ACTIVE') "
            "ON DUPLICATE KEY UPDATE mpin_hash=VALUES(mpin_hash), mpin_salt=VALUES(mpin_salt)",
            (u["username"], hashed, salt, u["first_name"], u["last_name"],
             u["email"], u["contact_number"], u["barangay"]),
        )
        print(f"seeded user: {u['username']} (MPIN {u['mpin']})")
    conn.close()


if __name__ == "__main__":
    main()
```

- [ ] **Step 7: Write the migration runners**

`backend/database/apply-migrations.ps1`:
```powershell
# Apply all migrations in order, then seed dev users.
# Requires the `mysql` CLI on PATH. Run from backend/database/.
param(
  [string]$EnvFile = ".env"
)
if (Test-Path $EnvFile) {
  Get-Content $EnvFile | ForEach-Object {
    if ($_ -match '^\s*([^#=]+)=(.*)$') { Set-Item -Path "env:$($matches[1].Trim())" -Value $matches[2].Trim() }
  }
}
$db = $env:DB_NAME; if (-not $db) { $db = "smart_barangay_360_db" }
& mysql -h $env:DB_HOST -u $env:DB_USER "--password=$($env:DB_PASSWORD)" -e "CREATE DATABASE IF NOT EXISTS \`$db\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
Get-ChildItem -Path "migrations" -Filter "*.sql" | Sort-Object Name | ForEach-Object {
  Write-Host "applying $($_.Name)"
  & mysql -h $env:DB_HOST -u $env:DB_USER "--password=$($env:DB_PASSWORD)" $db -e "source migrations/$($_.Name)"
}
Write-Host "migrations applied to $db"
```

`backend/database/apply-migrations.sh`:
```bash
#!/usr/bin/env bash
# Apply all migrations in order. Run from backend/database/.
set -euo pipefail
[ -f .env ] && set -a && . ./.env && set +a
DB="${DB_NAME:-smart_barangay_360_db}"
mysql -h "${DB_HOST}" -u "${DB_USER}" "-p${DB_PASSWORD}" \
  -e "CREATE DATABASE IF NOT EXISTS \`${DB}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
for f in $(ls migrations/*.sql | sort); do
  echo "applying ${f}"
  mysql -h "${DB_HOST}" -u "${DB_USER}" "-p${DB_PASSWORD}" "${DB}" < "${f}"
done
echo "migrations applied to ${DB}"
```

- [ ] **Step 8: Write the database README**

`backend/database/README.md`:
```markdown
# Smart Barangay Database

Single MySQL database `smart_barangay_360_db`. Migrations are idempotent and applied in
numeric order.

## Apply migrations (local)
1. Copy `.env.example` to `.env` and fill in DB credentials.
2. Ensure the `mysql` CLI is installed and on PATH.
3. From `backend/database/`:
   - Windows: `./apply-migrations.ps1`
   - macOS/Linux: `bash apply-migrations.sh`
4. Seed a dev resident (DEV ONLY): from `backend/` with the venv active,
   `python database/seed_dev_users.py` → creates user `henry` / MPIN `1234`.

## ⚠️ Production note
`seed_dev_users.py` and the sample MPIN `1234` are for local development only.
Never run the seed script against a production database.
```

- [ ] **Step 9: Verify migrations against a local MySQL (if available)**

If a local MySQL is available, run from `backend/database/`:
```powershell
Copy-Item .env.example .env   # edit credentials first
./apply-migrations.ps1
```
Then seed and confirm:
```powershell
cd ..
.\.venv\Scripts\Activate.ps1
python database/seed_dev_users.py
```
Expected: "migrations applied to smart_barangay_360_db" and "seeded user: henry (MPIN 1234)".

If no local MySQL is available, perform a syntax sanity check instead (no DB needed):
```powershell
Get-Content backend/database/migrations/*.sql | Select-String "CREATE TABLE" | Measure-Object
```
Expected: 7 `CREATE TABLE` statements across the four migrations. (Document that a live
MySQL run is still required before deploy.)

- [ ] **Step 10: Commit**

```powershell
git add backend/database
git commit -m "feat(backend): add MySQL migrations, runners, and dev seed"
```

---

## Task 15: SAM template, README, and end-to-end verification

**Files:**
- Create: `backend/template.yaml`
- Create: `backend/README.md`
- Create: `backend/functions/smart_barangay_main/tests/test_e2e_local.py`

- [ ] **Step 1: Write the SAM template (parameterized)**

`backend/template.yaml`:
```yaml
AWSTemplateFormatVersion: '2010-09-09'
Transform: AWS::Serverless-2016-10-31
Description: Smart Barangay backend (single Lambda monolith router + MySQL).

Parameters:
  DbHost: { Type: String, Description: MySQL host endpoint }
  DbUser: { Type: String, Default: admin }
  DbPassword: { Type: String, NoEcho: true }
  DbName: { Type: String, Default: smart_barangay_360_db }
  AppSecret: { Type: String, NoEcho: true, Description: JWT signing secret }
  S3BucketName: { Type: String, Default: smart-barangay-uploads }

Globals:
  Function:
    Runtime: python3.12
    Timeout: 30
    MemorySize: 512

Resources:
  SmartBarangayMainFunction:
    Type: AWS::Serverless::Function
    Properties:
      FunctionName: SmartBarangay-MainPost
      CodeUri: functions/smart_barangay_main/
      Handler: lambda_function.lambda_handler
      Environment:
        Variables:
          DB_HOST: !Ref DbHost
          DB_USER: !Ref DbUser
          DB_PASSWORD: !Ref DbPassword
          DB_NAME: !Ref DbName
          APP_SECRET: !Ref AppSecret
          S3_BUCKET_NAME: !Ref S3BucketName
      Policies:
        - S3CrudPolicy: { BucketName: !Ref S3BucketName }
      Events:
        MainPost:
          Type: Api
          Properties: { Path: /, Method: post }
        RefreshToken:
          Type: Api
          Properties: { Path: /auth/refresh-token, Method: post }
        CorsOptions:
          Type: Api
          Properties: { Path: /, Method: options }

Outputs:
  ApiBaseUrl:
    Description: Base URL to put in the Flutter app's AppConfig.apiBaseUrl
    Value: !Sub "https://${ServerlessRestApi}.execute-api.${AWS::Region}.amazonaws.com/Prod"
```

- [ ] **Step 2: Write the backend README**

`backend/README.md`:
```markdown
# Smart Barangay Backend

AWS SAM serverless backend for the STRAT360 Smart Barangay app. Mirrors the
`bataan_lgu` backend architecture, scoped to the endpoints this app calls.

## Architecture
- Single Python 3.12 Lambda (`functions/smart_barangay_main/`) routing multipart
  `POST /` by an `endpoint` field, plus JSON `POST /auth/refresh-token`.
- App-token gate (`check_token`) + per-user JWT bearer.
- Single MySQL DB `smart_barangay_360_db` (see `database/`).
- File uploads → S3 (local-dir fallback for offline dev).

## Endpoints
`login`, `get_dashboard`, `submit_clearance`, `list_clearance_requests`,
`submit_barangay_id`, `list_barangay_id_applications`, and `POST /auth/refresh-token`.

## Local development
```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements-dev.txt
pytest -v                      # run the test suite
```
Apply DB migrations: see `database/README.md`.

## Deploy
```bash
sam build
sam deploy --guided   # supply DbHost, DbPassword, AppSecret, S3BucketName
```
Then set `AppConfig.apiBaseUrl` in the Flutter app to the `ApiBaseUrl` stack output.

## Connecting the app
`lib/config/app_config.dart` → set `apiBaseUrl`. The app already sends the app token
`1234567890123smart_barangay_app_token` and `db_name=smart_barangay_360_db`, which match
this backend. (The dashboard / clearance / Barangay-ID cubits are currently mocked in the
app; wiring them to these endpoints is a separate app-side task.)
```

- [ ] **Step 3: Write an end-to-end handler test (no AWS, no MySQL)**

`backend/functions/smart_barangay_main/tests/test_e2e_local.py`:
```python
"""End-to-end-ish test: drive lambda_handler for login then a protected call,
using FakeConn so no MySQL/AWS is needed. Proves the full request path wiring."""
import base64
import json
from requests_toolbelt import MultipartEncoder

import lambda_function as lf
from helpers import auth as auth_helper
from conftest import FakeCursor, FakeConn


def _event(fields, auth_header=None):
    enc = MultipartEncoder(fields=fields)
    headers = {"Content-Type": enc.content_type}
    if auth_header:
        headers["Authorization"] = auth_header
    return {"httpMethod": "POST", "path": "/", "resource": "/", "headers": headers,
            "body": base64.b64encode(enc.to_string()).decode(), "isBase64Encoded": True}


def test_login_then_dashboard_flow(monkeypatch):
    salt, hashed = auth_helper.hash_mpin("1234")
    user_row = {"id": 42, "username": "henry", "mpin_salt": salt, "mpin_hash": hashed,
                "first_name": "Henry", "middle_name": "", "last_name": "Cruz",
                "email": "h@example.com", "contact_number": "0917", "is_verified": 0}

    login_cur = FakeCursor(); login_cur.queue(user_row)
    dash_cur = FakeCursor()
    dash_cur.queue({"first_name": "Henry", "is_verified": 0})  # user
    dash_cur.queue([{"id": "u1", "title": "Hi", "image_url": None}])  # updates
    dash_cur.queue([{"doc_key": "barangay_clearance", "label": "Barangay Clearance", "tint": "peach"}])

    conns = {"login": FakeConn(login_cur), "dash": FakeConn(dash_cur)}
    state = {"next": "login"}
    monkeypatch.setattr(lf.auth, "check_token", lambda token, db: conns[state["next"]])

    # 1) login
    res = lf.lambda_handler(_event({"endpoint": "login", "token": "t", "db_name": "smart_barangay_360_db",
                                    "username": "henry", "mpin": "1234"}), None)
    body = json.loads(res["body"])
    assert body["status"] is True and body["jwt"]
    jwt_token = body["jwt"]

    # 2) dashboard with the issued JWT
    state["next"] = "dash"
    res2 = lf.lambda_handler(_event({"endpoint": "get_dashboard", "token": "t", "db_name": "smart_barangay_360_db"},
                                    auth_header="Bearer " + jwt_token), None)
    body2 = json.loads(res2["body"])
    assert res2["statusCode"] == 200
    assert body2["user_name"] == "Henry"
    assert body2["documents"][0]["id"] == "barangay_clearance"
```

- [ ] **Step 4: Run the full suite**

Run from `backend/`: `pytest -v`
Expected: ALL tests pass, including `test_e2e_local.py::test_login_then_dashboard_flow`.

- [ ] **Step 5: Validate the SAM template (if SAM CLI installed)**

```powershell
sam validate --lint
```
Expected: "template.yaml is a valid SAM Template". (If the SAM CLI is not installed, note
this as a pre-deploy step in the README and skip.)

- [ ] **Step 6: Commit**

```powershell
git add backend/template.yaml backend/README.md backend/functions/smart_barangay_main/tests/test_e2e_local.py
git commit -m "feat(backend): add SAM template, README, and e2e local test"
```

---

## Task 16: Point the Flutter app at the backend (minimal wiring)

**Files:**
- Modify: `lib/config/app_config.dart:35`

> This is the one required app-side change from the spec (§9). Un-mocking the dashboard /
> clearance / Barangay-ID cubits is intentionally out of scope here.

- [ ] **Step 1: Update the API base URL**

In `lib/config/app_config.dart`, replace the placeholder. For a deployed stack use the
`ApiBaseUrl` output; for local `sam local start-api` use the local URL.

```dart
  // ─── API Configuration ────────────────────────────────────────
  // Smart Barangay backend (see backend/). For local dev with
  // `sam local start-api`, use http://10.0.2.2:3000 on Android emulator.
  static const String apiBaseUrl = 'https://REPLACE_WITH_STACK_OUTPUT.execute-api.ap-southeast-1.amazonaws.com/Prod';
  static const String loginPath = '/';
  static const String postPath = '/';
  static const String dbName = 'smart_barangay_360_db';
```

- [ ] **Step 2: Verify the app still analyzes cleanly**

Run from `smart_barangay/`:
```powershell
flutter analyze lib/config/app_config.dart
```
Expected: "No issues found!"

- [ ] **Step 3: Commit**

```powershell
git add lib/config/app_config.dart
git commit -m "chore: point app at smart barangay backend base URL"
```

---

## Self-Review

**1. Spec coverage:**
- §4 architecture & directory layout → Tasks 1–15 create the exact tree. ✓
- §4.1 request flow (`/` multipart + `/auth/refresh-token`, token gate, JWT, 401) → Task 13 router + tests. ✓
- §4.2 handler signature `(cur, data, files, ts)` → all endpoint tasks. ✓
- §5.1 login (keys `status`/`jwt`/`refresh_token`/`user_profile_id`/`data`) → Task 9. ✓
- §5.2 refresh → Task 9 `refresh_token_handler` + Task 13 routing. ✓
- §5.3 get_dashboard (user_name/is_verified/updates/documents, tint enum) → Task 10. ✓
- §5.4 submit_clearance (BC number) → Task 11. ✓
- §5.5 submit_barangay_id (files + BID number, required photo+id) → Task 12. ✓
- §5.6 list_* endpoints → Tasks 11 & 12. ✓
- §6 four migrations + seed data + dev user → Task 14. ✓
- §7 helpers db/auth/parse/s3 → Tasks 2–8. ✓
- §8 parameterized template, local dev, local upload fallback, verification → Tasks 8, 14, 15. ✓
- §9 app wiring (set apiBaseUrl; un-mock as follow-up) → Task 16. ✓
- §10 dev-only MPIN flagged, APP_SECRET fail-closed (`_app_secret` raises), S3 prod note → Tasks 4, 14 README. ✓

**2. Placeholder scan:** No "TBD"/"add error handling"-style placeholders; every code step contains full code. The only literal `REPLACE_WITH_STACK_OUTPUT` is an intentional runtime value the user fills post-deploy (documented). ✓

**3. Type/name consistency:** Handler signature `(cur, data, files, ts)` uniform; `ROUTES` keys match the app's endpoint strings and the spec table; `_user_id` injection consistent between Task 13 and Tasks 10–12; `check_token`/`verify_jwt`/`get_conn`/`now_ph`/`generate_number_id`/`upload_files_from_list` names match the locked-interfaces list and their definitions. ✓

**Note for executor:** Task 5 (`auth.py` refresh/check_token code) imports from Task 6 (`db.py`) — a one-way dependency (`auth → db`; `db.py` does not import `auth`). Implement **Task 6 before Task 5**, or implement both before running either's tests.
