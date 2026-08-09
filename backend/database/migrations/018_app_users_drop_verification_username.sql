-- 018: drop the legacy `is_verified` and `username` columns from app_users
-- (idempotent + re-runnable). KYC/account verification is tracked by
-- `user_status` (NOT_VERIFIED/PENDING/VERIFIED/REJECTED), which made
-- `is_verified` redundant, and `username` was never a resident-chosen
-- username -- login/registration identify accounts by `contact_number`.
-- MySQL lacks `DROP COLUMN IF EXISTS`, so guard on information_schema and
-- build a no-op when a column is already gone (see 011 for the same pattern).
SET @sql := (
  SELECT IF(COUNT(*) = 0,
            'DO 0',
            'ALTER TABLE app_users DROP COLUMN `is_verified`')
  FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'app_users'
    AND COLUMN_NAME = 'is_verified'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

SET @sql := (
  SELECT IF(COUNT(*) = 0,
            'DO 0',
            'ALTER TABLE app_users DROP COLUMN `username`')
  FROM information_schema.COLUMNS
  WHERE TABLE_SCHEMA = DATABASE()
    AND TABLE_NAME = 'app_users'
    AND COLUMN_NAME = 'username'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
