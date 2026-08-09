-- 006: add resident profile columns to app_users (idempotent + re-runnable).
-- MySQL lacks `ADD COLUMN IF NOT EXISTS`, so build a single ALTER containing
-- only the columns that are still missing (or a no-op when all already exist).
SET @sql := (
  SELECT IF(GROUP_CONCAT(clause SEPARATOR ', ') IS NULL,
            'DO 0',
            CONCAT('ALTER TABLE app_users ', GROUP_CONCAT(clause SEPARATOR ', ')))
  FROM (
    SELECT 'ADD COLUMN `suffix_name` VARCHAR(50) DEFAULT NULL'     AS clause, 'suffix_name'    AS col
    UNION ALL SELECT 'ADD COLUMN `region` VARCHAR(120) DEFAULT NULL',         'region'
    UNION ALL SELECT 'ADD COLUMN `province` VARCHAR(120) DEFAULT NULL',       'province'
    UNION ALL SELECT 'ADD COLUMN `district` VARCHAR(50) DEFAULT NULL',        'district'
    UNION ALL SELECT 'ADD COLUMN `municipality` VARCHAR(120) DEFAULT NULL',   'municipality'
    UNION ALL SELECT 'ADD COLUMN `place_of_birth` VARCHAR(150) DEFAULT NULL', 'place_of_birth'
    UNION ALL SELECT 'ADD COLUMN `agree_terms` VARCHAR(10) DEFAULT NULL',     'agree_terms'
    UNION ALL SELECT 'ADD COLUMN `user_status` VARCHAR(50) DEFAULT NULL',     'user_status'
  ) wanted
  WHERE NOT EXISTS (
    SELECT 1 FROM information_schema.COLUMNS c
    WHERE c.TABLE_SCHEMA = DATABASE()
      AND c.TABLE_NAME = 'app_users'
      AND c.COLUMN_NAME = wanted.col
  )
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
