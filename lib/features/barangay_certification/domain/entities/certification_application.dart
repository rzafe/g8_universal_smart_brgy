import 'package:equatable/equatable.dart';

/// Sentinel for [CertificationApplication.copyWithAddress]: distinguishes "argument
/// omitted" (keep current value) from an explicit `null` (clear the field).
const Object _unset = Object();

/// Immutable draft of a Barangay Certification request, accumulated across the
/// 4-step wizard. Empty strings / null mean "not yet provided".
class CertificationApplication extends Equatable {
  // Step 1 — Request Details
  final String? requesterType;
  final String? purpose;
  final String yearsOfResidency;

  // Step 2 — Applicant Information
  final String? relationship;
  final String firstName;
  final String middleName;
  final String lastName;
  final String? sex;
  final String? civilStatus;
  final DateTime? dateOfBirth;
  final String placeOfBirth;
  final String email;
  final String contactNumber;

  // Step 3 — Residential Address
  final String? region;
  final String? province;
  final String? city;
  final String? barangay;
  final String streetAddress;

  const CertificationApplication({
    this.requesterType,
    this.purpose,
    this.yearsOfResidency = '',
    this.relationship,
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
    this.sex,
    this.civilStatus,
    this.dateOfBirth,
    this.placeOfBirth = '',
    this.email = '',
    this.contactNumber = '',
    this.region,
    this.province,
    this.city,
    this.barangay,
    this.streetAddress = '',
  });

  CertificationApplication copyWith({
    String? requesterType,
    String? purpose,
    String? yearsOfResidency,
    String? relationship,
    String? firstName,
    String? middleName,
    String? lastName,
    String? sex,
    String? civilStatus,
    DateTime? dateOfBirth,
    String? placeOfBirth,
    String? email,
    String? contactNumber,
    String? region,
    String? province,
    String? city,
    String? barangay,
    String? streetAddress,
  }) {
    return CertificationApplication(
      requesterType: requesterType ?? this.requesterType,
      purpose: purpose ?? this.purpose,
      yearsOfResidency: yearsOfResidency ?? this.yearsOfResidency,
      relationship: relationship ?? this.relationship,
      firstName: firstName ?? this.firstName,
      middleName: middleName ?? this.middleName,
      lastName: lastName ?? this.lastName,
      sex: sex ?? this.sex,
      civilStatus: civilStatus ?? this.civilStatus,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      placeOfBirth: placeOfBirth ?? this.placeOfBirth,
      email: email ?? this.email,
      contactNumber: contactNumber ?? this.contactNumber,
      region: region ?? this.region,
      province: province ?? this.province,
      city: city ?? this.city,
      barangay: barangay ?? this.barangay,
      streetAddress: streetAddress ?? this.streetAddress,
    );
  }

  /// Copy that can CLEAR address levels to `null` — which the null-coalescing
  /// [copyWith] above cannot express. Used by the cascading address picker to
  /// reset dependent levels when a parent changes (e.g. picking a new region
  /// clears province/city/barangay). Omitted args keep their current value;
  /// passing `null` clears.
  CertificationApplication copyWithAddress({
    Object? region = _unset,
    Object? province = _unset,
    Object? city = _unset,
    Object? barangay = _unset,
  }) {
    return CertificationApplication(
      requesterType: requesterType,
      purpose: purpose,
      yearsOfResidency: yearsOfResidency,
      relationship: relationship,
      firstName: firstName,
      middleName: middleName,
      lastName: lastName,
      sex: sex,
      civilStatus: civilStatus,
      dateOfBirth: dateOfBirth,
      placeOfBirth: placeOfBirth,
      email: email,
      contactNumber: contactNumber,
      region: region == _unset ? this.region : region as String?,
      province: province == _unset ? this.province : province as String?,
      city: city == _unset ? this.city : city as String?,
      barangay: barangay == _unset ? this.barangay : barangay as String?,
      streetAddress: streetAddress,
    );
  }

  @override
  List<Object?> get props => [
        requesterType,
        purpose,
        yearsOfResidency,
        relationship,
        firstName,
        middleName,
        lastName,
        sex,
        civilStatus,
        dateOfBirth,
        placeOfBirth,
        email,
        contactNumber,
        region,
        province,
        city,
        barangay,
        streetAddress,
      ];
}

/// Result of a submission, shown on the success screen.
class CertificationResult extends Equatable {
  final String applicationNumber;
  final String documentType;
  final DateTime submissionDate;

  const CertificationResult({
    required this.applicationNumber,
    required this.documentType,
    required this.submissionDate,
  });

  @override
  List<Object?> get props => [applicationNumber, documentType, submissionDate];
}
