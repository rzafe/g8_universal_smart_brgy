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
        self.fail_on = None        # raise from execute() when this substring is in the SQL

    def queue(self, value):
        self.results.append(value)
        return self

    def execute(self, sql, params=None):
        self.executed.append((sql, params))
        if self.fail_on and self.fail_on in sql:
            raise RuntimeError(f"simulated DB failure on: {self.fail_on}")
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
        self.rolled_back = False
        self.in_transaction = False
        self.closed = False

    def cursor(self, *args, **kwargs):
        return self._cursor

    def begin(self):
        self.in_transaction = True

    def commit(self):
        self.committed = True
        self.in_transaction = False

    def rollback(self):
        self.rolled_back = True
        self.in_transaction = False

    def ping(self, reconnect=True):
        return True

    def close(self):
        self.closed = True


@pytest.fixture
def cur():
    c = FakeCursor()
    FakeConn(c)  # wires c.connection so handlers can open transactions
    return c


@pytest.fixture
def conn(cur):
    return FakeConn(cur)
