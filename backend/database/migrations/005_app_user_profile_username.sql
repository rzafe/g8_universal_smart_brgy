-- 005: add `username` column to app_user_profile (idempotent + re-runnable).
-- MySQL has no `ADD COLUMN IF NOT EXISTS`, and the runner re-applies every
-- migration on each invocation, so guard on information_schema before altering.
SET @tbl := (SELECT COUNT(*) FROM information_schema.TABLES
             WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'app_user_profile');
SET @col := (SELECT COUNT(*) FROM information_schema.COLUMNS
             WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'app_user_profile'
               AND COLUMN_NAME = 'username');
SET @ddl := IF(@tbl = 1 AND @col = 0,
  'ALTER TABLE app_user_profile ADD COLUMN `username` VARCHAR(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL AFTER `user_profile_id`',
  'DO 0');
PREPARE stmt FROM @ddl;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
