-- 014: merge app_certificate_barangay / app_certificate_indigency /
-- app_certificate_residency / app_clearance_requests into one table.
-- The four tables were byte-for-byte identical in schema; document_type
-- is the only thing that distinguishes rows now.
CREATE TABLE IF NOT EXISTS app_document_requests (
  id BIGINT AUTO_INCREMENT PRIMARY KEY,
  application_number VARCHAR(40) NOT NULL UNIQUE,
  user_id BIGINT NOT NULL,
  document_type VARCHAR(20) NOT NULL,
  requester_type VARCHAR(60) DEFAULT NULL,
  purpose VARCHAR(120) DEFAULT NULL,
  years_of_residency VARCHAR(20) DEFAULT NULL,
  relationship VARCHAR(40) DEFAULT NULL,
  first_name VARCHAR(100) DEFAULT '',
  middle_name VARCHAR(100) DEFAULT '',
  last_name VARCHAR(100) DEFAULT '',
  sex VARCHAR(10) DEFAULT NULL,
  civil_status VARCHAR(20) DEFAULT NULL,
  date_of_birth DATE DEFAULT NULL,
  place_of_birth VARCHAR(150) DEFAULT '',
  email VARCHAR(150) DEFAULT '',
  contact_number VARCHAR(30) DEFAULT '',
  region VARCHAR(80) DEFAULT NULL,
  province VARCHAR(80) DEFAULT NULL,
  district VARCHAR(80) DEFAULT NULL,
  city VARCHAR(120) DEFAULT NULL,
  barangay VARCHAR(120) DEFAULT NULL,
  street_address VARCHAR(255) DEFAULT '',
  status VARCHAR(20) NOT NULL DEFAULT 'PENDING',
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  KEY idx_user_status (user_id, status),
  KEY idx_user_type (user_id, document_type)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO app_document_requests
  (application_number, user_id, document_type, requester_type, purpose,
   years_of_residency, relationship, first_name, middle_name, last_name,
   sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
   region, province, district, city, barangay, street_address, status, created_at)
SELECT
  application_number, user_id, 'CLEARANCE', requester_type, purpose,
  years_of_residency, relationship, first_name, middle_name, last_name,
  sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
  region, province, district, city, barangay, street_address, status, created_at
FROM app_clearance_requests;

INSERT INTO app_document_requests
  (application_number, user_id, document_type, requester_type, purpose,
   years_of_residency, relationship, first_name, middle_name, last_name,
   sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
   region, province, district, city, barangay, street_address, status, created_at)
SELECT
  application_number, user_id, 'INDIGENCY', requester_type, purpose,
  years_of_residency, relationship, first_name, middle_name, last_name,
  sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
  region, province, district, city, barangay, street_address, status, created_at
FROM app_certificate_indigency;

INSERT INTO app_document_requests
  (application_number, user_id, document_type, requester_type, purpose,
   years_of_residency, relationship, first_name, middle_name, last_name,
   sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
   region, province, district, city, barangay, street_address, status, created_at)
SELECT
  application_number, user_id, 'RESIDENCY', requester_type, purpose,
  years_of_residency, relationship, first_name, middle_name, last_name,
  sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
  region, province, district, city, barangay, street_address, status, created_at
FROM app_certificate_residency;

INSERT INTO app_document_requests
  (application_number, user_id, document_type, requester_type, purpose,
   years_of_residency, relationship, first_name, middle_name, last_name,
   sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
   region, province, district, city, barangay, street_address, status, created_at)
SELECT
  application_number, user_id, 'BARANGAY_CERT', requester_type, purpose,
  years_of_residency, relationship, first_name, middle_name, last_name,
  sex, civil_status, date_of_birth, place_of_birth, email, contact_number,
  region, province, district, city, barangay, street_address, status, created_at
FROM app_certificate_barangay;

DROP TABLE app_clearance_requests;
DROP TABLE app_certificate_indigency;
DROP TABLE app_certificate_residency;
DROP TABLE app_certificate_barangay;
