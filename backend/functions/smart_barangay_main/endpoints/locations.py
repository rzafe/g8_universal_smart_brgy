from helpers.auth import ok

# Hierarchy of the flat PSGC-style `app_locations` table. Each entry is
# (column, [parent columns that must be supplied to drill into it]).
# Column names come ONLY from this fixed whitelist — never from request data —
# so interpolating them into SQL is safe from injection.
_LEVELS = [
    ("region", []),
    ("province", ["region"]),
    ("city_municipality", ["region", "province"]),
    ("barangay", ["region", "province", "city_municipality"]),
]


def get_locations(cur, data, files, ts):
    """Cascading lookup over `app_locations` for address dropdowns.

    The deepest level whose parent filters are all supplied is returned:
      (no filters)                         -> distinct regions
      region                               -> distinct provinces in it
      region + province                    -> distinct cities/municipalities
      region + province + city_municipality-> distinct barangays

    Response: {"status": True, "level": <column>, "items": [<name>, ...]}.
    """
    values = {
        "region": (data.get("region") or "").strip(),
        "province": (data.get("province") or "").strip(),
        "city_municipality": (data.get("city_municipality") or "").strip(),
    }

    # Walk down while every required parent for the next level is present.
    column, parents = _LEVELS[0]
    for col, reqs in _LEVELS:
        if all(values.get(r) for r in reqs):
            column, parents = col, reqs
        else:
            break

    conditions = [f"`{column}` IS NOT NULL", f"`{column}` <> ''"]
    params = []
    for parent in parents:
        conditions.append(f"`{parent}`=%s")
        params.append(values[parent])

    cur.execute(
        f"SELECT DISTINCT `{column}` AS name FROM app_locations "
        f"WHERE {' AND '.join(conditions)} ORDER BY `{column}` ASC",
        params,
    )
    items = [row["name"] for row in (cur.fetchall() or [])]

    return ok({"status": True, "level": column, "items": items})
