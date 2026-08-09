-- 016: resident-requested profile changes, held for barangay-admin review.
-- A resident submits {field_name, requested_value} rows via the app's Edit
-- Profile screen; nothing on app_users changes until an admin approves a row
-- (status PENDING -> APPROVED/REJECTED, optionally with admin_remarks).
-- Mirrors cebu_lgu's app_profile_update_requests. The endpoint also creates
-- this table lazily (CREATE TABLE IF NOT EXISTS) so the feature works before
-- this migration is applied; running it here is the canonical schema of record.
CREATE TABLE IF NOT EXISTS app_profile_update_requests (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  field_name VARCHAR(60) NOT NULL,
  current_value TEXT DEFAULT NULL,
  requested_value TEXT DEFAULT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
  admin_remarks TEXT DEFAULT NULL,
  requested_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  reviewed_at DATETIME DEFAULT NULL,
  KEY idx_user (user_id),
  KEY idx_user_status (user_id, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
