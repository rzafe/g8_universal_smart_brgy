-- 017: log of resident-initiated account deletions.
-- Deletion is immediate (no admin approval): the resident picks a reason (plus
-- an optional free-text reason when "OTHERS" is chosen), the row is recorded
-- here, and app_users.status flips straight to 'DELETED'. The endpoint also
-- creates this table lazily (CREATE TABLE IF NOT EXISTS) so the feature works
-- before this migration is applied; running it here is the canonical schema.
CREATE TABLE IF NOT EXISTS app_delete_account (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  reason VARCHAR(100) NOT NULL,
  other_reason TEXT DEFAULT NULL,
  requested_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  KEY idx_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
