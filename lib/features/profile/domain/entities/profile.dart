import 'package:equatable/equatable.dart';

/// Resident profile shown on the Profile screen.
///
/// Field names coming back from the backend `get_user` endpoint aren't locked
/// yet, so [fromJson] tolerates several common key spellings and degrades to
/// empty strings rather than throwing.
class Profile extends Equatable {
  final String firstName;
  final String middleName;
  final String lastName;
  final String sex;
  final String phoneNumber;
  final String email;

  final String province;
  final String municipality;
  final String barangay;
  final String residenceNumber;

  const Profile({
    this.firstName = '',
    this.middleName = '',
    this.lastName = '',
    this.sex = '',
    this.phoneNumber = '',
    this.email = '',
    this.province = '',
    this.municipality = '',
    this.barangay = '',
    this.residenceNumber = '',
  });

  /// Full legal name, e.g. "Henry Alonzo Sebastian".
  String get fullName =>
      [firstName, middleName, lastName].where((p) => p.trim().isNotEmpty).join(' ');

  /// Display name with a middle initial, e.g. "Henry A. Sebastian".
  String get displayName {
    final parts = <String>[];
    if (firstName.trim().isNotEmpty) parts.add(firstName.trim());
    if (middleName.trim().isNotEmpty) {
      parts.add('${middleName.trim().substring(0, 1).toUpperCase()}.');
    }
    if (lastName.trim().isNotEmpty) parts.add(lastName.trim());
    return parts.join(' ');
  }

  factory Profile.fromJson(Map<String, dynamic> json) {
    String pick(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v != null && v.toString().trim().isNotEmpty) return v.toString().trim();
      }
      return '';
    }

    return Profile(
      firstName: pick(['first_name', 'firstname', 'fname']),
      middleName: pick(['middle_name', 'middlename', 'mname']),
      lastName: pick(['last_name', 'lastname', 'lname']),
      sex: pick(['sex', 'gender']),
      phoneNumber:
          pick(['phone_number', 'mobile_number', 'mobile', 'contact_number', 'phone']),
      email: pick(['email', 'email_address']),
      province: pick(['province', 'region']),
      municipality: pick(['municipality', 'city', 'city_municipality']),
      barangay: pick(['barangay', 'brgy']),
      residenceNumber: pick(
          ['residence_number', 'street_address', 'house_no', 'address', 'street']),
    );
  }

  @override
  List<Object?> get props => [
        firstName,
        middleName,
        lastName,
        sex,
        phoneNumber,
        email,
        province,
        municipality,
        barangay,
        residenceNumber,
      ];
}
