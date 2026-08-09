import 'package:equatable/equatable.dart';

/// Everything the 3-step sign-up wizard collects, plus the MPIN set on the
/// dedicated Set PIN screen. The mobile number doubles as the account
/// [username] (the app has no separate username field).
class SignupData extends Equatable {
  // Step 1 — Personal Information
  final String firstName;
  final String middleName;
  final String lastName;
  final String? suffix;
  final String? sex;

  // Step 2 — Address
  final String? region;
  final String? province;
  final String? municipality;
  final String? barangay;
  final String residenceNumber;

  // Step 3 — Account Information
  final String mobileNumber;
  final String email;

  // Set PIN screen
  final String mpin;

  const SignupData({
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
    this.suffix,
    this.sex,
    this.region,
    this.province,
    this.municipality,
    this.barangay,
    this.residenceNumber = '',
    this.mobileNumber = '',
    this.email = '',
    this.mpin = '',
  });

  /// Mobile number is the login identifier.
  String get username => mobileNumber.trim();

  SignupData copyWith({
    String? firstName,
    String? middleName,
    String? lastName,
    String? suffix,
    String? sex,
    String? region,
    String? province,
    String? municipality,
    String? barangay,
    String? residenceNumber,
    String? mobileNumber,
    String? email,
    String? mpin,
  }) {
    return SignupData(
      firstName: firstName ?? this.firstName,
      middleName: middleName ?? this.middleName,
      lastName: lastName ?? this.lastName,
      suffix: suffix ?? this.suffix,
      sex: sex ?? this.sex,
      region: region ?? this.region,
      province: province ?? this.province,
      municipality: municipality ?? this.municipality,
      barangay: barangay ?? this.barangay,
      residenceNumber: residenceNumber ?? this.residenceNumber,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      email: email ?? this.email,
      mpin: mpin ?? this.mpin,
    );
  }

  /// Multipart fields for the backend `register` endpoint.
  Map<String, dynamic> toFields() {
    return {
      'username': username,
      'mpin': mpin,
      'first_name': firstName.trim(),
      'middle_name': middleName.trim(),
      'last_name': lastName.trim(),
      'suffix_name': suffix?.trim() ?? '',
      'sex': sex?.trim() ?? '',
      'mobile_number': mobileNumber.trim(),
      'email': email.trim(),
      'region': region?.trim() ?? '',
      'province': province?.trim() ?? '',
      'municipality': municipality?.trim() ?? '',
      'barangay': barangay?.trim() ?? '',
      'street_address': residenceNumber.trim(),
      'agree_terms': 'yes',
    };
  }

  @override
  List<Object?> get props => [
        firstName,
        middleName,
        lastName,
        suffix,
        sex,
        region,
        province,
        municipality,
        barangay,
        residenceNumber,
        mobileNumber,
        email,
        mpin,
      ];
}
