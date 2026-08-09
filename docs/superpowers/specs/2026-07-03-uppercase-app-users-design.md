# Uppercase User-Submitted Text on app_users Insert/Update — Design

## Problem

`app_users` accumulates user-submitted profile text via two write paths — `register.py`'s INSERT (sign-up) and `kyc.py`'s UPDATE (identity-verification re-collection) — neither of which uppercases values, unlike the 5 endpoints already converted in the prior `uppercase-on-insert` work. Extend the same normalization to this table, except `username`, `email`, `barangay`, `sitio_purok`, `street_address`.

## Scope

Both write paths are in scope, since they write overlapping profile columns on the same table:
- `register.py`: `submit`/INSERT into `app_users` (sign-up).
- `kyc.py`: `submit_kyc`/UPDATE of `app_users` (identity-verification re-collection). Leaving this out would let a later KYC submission reintroduce mixed-case values for fields already uppercased at registration.

`agree_terms` (a `"yes"`/`"no"` flag written by `register.py`) is explicitly NOT uppercased — it's an internal flag, not user-submitted free text, per user decision.

Exclusion set for both endpoints: `{"username", "email", "barangay", "sitio_purok", "street_address"}`. `username` and `sitio_purok` are not currently written by either endpoint's INSERT/UPDATE column list, so including them in the exclude set has no observable effect today — it simply matches the user's literal request and future-proofs against either column being added to a `_FIELDS` list later without re-deriving the exclusion set.

## Design

### `register.py`

Unlike the other 5 already-converted endpoints, `register.py` does not use a `_FIELDS`-list-over-`data` pattern — it extracts each field into an individually-named local variable, several with fallback keys (e.g. `municipality` reads `data.get("municipality") or data.get("city") or data.get("city_municipality")`). Restructuring the whole endpoint to match the other pattern isn't warranted; instead, `uppercase_except` is applied once, right after all extraction/fallback logic has resolved the local variables, over a small dict keyed by column name, then unpacked back into the same local variables:

```python
_FIELDS = ["first_name", "middle_name", "last_name", "suffix_name", "sex", "email",
           "contact_number", "region", "province", "municipality", "barangay", "street_address"]
_UPPERCASE_EXCLUDE = {"username", "email", "barangay", "sitio_purok", "street_address"}
```

Inserted after all the `first_name = ...`, `last_name = ...`, etc. extraction lines and before the duplicate-username `SELECT`/INSERT:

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

The unpacking order must exactly match `_FIELDS`' order. `mobile` (the local variable holding the digits-only contact number) is keyed as `"contact_number"` in `resolved` to match the column name `uppercase_except` expects, even though the local variable itself is named `mobile` — uppercasing a digits-only string is a no-op, so this only exists for consistency with the other endpoints' field lists, not because it changes behavior.

The rest of `register.py` (duplicate-check, `INSERT`, JWT issuance, response construction) is unchanged — it already reads from these same local variables.

### `kyc.py`

`submit_kyc` already has an off-the-shelf `_FIELDS`-style list (`_USER_FIELDS`) and builds its `UPDATE` values with `[data.get(c) or None for c in _USER_FIELDS]`. This becomes a one-line swap:

```python
_UPPERCASE_EXCLUDE = {"username", "email", "barangay", "sitio_purok", "street_address"}
...
user_values = uppercase_except(data, _USER_FIELDS, _UPPERCASE_EXCLUDE)
```

`_USER_FIELDS` is `["first_name", "middle_name", "last_name", "suffix_name", "sex", "civil_status", "date_of_birth", "email", "contact_number", "region", "province", "municipality", "barangay", "street_address"]` — `date_of_birth` and `civil_status` are included for consistency with the other already-converted endpoints (uppercasing a date string is a no-op; `civil_status` values like `"Single"` become `"SINGLE"`, matching the other tables' behavior).

### Tests

`test_endpoint_register.py` gets its existing `test_register_success_creates_user_and_autologs_in` test strengthened with uppercase assertions on the INSERT params, following the same style as the 5 already-converted endpoint tests (positive assertions for included fields, a negative assertion proving `email`/`barangay`/`street_address` retain original casing).

No test file exists yet for `kyc.py` (`submit_kyc`/`get_kyc` currently have zero unit test coverage). A new `test_endpoint_kyc.py` is added, following the existing `conftest.FakeCursor`/`FakeConn` conventions used elsewhere, covering: a successful `submit_kyc` call asserting the UPDATE's params include uppercased included fields and untouched excluded fields.

### Out of scope

- No change to any other `app_users` writer — `otp.py`'s `reset_mpin`/`change_mpin` only touch `mpin_hash`/`mpin_salt`/`updated_at`, no free text.
- No backfill of existing rows already in the database.
- No change to Flutter code or response shapes for either endpoint.
- `district` column exists on `app_users` but is not written by either endpoint today — not addressed here (matches existing dead-column status, unrelated to this feature).
