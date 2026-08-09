import 'package:equatable/equatable.dart';

/// Sentinel for [BarangayIdApplication.copyWithAddress]: distinguishes "argument
/// omitted" (keep current value) from an explicit `null` (clear the field).
const Object _unset = Object();

/// A picked verification document — local file path + display name.
class UploadedDoc extends Equatable {
  final String path;
  final String name;

  const UploadedDoc({required this.path, required this.name});

  @override
  List<Object?> get props => [path, name];
}

/// Immutable draft of a Barangay ID application, accumulated across the
/// 5-step wizard. Empty strings / null mean "not yet provided".
class BarangayIdApplication extends Equatable {
  // Step 1 — Applicant Information
  final String firstName;
  final String middleName;
  final String lastName;
  final String? sex;
  final String? civilStatus;
  final DateTime? dateOfBirth;
  final String placeOfBirth;
  final String nationality;
  final String email;
  final String contactNumber;

  // Step 2 — Residential Address
  final String? region;
  final String? province;
  final String? city;
  final String? barangay;
  final String sitioPurok;
  final String streetAddress;
  final String yearsOfResidency;

  // Step 3 — Identification Details
  final String occupation;
  final String? bloodType;
  final String emergencyContactName;
  final String emergencyContactNumber;
  final String? emergencyRelationship;

  // Step 4 — Verification Documents
  final UploadedDoc? applicantPhoto;
  final UploadedDoc? governmentId;
  final UploadedDoc? proofOfResidency;
  final UploadedDoc? birthCertificate;

  const BarangayIdApplication({
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
    this.sex,
    this.civilStatus,
    this.dateOfBirth,
    this.placeOfBirth = '',
    this.nationality = '',
    this.email = '',
    this.contactNumber = '',
    this.region,
    this.province,
    this.city,
    this.barangay,
    this.sitioPurok = '',
    this.streetAddress = '',
    this.yearsOfResidency = '',
    this.occupation = '',
    this.bloodType,
    this.emergencyContactName = '',
    this.emergencyContactNumber = '',
    this.emergencyRelationship,
    this.applicantPhoto,
    this.governmentId,
    this.proofOfResidency,
    this.birthCertificate,
  });

  /// Both required documents present.
  bool get requiredDocsComplete =>
      applicantPhoto != null && governmentId != null;

  BarangayIdApplication copyWith({
    String? firstName,
    String? middleName,
    String? lastName,
    String? sex,
    String? civilStatus,
    DateTime? dateOfBirth,
    String? placeOfBirth,
    String? nationality,
    String? email,
    String? contactNumber,
    String? region,
    String? province,
    String? city,
    String? barangay,
    String? sitioPurok,
    String? streetAddress,
    String? yearsOfResidency,
    String? occupation,
    String? bloodType,
    String? emergencyContactName,
    String? emergencyContactNumber,
    String? emergencyRelationship,
    UploadedDoc? applicantPhoto,
    UploadedDoc? governmentId,
    UploadedDoc? proofOfResidency,
    UploadedDoc? birthCertificate,
  }) {
    return BarangayIdApplication(
      firstName: firstName ?? this.firstName,
      middleName: middleName ?? this.middleName,
      lastName: lastName ?? this.lastName,
      sex: sex ?? this.sex,
      civilStatus: civilStatus ?? this.civilStatus,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      placeOfBirth: placeOfBirth ?? this.placeOfBirth,
      nationality: nationality ?? this.nationality,
      email: email ?? this.email,
      contactNumber: contactNumber ?? this.contactNumber,
      region: region ?? this.region,
      province: province ?? this.province,
      city: city ?? this.city,
      barangay: barangay ?? this.barangay,
      sitioPurok: sitioPurok ?? this.sitioPurok,
      streetAddress: streetAddress ?? this.streetAddress,
      yearsOfResidency: yearsOfResidency ?? this.yearsOfResidency,
      occupation: occupation ?? this.occupation,
      bloodType: bloodType ?? this.bloodType,
      emergencyContactName: emergencyContactName ?? this.emergencyContactName,
      emergencyContactNumber:
          emergencyContactNumber ?? this.emergencyContactNumber,
      emergencyRelationship:
          emergencyRelationship ?? this.emergencyRelationship,
      applicantPhoto: applicantPhoto ?? this.applicantPhoto,
      governmentId: governmentId ?? this.governmentId,
      proofOfResidency: proofOfResidency ?? this.proofOfResidency,
      birthCertificate: birthCertificate ?? this.birthCertificate,
    );
  }

  /// Variant of [copyWith] that can clear a document (set it back to null),
  /// which the standard `??`-based copyWith cannot express.
  BarangayIdApplication clearDoc(BarangayIdDocSlot slot) {
    return BarangayIdApplication(
      firstName: firstName,
      middleName: middleName,
      lastName: lastName,
      sex: sex,
      civilStatus: civilStatus,
      dateOfBirth: dateOfBirth,
      placeOfBirth: placeOfBirth,
      nationality: nationality,
      email: email,
      contactNumber: contactNumber,
      region: region,
      province: province,
      city: city,
      barangay: barangay,
      sitioPurok: sitioPurok,
      streetAddress: streetAddress,
      yearsOfResidency: yearsOfResidency,
      occupation: occupation,
      bloodType: bloodType,
      emergencyContactName: emergencyContactName,
      emergencyContactNumber: emergencyContactNumber,
      emergencyRelationship: emergencyRelationship,
      applicantPhoto: slot == BarangayIdDocSlot.applicantPhoto
          ? null
          : applicantPhoto,
      governmentId: slot == BarangayIdDocSlot.governmentId
          ? null
          : governmentId,
      proofOfResidency: slot == BarangayIdDocSlot.proofOfResidency
          ? null
          : proofOfResidency,
      birthCertificate: slot == BarangayIdDocSlot.birthCertificate
          ? null
          : birthCertificate,
    );
  }

  /// Copy that can CLEAR address levels to `null` — which the null-coalescing
  /// [copyWith] above cannot express. Used by the cascading address picker to
  /// reset dependent levels when a parent changes (e.g. picking a new region
  /// clears province/city/barangay). Omitted args keep their current value;
  /// passing `null` clears.
  BarangayIdApplication copyWithAddress({
    Object? region = _unset,
    Object? province = _unset,
    Object? city = _unset,
    Object? barangay = _unset,
  }) {
    return BarangayIdApplication(
      firstName: firstName,
      middleName: middleName,
      lastName: lastName,
      sex: sex,
      civilStatus: civilStatus,
      dateOfBirth: dateOfBirth,
      placeOfBirth: placeOfBirth,
      nationality: nationality,
      email: email,
      contactNumber: contactNumber,
      region: region == _unset ? this.region : region as String?,
      province: province == _unset ? this.province : province as String?,
      city: city == _unset ? this.city : city as String?,
      barangay: barangay == _unset ? this.barangay : barangay as String?,
      sitioPurok: sitioPurok,
      streetAddress: streetAddress,
      yearsOfResidency: yearsOfResidency,
      occupation: occupation,
      bloodType: bloodType,
      emergencyContactName: emergencyContactName,
      emergencyContactNumber: emergencyContactNumber,
      emergencyRelationship: emergencyRelationship,
      applicantPhoto: applicantPhoto,
      governmentId: governmentId,
      proofOfResidency: proofOfResidency,
      birthCertificate: birthCertificate,
    );
  }

  @override
  List<Object?> get props => [
    firstName,
    middleName,
    lastName,
    sex,
    civilStatus,
    dateOfBirth,
    placeOfBirth,
    nationality,
    email,
    contactNumber,
    region,
    province,
    city,
    barangay,
    sitioPurok,
    streetAddress,
    yearsOfResidency,
    occupation,
    bloodType,
    emergencyContactName,
    emergencyContactNumber,
    emergencyRelationship,
    applicantPhoto,
    governmentId,
    proofOfResidency,
    birthCertificate,
  ];
}

/// Identifies one of the four verification-document upload slots.
enum BarangayIdDocSlot {
  applicantPhoto,
  governmentId,
  proofOfResidency,
  birthCertificate,
}

/// Result of a (mock) submission, shown on the success screen.
class BarangayIdResult extends Equatable {
  final String applicationNumber;
  final String documentType;
  final DateTime submissionDate;

  const BarangayIdResult({
    required this.applicationNumber,
    required this.documentType,
    required this.submissionDate,
  });

  @override
  List<Object?> get props => [applicationNumber, documentType, submissionDate];
}
