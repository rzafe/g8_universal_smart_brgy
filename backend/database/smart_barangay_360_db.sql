-- phpMyAdmin SQL Dump
-- version 5.1.1deb5ubuntu1
-- https://www.phpmyadmin.net/
--
-- Host: dev-rds.c18y82cw62ll.ap-southeast-1.rds.amazonaws.com:3306
-- Generation Time: Jul 04, 2026 at 08:20 AM
-- Server version: 8.4.7
-- PHP Version: 8.1.2-1ubuntu2.24

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `smart_barangay_360_db`
--

-- --------------------------------------------------------

--
-- Table structure for table `app_barangay_id_applications`
--

CREATE TABLE `app_barangay_id_applications` (
  `id` bigint NOT NULL,
  `application_number` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` bigint NOT NULL,
  `first_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `middle_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `last_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `sex` varchar(10) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `civil_status` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_of_birth` date DEFAULT NULL,
  `place_of_birth` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `nationality` varchar(80) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `email` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `contact_number` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `street_address` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `sitio_purok` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `region` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `province` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `city` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `barangay` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `years_of_residency` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `occupation` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `blood_type` varchar(8) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `emergency_contact_name` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `emergency_contact_number` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `emergency_relationship` varchar(40) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `applicant_photo_url` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `government_id_url` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `proof_of_residency_url` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `birth_certificate_url` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'PENDING',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_card_request`
--

CREATE TABLE `app_card_request` (
  `id` bigint NOT NULL,
  `user_profile_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `date_requested` datetime DEFAULT NULL,
  `date_approved` datetime DEFAULT NULL,
  `date_declined` datetime DEFAULT NULL,
  `verify_photo` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `status` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_document_requests`
--

CREATE TABLE `app_document_requests` (
  `id` bigint NOT NULL,
  `application_number` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_id` bigint NOT NULL,
  `document_type` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `requester_type` varchar(60) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `purpose` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `years_of_residency` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `relationship` varchar(40) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `first_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `middle_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `last_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `sex` varchar(10) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `civil_status` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_of_birth` date DEFAULT NULL,
  `place_of_birth` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `email` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `contact_number` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `region` varchar(80) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `province` varchar(80) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `district` varchar(80) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `city` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `barangay` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `street_address` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'PENDING',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_kyc`
--

CREATE TABLE `app_kyc` (
  `id` bigint NOT NULL,
  `user_id` bigint NOT NULL,
  `gov_id_front` longtext COLLATE utf8mb4_unicode_ci,
  `gov_id_back` longtext COLLATE utf8mb4_unicode_ci,
  `gov_id_type` varchar(60) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `gov_id_number` varchar(80) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `applicant_2x2` longtext COLLATE utf8mb4_unicode_ci,
  `signature_image` longtext COLLATE utf8mb4_unicode_ci,
  `face_picture` longtext COLLATE utf8mb4_unicode_ci,
  `face_similarity_score` decimal(5,2) DEFAULT NULL,
  `status` enum('PENDING','VERIFIED','REJECTED') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'PENDING',
  `remarks` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `submitted_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `verified_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_locations`
--

CREATE TABLE `app_locations` (
  `id` int NOT NULL,
  `region` varchar(80) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `province` varchar(80) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `city_municipality` varchar(80) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `barangay` varchar(80) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_otp`
--

CREATE TABLE `app_otp` (
  `id` int NOT NULL,
  `otp_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `sender_number` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `date_created` varchar(90) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `expiration_date` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_otp_count`
--

CREATE TABLE `app_otp_count` (
  `id` int NOT NULL,
  `mobile_number` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `date_created` date DEFAULT NULL,
  `count` int NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_otp_email_tbl`
--

CREATE TABLE `app_otp_email_tbl` (
  `id` int NOT NULL,
  `otp_code` varchar(6) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `date_created` varchar(90) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `expiration_date` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_profile_update_requests`
--

CREATE TABLE `app_profile_update_requests` (
  `id` bigint NOT NULL,
  `user_id` bigint NOT NULL,
  `field_name` varchar(60) COLLATE utf8mb4_unicode_ci NOT NULL,
  `current_value` text COLLATE utf8mb4_unicode_ci,
  `requested_value` text COLLATE utf8mb4_unicode_ci,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'PENDING',
  `admin_remarks` text COLLATE utf8mb4_unicode_ci,
  `requested_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `reviewed_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_refresh_tokens`
--

CREATE TABLE `app_refresh_tokens` (
  `id` bigint NOT NULL,
  `user_id` bigint NOT NULL,
  `token` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `expires_at` datetime NOT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_sms_tbl`
--

CREATE TABLE `app_sms_tbl` (
  `id` bigint NOT NULL,
  `recepient_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `recepient_email` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `message_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `user_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `user` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `account` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `recipient` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `message` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `sender_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `network` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `type` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `staff_id` int DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_transaction_history`
--

CREATE TABLE `app_transaction_history` (
  `id` bigint NOT NULL,
  `user_id` bigint NOT NULL,
  `application_number` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `service_type` varchar(60) COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'PENDING',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_users`
--

CREATE TABLE `app_users` (
  `id` bigint NOT NULL,
  `user_status` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `mpin_hash` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `mpin_salt` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `first_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `middle_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `last_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `suffix_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `sex` varchar(10) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `civil_status` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_of_birth` date DEFAULT NULL,
  `email` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `contact_number` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `place_of_birth` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `registration_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `region` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `province` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `district` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `municipality` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `barangay` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `sitio_purok` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `street_address` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT '',
  `agree_terms` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'ACTIVE',
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP,
  `updated_at` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_user_operations_tbl`
--

CREATE TABLE `app_user_operations_tbl` (
  `id` bigint NOT NULL,
  `value_type` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `value` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `sms_outbox`
--

CREATE TABLE `sms_outbox` (
  `id` bigint NOT NULL,
  `mobilenum` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `originator` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `message` text COLLATE utf8mb4_unicode_ci,
  `provider_code` int DEFAULT NULL,
  `provider_status` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `transid` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `provider_response_json` json DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `app_barangay_id_applications`
--
ALTER TABLE `app_barangay_id_applications`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `application_number` (`application_number`),
  ADD KEY `idx_user_status` (`user_id`,`status`);

--
-- Indexes for table `app_card_request`
--
ALTER TABLE `app_card_request`
  ADD PRIMARY KEY (`id`),
  ADD KEY `app_card_request_user_profile_id_837918f0_fk_app_user_` (`user_profile_id`);

--
-- Indexes for table `app_document_requests`
--
ALTER TABLE `app_document_requests`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `application_number` (`application_number`),
  ADD KEY `idx_user_status` (`user_id`,`status`),
  ADD KEY `idx_user_type` (`user_id`,`document_type`);

--
-- Indexes for table `app_kyc`
--
ALTER TABLE `app_kyc`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_user_status` (`user_id`,`status`);

--
-- Indexes for table `app_locations`
--
ALTER TABLE `app_locations`
  ADD PRIMARY KEY (`id`),
  ADD KEY `app_locatio_region_262f9b_idx` (`region`),
  ADD KEY `app_locatio_provinc_fe0190_idx` (`province`),
  ADD KEY `app_locatio_city_mu_7d2a71_idx` (`city_municipality`);

--
-- Indexes for table `app_otp`
--
ALTER TABLE `app_otp`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `app_otp_count`
--
ALTER TABLE `app_otp_count`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `app_otp_email_tbl`
--
ALTER TABLE `app_otp_email_tbl`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `app_profile_update_requests`
--
ALTER TABLE `app_profile_update_requests`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_user` (`user_id`),
  ADD KEY `idx_user_status` (`user_id`,`status`);

--
-- Indexes for table `app_refresh_tokens`
--
ALTER TABLE `app_refresh_tokens`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `token` (`token`),
  ADD KEY `idx_user` (`user_id`);

--
-- Indexes for table `app_sms_tbl`
--
ALTER TABLE `app_sms_tbl`
  ADD PRIMARY KEY (`id`),
  ADD KEY `app_sms_tbl_staff_id_ceb31f4a_fk_auth_user_id` (`staff_id`);

--
-- Indexes for table `app_transaction_history`
--
ALTER TABLE `app_transaction_history`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `application_number` (`application_number`),
  ADD KEY `idx_user_status` (`user_id`,`status`);

--
-- Indexes for table `app_users`
--
ALTER TABLE `app_users`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `app_user_operations_tbl`
--
ALTER TABLE `app_user_operations_tbl`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_type_value` (`value_type`,`value`);

--
-- Indexes for table `sms_outbox`
--
ALTER TABLE `sms_outbox`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_mobile` (`mobilenum`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `app_barangay_id_applications`
--
ALTER TABLE `app_barangay_id_applications`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_card_request`
--
ALTER TABLE `app_card_request`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_document_requests`
--
ALTER TABLE `app_document_requests`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_kyc`
--
ALTER TABLE `app_kyc`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_locations`
--
ALTER TABLE `app_locations`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_otp`
--
ALTER TABLE `app_otp`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_otp_count`
--
ALTER TABLE `app_otp_count`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_otp_email_tbl`
--
ALTER TABLE `app_otp_email_tbl`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_profile_update_requests`
--
ALTER TABLE `app_profile_update_requests`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_refresh_tokens`
--
ALTER TABLE `app_refresh_tokens`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_sms_tbl`
--
ALTER TABLE `app_sms_tbl`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_transaction_history`
--
ALTER TABLE `app_transaction_history`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_users`
--
ALTER TABLE `app_users`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_user_operations_tbl`
--
ALTER TABLE `app_user_operations_tbl`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `sms_outbox`
--
ALTER TABLE `sms_outbox`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
