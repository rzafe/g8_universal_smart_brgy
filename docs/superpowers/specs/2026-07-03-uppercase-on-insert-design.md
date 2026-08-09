# Uppercase User-Submitted Text on Insert — Design

## Problem

`app_document_requests` and `app_barangay_id_applications` currently insert user-submitted text fields exactly as typed (mixed case). The barangay wants these fields stored in uppercase for consistency with printed certificate/ID conventions, except for a few fields that should preserve original casing (email, barangay, street address, and — for the barangay ID table — sitio/purok and the uploaded-file URL columns).

## Scope

Uppercasing applies only to user-submitted text fields — each endpoint's existing `_FIELDS` list. System-controlled columns (`id`, `application_number`, `user_id`, `document_type`, `status`, `created_at`) and, for `app_barangay_id_applications`, the 4 uploaded-file URL columns (`applicant_photo_url`, `government_id_url`, `proof_of_residency_url`, `birth_certificate_url`) are untouched — they are either fixed constants, non-text, or not part of `_FIELDS` in the first place.

## Design

### Shared helper

Add to `backend/functions/smart_barangay_main/helpers/db.py`:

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

This replaces the `[data.get(f) or None for f in _FIELDS]` list-comprehension pattern used identically across all 5 affected endpoint files, matching the shared-helper pattern already used in this codebase (`generate_number_id`, `serialize_row`, `transaction`).

### Endpoint changes

Each of the 5 files adds a module-level `_UPPERCASE_EXCLUDE` set and swaps the values-construction line to call `uppercase_except`:

| File | Table | `_UPPERCASE_EXCLUDE` |
|---|---|---|
| `endpoints/clearance.py` | `app_document_requests` | `{"email", "barangay", "street_address"}` |
| `endpoints/certificate_indigency.py` | `app_document_requests` | `{"email", "barangay", "street_address"}` |
| `endpoints/certificate_residency.py` | `app_document_requests` | `{"email", "barangay", "street_address"}` |
| `endpoints/certificate_barangay.py` | `app_document_requests` | `{"email", "barangay", "street_address"}` |
| `endpoints/barangay_id.py` | `app_barangay_id_applications` | `{"email", "barangay", "street_address", "sitio_purok"}` |

In `barangay_id.py`, the file-upload URL columns (`applicant_photo_url` etc.) are built from a separate `_FILE_COLUMNS` list, not `_FIELDS`, so they're excluded from uppercasing by construction — no explicit exclusion entry needed for them.

Example (`clearance.py`), values construction changes from:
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

### Stale migration fix (unrelated pre-existing gap, folded in since we're touching `app_barangay_id_applications`)

`backend/database/migrations/004_barangay_id_applications.sql` is missing `region`, `province`, `city` columns that already exist in the live/authoritative schema (per `backend/database/smart_barangay_360_db.sql` and the `barangay_id.py` endpoint's `_FIELDS` list, which already reads/writes them). Rather than editing the already-applied migration file (unsafe — some environments may have already run it as-is), add a new corrective migration `backend/database/migrations/015_barangay_id_add_region_province_city.sql`:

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

No change needed to `smart_barangay_360_db.sql` — it already has these columns.

### Tests

Each of the 5 test files gets its `_valid_fields()` submit test strengthened to assert: (a) included fields land uppercased in the INSERT params, (b) excluded fields (email, barangay, street_address, and for barangay_id also sitio_purok) retain their original casing. A new small unit test for `uppercase_except` itself is added alongside the existing `helpers/db.py` tests (`test_db_helpers.py`), covering: normal uppercasing, an excluded field staying as-is, and a `None`/empty value passing through as `None` rather than raising.

### Out of scope

- No change to Flutter code — this is purely a server-side storage normalization; the app still submits whatever casing the user typed.
- No change to `list_*` endpoints — they return whatever is stored, which will simply already be uppercase for new rows going forward. Existing rows already in the database are not backfilled/retroactively uppercased (not requested).
