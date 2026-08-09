import hashlib
import hmac
import json
import os
import secrets
from datetime import datetime, timedelta, timezone

import jwt as _jwt
from pymysql.cursors import DictCursor

from helpers.db import get_conn, now_ph

_CORS = {
    "Content-Type": "application/json",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type,Authorization",
    "Access-Control-Allow-Methods": "POST,OPTIONS",
}

_PBKDF2_ITERATIONS = 120_000
_JWT_ALG = "HS256"


def ok(data, code=200):
    return {"statusCode": code, "headers": _CORS, "body": json.dumps(data, default=str)}


def fail(msg, code=400):
    return ok({"status": False, "message": msg}, code)


def require(data, *keys):
    for k in keys:
        if not data.get(k):
            raise ValueError(f"Missing required field: {k}")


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
    # `conn` is the shared, pooled connection from get_conn() (cached in
    # db._CONN_CACHE and reused across invocations) — intentionally NOT closed
    # here on a token miss, since the pool owns its lifecycle.
    return None
