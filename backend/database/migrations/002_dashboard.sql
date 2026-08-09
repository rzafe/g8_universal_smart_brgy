-- 002: dashboard updates feed + document catalog.
CREATE TABLE IF NOT EXISTS app_updates (
  id VARCHAR(40) PRIMARY KEY,
  title VARCHAR(200) DEFAULT '',
  body TEXT,
  image_url VARCHAR(500) DEFAULT NULL,
  posted_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO app_updates (id, title, body, status) VALUES
  ('u1', 'Community Clean-up Drive', 'Join us this Saturday.', 'ACTIVE'),
  ('u2', 'Free Medical Mission', 'Health center, 8AM-12PM.', 'ACTIVE'),
  ('u3', 'Barangay Assembly', 'Monthly assembly announcement.', 'ACTIVE')
ON DUPLICATE KEY UPDATE title = VALUES(title), body = VALUES(body);

CREATE TABLE IF NOT EXISTS app_documents_catalog (
  doc_key VARCHAR(60) PRIMARY KEY,
  label VARCHAR(120) NOT NULL,
  tint VARCHAR(20) NOT NULL,
  enabled TINYINT(1) NOT NULL DEFAULT 1,
  sort_order INT NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

INSERT INTO app_documents_catalog (doc_key, label, tint, sort_order) VALUES
  ('barangay_clearance', 'Barangay Clearance', 'peach', 1),
  ('certificate_of_residency', 'Certificate of Residency', 'blue', 2),
  ('certificate_of_indigency', 'Certificate of Indigency', 'pink', 3),
  ('barangay_certification', 'Barangay Certification', 'green', 4)
ON DUPLICATE KEY UPDATE label = VALUES(label), tint = VALUES(tint), sort_order = VALUES(sort_order);
