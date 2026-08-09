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
    {"mpin": "1234", "first_name": "Henry", "last_name": "Cruz",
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
        cur.execute("SELECT id FROM app_users WHERE contact_number=%s", (u["contact_number"],))
        existing = cur.fetchone()
        if existing:
            cur.execute(
                "UPDATE app_users SET mpin_hash=%s, mpin_salt=%s WHERE id=%s",
                (hashed, salt, existing[0]),
            )
        else:
            cur.execute(
                "INSERT INTO app_users (mpin_hash, mpin_salt, first_name, last_name, "
                "email, contact_number, barangay, status) "
                "VALUES (%s,%s,%s,%s,%s,%s,%s,'ACTIVE')",
                (hashed, salt, u["first_name"], u["last_name"],
                 u["email"], u["contact_number"], u["barangay"]),
            )
        print(f"seeded user: {u['contact_number']} (MPIN {u['mpin']})")
    conn.close()


if __name__ == "__main__":
    main()
