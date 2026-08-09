import json
import logging
import os
import random
from contextlib import contextmanager
from datetime import datetime, timedelta, timezone

import pymysql

logger = logging.getLogger(__name__)


@contextmanager
def transaction(cur):
    """Run the enclosed statements atomically on ``cur``'s connection.

    The pooled connection runs with autocommit=True, so each execute() would
    otherwise commit independently — a failure on the 2nd of two related
    inserts would leave the 1st orphaned. This wraps them in one transaction:
    commit on success, rollback on any exception (then re-raise).
    """
    conn = cur.connection
    conn.begin()
    try:
        yield
        conn.commit()
    except Exception:
        conn.rollback()
        raise

DB_HOST = os.environ.get("DB_HOST", "127.0.0.1")
DB_USER = os.environ.get("DB_USER", "root")
DB_PASSWORD = os.environ.get("DB_PASSWORD", "")
DB_NAME = os.environ.get("DB_NAME", "smart_barangay_360_db")
DB_SECRET_ID = os.environ.get("DB_SECRET_ID")

_CONN_CACHE = {}
_SECRET_CACHE = {}

_ACCESS_DENIED = 1045


def _credentials(force_refresh=False):
    """Return (user, password). Prefers Secrets Manager (DB_SECRET_ID) over the
    DB_USER/DB_PASSWORD env vars, caching the fetched secret per container.
    Pass force_refresh=True to re-read the secret after a rotation."""
    if not DB_SECRET_ID:
        return DB_USER, DB_PASSWORD
    if not force_refresh and "creds" in _SECRET_CACHE:
        return _SECRET_CACHE["creds"]

    import boto3  # provided by the Lambda runtime

    resp = boto3.client("secretsmanager").get_secret_value(SecretId=DB_SECRET_ID)
    data = json.loads(resp["SecretString"])
    creds = (data.get("username") or DB_USER, data.get("password") or DB_PASSWORD)
    _SECRET_CACHE["creds"] = creds
    return creds


def _connect(key, retried=False):
    user, password = _credentials(force_refresh=retried)
    try:
        return pymysql.connect(
            host=DB_HOST, user=user, password=password, database=key,
            charset="utf8mb4", autocommit=True,
            connect_timeout=5, read_timeout=25, write_timeout=25,
        )
    except pymysql.err.OperationalError as e:
        # Access denied + a rotating secret → the password likely rotated.
        # Drop the cached secret, re-read it once, and retry.
        if (e.args and e.args[0] == _ACCESS_DENIED and DB_SECRET_ID and not retried):
            logger.warning("db: access denied; refreshing secret and retrying")
            _SECRET_CACHE.pop("creds", None)
            return _connect(key, retried=True)
        raise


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
    fresh = _connect(key)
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


def uppercase_except(data, fields, exclude):
    """Return data[f] for each f in fields, uppercased unless f is in exclude."""
    values = []
    for f in fields:
        v = data.get(f) or None
        if v is not None and f not in exclude:
            v = v.upper()
        values.append(v)
    return values
