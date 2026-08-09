def test_fake_cursor_queue(cur):
    cur.queue({"id": 1})
    assert cur.fetchone() == {"id": 1}
    assert cur.fetchone() is None
    cur.execute("SELECT 1", (5,))
    assert cur.executed[-1] == ("SELECT 1", (5,))
