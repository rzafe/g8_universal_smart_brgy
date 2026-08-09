-- 001: app operations table (app token gate), users, refresh tokens.
CREATE TABLE IF NOT EXISTS app_user_operations_tbl (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  value_type VARCHAR(50) NOT NULL,
  value VARCHAR(255) NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_type_value (value_type, value)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- App token gate: app sends '1234567890123smart_barangay_app_token'; check_token
-- compares token[13:] == 'smart_barangay_app_token'.
INSERT INTO app_user_operations_tbl (value_type, value)
VALUES ('token', 'smart_barangay_app_token')
ON DUPLICATE KEY UPDATE value = VALUES(value);

CREATE TABLE IF NOT EXISTS app_users (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(100) NOT NULL UNIQUE,
  mpin_hash VARCHAR(255) NOT NULL,
  mpin_salt VARCHAR(64) NOT NULL,
  first_name VARCHAR(100) DEFAULT '',
  middle_name VARCHAR(100) DEFAULT '',
  last_name VARCHAR(100) DEFAULT '',
  sex VARCHAR(10) DEFAULT NULL,
  civil_status VARCHAR(20) DEFAULT NULL,
  date_of_birth DATE DEFAULT NULL,
  email VARCHAR(150) DEFAULT '',
  contact_number VARCHAR(30) DEFAULT '',
  street_address VARCHAR(255) DEFAULT '',
  sitio_purok VARCHAR(100) DEFAULT '',
  barangay VARCHAR(120) DEFAULT '',
  suffix_name VARCHAR(50) DEFAULT NULL,
  region VARCHAR(120) DEFAULT NULL,
  province VARCHAR(120) DEFAULT NULL,
  district VARCHAR(50) DEFAULT NULL,
  municipality VARCHAR(120) DEFAULT NULL,
  place_of_birth VARCHAR(150) DEFAULT NULL,
  agree_terms VARCHAR(10) DEFAULT NULL,
  user_status VARCHAR(50) DEFAULT NULL,
  is_verified TINYINT(1) NOT NULL DEFAULT 0,
  registration_id VARCHAR(255) DEFAULT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS app_refresh_tokens (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  token VARCHAR(255) NOT NULL UNIQUE,
  expires_at DATETIME NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  KEY idx_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
