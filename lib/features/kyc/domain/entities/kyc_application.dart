import 'package:equatable/equatable.dart';

/// A picked KYC image — local file path + display name.
class KycDoc extends Equatable {
  final String path;
  final String name;

  const KycDoc({required this.path, required this.name});

  @override
  List<Object?> get props => [path, name];
}

/// Identifies one of the KYC image slots captured by this UI: the Gov ID front
/// (required), the Gov ID back (optional), and the live face selfie (required).
enum KycDocSlot { govIdFront, govIdBack, facePicture }

/// Immutable draft of a KYC verification, accumulated across the 3-step wizard.
/// Steps 1 & 2 update the resident's app_users profile; Step 3 is inserted into
/// app_kyc. Empty strings / null mean "not yet provided".
class KycApplication extends Equatable {
  // Step 1 — Personal Information (-> app_users)
  final String firstName;
  final String middleName;
  final String lastName;
  final String? suffix;
  final String? sex;
  final String? civilStatus;
  final DateTime? dateOfBirth;
  final String mobileNumber;
  final String email;

  // Step 2 — Address (-> app_users). `region` is prefilled from the profile and
  // not shown; it seeds the province cascade.
  final String? region;
  final String? province;
  final String? municipality;
  final String? barangay;
  final String residenceNumber;

  // Step 3 — Account Information (-> app_kyc)
  final String? govIdType;
  final String govIdNumber;
  final KycDoc? govIdFront;
  final KycDoc? govIdBack;
  final KycDoc? facePicture;

  const KycApplication({
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
    this.suffix,
    this.sex,
    this.civilStatus,
    this.dateOfBirth,
    this.mobileNumber = '',
    this.email = '',
    this.region,
    this.province,
    this.municipality,
    this.barangay,
    this.residenceNumber = '',
    this.govIdType,
    this.govIdNumber = '',
    this.govIdFront,
    this.govIdBack,
    this.facePicture,
  });

  /// Both required Step 3 images present (Gov ID front + live face selfie).
  /// The Gov ID back is optional.
  bool get documentsComplete => govIdFront != null && facePicture != null;

  KycApplication copyWith({
    String? firstName,
    String? middleName,
    String? lastName,
    String? suffix,
    String? sex,
    String? civilStatus,
    DateTime? dateOfBirth,
    String? mobileNumber,
    String? email,
    String? region,
    String? province,
    String? municipality,
    String? barangay,
    String? residenceNumber,
    String? govIdType,
    String? govIdNumber,
    KycDoc? govIdFront,
    KycDoc? govIdBack,
    KycDoc? facePicture,
  }) {
    return KycApplication(
      firstName: firstName ?? this.firstName,
      middleName: middleName ?? this.middleName,
      lastName: lastName ?? this.lastName,
      suffix: suffix ?? this.suffix,
      sex: sex ?? this.sex,
      civilStatus: civilStatus ?? this.civilStatus,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      email: email ?? this.email,
      region: region ?? this.region,
      province: province ?? this.province,
      municipality: municipality ?? this.municipality,
      barangay: barangay ?? this.barangay,
      residenceNumber: residenceNumber ?? this.residenceNumber,
      govIdType: govIdType ?? this.govIdType,
      govIdNumber: govIdNumber ?? this.govIdNumber,
      govIdFront: govIdFront ?? this.govIdFront,
      govIdBack: govIdBack ?? this.govIdBack,
      facePicture: facePicture ?? this.facePicture,
    );
  }

  /// Variant of [copyWith] that can clear an image (set it back to null), which
  /// the standard `??`-based copyWith cannot express.
  KycApplication clearDoc(KycDocSlot slot) {
    return KycApplication(
      firstName: firstName,
      middleName: middleName,
      lastName: lastName,
      suffix: suffix,
      sex: sex,
      civilStatus: civilStatus,
      dateOfBirth: dateOfBirth,
      mobileNumber: mobileNumber,
      email: email,
      region: region,
      province: province,
      municipality: municipality,
      barangay: barangay,
      residenceNumber: residenceNumber,
      govIdType: govIdType,
      govIdNumber: govIdNumber,
      govIdFront: slot == KycDocSlot.govIdFront ? null : govIdFront,
      govIdBack: slot == KycDocSlot.govIdBack ? null : govIdBack,
      facePicture: slot == KycDocSlot.facePicture ? null : facePicture,
    );
  }

  /// Address levels can't be nulled via copyWith (its `?? this` keeps the old
  /// value), so cascade resets rebuild the address slice explicitly.
  KycApplication withAddress({
    String? region,
    String? province,
    String? municipality,
    String? barangay,
  }) {
    return KycApplication(
      firstName: firstName,
      middleName: middleName,
      lastName: lastName,
      suffix: suffix,
      sex: sex,
      civilStatus: civilStatus,
      dateOfBirth: dateOfBirth,
      mobileNumber: mobileNumber,
      email: email,
      region: region,
      province: province,
      municipality: municipality,
      barangay: barangay,
      residenceNumber: residenceNumber,
      govIdType: govIdType,
      govIdNumber: govIdNumber,
      govIdFront: govIdFront,
      govIdBack: govIdBack,
      facePicture: facePicture,
    );
  }

  @override
  List<Object?> get props => [
        firstName,
        middleName,
        lastName,
        suffix,
        sex,
        civilStatus,
        dateOfBirth,
        mobileNumber,
        email,
        region,
        province,
        municipality,
        barangay,
        residenceNumber,
        govIdType,
        govIdNumber,
        govIdFront,
        govIdBack,
        facePicture,
      ];
}

/// Result of a successful KYC submission, shown on the success screen.
class KycResult extends Equatable {
  final DateTime submissionDate;

  const KycResult({required this.submissionDate});

  @override
  List<Object?> get props => [submissionDate];
}
