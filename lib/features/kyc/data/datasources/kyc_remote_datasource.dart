import 'package:dio/dio.dart';
import '../../../../config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/kyc_application.dart';

class KycRemoteDataSource {
  final ApiClient _apiClient;

  KycRemoteDataSource(this._apiClient);

  /// Fetch the logged-in resident's profile (backend `get_user`) to prefill the
  /// Personal Information and Address steps. The JWT is attached automatically
  /// by ApiClient's interceptor.
  Future<Map<String, dynamic>> getProfile() async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'get_user',
      dbName: AppConfig.dbName,
      fields: const {},
    );
  }

  /// Submit the KYC draft (backend `submit_kyc`): updates the resident's
  /// app_users profile and inserts a PENDING app_kyc row. The Government ID
  /// front (required), Government ID back (optional), and live face selfie
  /// (required) are uploaded as multipart files.
  Future<Map<String, dynamic>> submitKyc(KycApplication d) async {
    final dob = d.dateOfBirth;
    final fields = <String, dynamic>{
      // Step 1 — Personal Information (app_users)
      'first_name': d.firstName.trim(),
      'middle_name': d.middleName.trim(),
      'last_name': d.lastName.trim(),
      'suffix_name': d.suffix?.trim() ?? '',
      'sex': d.sex?.trim() ?? '',
      'civil_status': d.civilStatus?.trim() ?? '',
      if (dob != null) 'date_of_birth': _fmtDate(dob),
      'contact_number': d.mobileNumber.trim(),
      'email': d.email.trim(),
      // Step 2 — Address (app_users)
      'region': d.region?.trim() ?? '',
      'province': d.province?.trim() ?? '',
      'municipality': d.municipality?.trim() ?? '',
      'barangay': d.barangay?.trim() ?? '',
      'street_address': d.residenceNumber.trim(),
      // Step 3 — Account Information (app_kyc)
      'gov_id_type': d.govIdType?.trim() ?? '',
      'gov_id_number': d.govIdNumber.trim(),
    };

    final files = <MapEntry<String, MultipartFile>>[];
    Future<void> addDoc(String field, KycDoc? doc) async {
      if (doc == null) return;
      files.add(
        MapEntry(field, await MultipartFile.fromFile(doc.path, filename: doc.name)),
      );
    }

    await addDoc('gov_id_front', d.govIdFront);
    await addDoc('gov_id_back', d.govIdBack);
    await addDoc('face_picture', d.facePicture);

    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'submit_kyc',
      dbName: AppConfig.dbName,
      fields: fields,
      files: files,
    );
  }

  String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
