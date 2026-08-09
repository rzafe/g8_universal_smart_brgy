-- 012: KYC submissions (identity verification with face match scoring).
CREATE TABLE IF NOT EXISTS app_kyc (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT NOT NULL,
  gov_id_front LONGTEXT DEFAULT NULL,
  gov_id_back LONGTEXT DEFAULT NULL,
  gov_id_type VARCHAR(60) DEFAULT NULL,
  gov_id_number VARCHAR(80) DEFAULT NULL,
  applicant_2x2 LONGTEXT DEFAULT NULL,
  signature_image LONGTEXT DEFAULT NULL,
  face_picture LONGTEXT DEFAULT NULL,
  face_similarity_score DECIMAL(5,2) DEFAULT NULL,
  status ENUM('PENDING', 'VERIFIED', 'REJECTED') NOT NULL DEFAULT 'PENDING',
  remarks VARCHAR(500) DEFAULT NULL,
  submitted_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  verified_at DATETIME DEFAULT NULL,
  KEY idx_user_status (user_id, status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
