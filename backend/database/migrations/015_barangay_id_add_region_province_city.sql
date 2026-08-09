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
