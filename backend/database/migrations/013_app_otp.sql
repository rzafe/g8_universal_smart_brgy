-- 013: OTP verification for sign-up — codes, per-recipient daily caps, SMS log.
-- Mirrors the cebu_lgu OTP flow (app_otp / app_otp_count / sms_outbox), adapted
-- to this DB. OTPs are keyed by recipient (`sender_number`): the normalized
-- mobile number for SMS, the lowercased email for the Email channel.

CREATE TABLE IF NOT EXISTS app_otp (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  otp_code VARCHAR(6) NOT NULL,
  sender_number VARCHAR(100) NOT NULL,
  date_created DATETIME DEFAULT CURRENT_TIMESTAMP,
  expiration_date DATETIME NOT NULL,
  KEY idx_lookup (sender_number, otp_code, expiration_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Per-recipient daily send counter (one row per recipient per day). Enforces the
-- "max N OTPs / day" guard so the endpoint can't be used to spam SMS.
CREATE TABLE IF NOT EXISTS app_otp_count (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  mobile_number VARCHAR(100) NOT NULL,
  date_created DATE DEFAULT NULL,
  count INT NOT NULL DEFAULT 0,
  UNIQUE KEY uq_recipient_day (mobile_number, date_created)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Audit log of every SMS handed to the provider (used by OTP + ad-hoc sends).
CREATE TABLE IF NOT EXISTS sms_outbox (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  mobilenum VARCHAR(20) DEFAULT NULL,
  originator VARCHAR(100) DEFAULT NULL,
  message TEXT,
  provider_code INT DEFAULT NULL,
  provider_status VARCHAR(20) DEFAULT NULL,
  transid VARCHAR(100) DEFAULT NULL,
  provider_response_json JSON DEFAULT NULL,
  date_created DATETIME DEFAULT CURRENT_TIMESTAMP,
  KEY idx_mobile (mobilenum)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
