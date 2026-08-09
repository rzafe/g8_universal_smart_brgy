-- 011: drop the legacy free-text `address` column from app_users (idempotent +
-- re-runnable). The structured address columns (region/province/district/
-- municipality/barangay/sitio_purok/street_address) supersede it.
-- MySQL lacks `DROP COLUMN IF EXISTS`, so guard on information_schema and build
-- a no-op when the column is already gone (see 006 for the same pattern).
SET @sql := (
  SELECT IF(COUNT(*) = 0,
            'DO 0',
            'ALTER TABLE app_users DROP COLUMN `address`')
  FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'app_users'
    AND COLUMN_NAME = 'address'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
