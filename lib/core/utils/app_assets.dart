/// Centralized references to all bundled asset paths.
///
/// Use these constants instead of hard-coding asset strings so paths stay
/// consistent and refactors only happen in one place.
class AppAssets {
  AppAssets._();

  // Base directories
  static const String _logo = 'assets/logo';
  static const String _images = 'assets/images';
  static const String _icons = 'assets/icons';

  // Logo
  static const String appLogo = '$_logo/app_logo.png';

  // Images
  static const String bg1 = '$_images/bg1.png';
  static const String bg2 = '$_images/bg2.png';
  static const String targetCheck = '$_images/target_check.png';

  // Icons
  static const String sbRequestDetails = '$_icons/sb_request_details.png';
  static const String sbApplicantInfo = '$_icons/sb_applicant_info.png';
  static const String sbResidentialAddress = '$_icons/sb_residential_address.png';
  static const String sbReviewApplication = '$_icons/sb_review_application.png';
  static const String sbIdDetails = '$_icons/sb_id_details.png';
  static const String sbVerifyDocument = '$_icons/sb_verify_document.png';
  static const String successCheck = '$_icons/sp_check.png';
  static const String uploadFile = '$_icons/upload_file.png';
  static const String files = '$_icons/files.png';
  static const String pinMessage = '$_icons/pin_message.png';
  static const String applyBarangayId = '$_icons/apply_barangay_id.png';
  static const String rdBrgyCert = '$_icons/rd_brgy_cert.png';
  static const String rdBrgyClearance = '$_icons/rd_brgy_clearance.png';
  static const String rdCertIndigency = '$_icons/rd_cert_indigency.png';
  static const String rdCertResidency = '$_icons/rd_cert_residency.png';
  static const String signupAccount = '$_icons/signup_account.png';
  static const String signupAddress = '$_icons/signup_address.png';
  static const String signupPersonalInfo = '$_icons/signup_personal_info.png';
}
