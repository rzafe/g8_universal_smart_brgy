import 'package:dio/dio.dart';
import '../../../../config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/barangay_id_application.dart';

class BarangayIdRemoteDataSource {
  final ApiClient _apiClient;

  BarangayIdRemoteDataSource(this._apiClient);

  /// Submit a Barangay ID application (backend `submit_barangay_id`), uploading
  /// the picked verification documents as multipart files. The JWT is attached
  /// automatically by ApiClient's interceptor.
  Future<Map<String, dynamic>> submitBarangayId(BarangayIdApplication d) async {
    final dob = d.dateOfBirth;
    final fields = <String, dynamic>{
      'first_name': d.firstName.trim(),
      'middle_name': d.middleName.trim(),
      'last_name': d.lastName.trim(),
      'sex': d.sex?.trim() ?? '',
      'civil_status': d.civilStatus?.trim() ?? '',
      if (dob != null) 'date_of_birth': _fmtDate(dob),
      'place_of_birth': d.placeOfBirth.trim(),
      'nationality': d.nationality.trim(),
      'email': d.email.trim(),
      'contact_number': d.contactNumber.trim(),
      'region': d.region?.trim() ?? '',
      'province': d.province?.trim() ?? '',
      'city': d.city?.trim() ?? '',
      'barangay': d.barangay?.trim() ?? '',
      'sitio_purok': d.sitioPurok.trim(),
      'street_address': d.streetAddress.trim(),
      'years_of_residency': d.yearsOfResidency.trim(),
      'occupation': d.occupation.trim(),
      'blood_type': d.bloodType?.trim() ?? '',
      'emergency_contact_name': d.emergencyContactName.trim(),
      'emergency_contact_number': d.emergencyContactNumber.trim(),
      'emergency_relationship': d.emergencyRelationship?.trim() ?? '',
    };

    final files = <MapEntry<String, MultipartFile>>[];
    Future<void> addDoc(String field, UploadedDoc? doc) async {
      if (doc == null) return;
      files.add(
        MapEntry(
          field,
          await MultipartFile.fromFile(doc.path, filename: doc.name),
        ),
      );
    }

    await addDoc('applicant_photo', d.applicantPhoto);
    await addDoc('government_id', d.governmentId);
    await addDoc('proof_of_residency', d.proofOfResidency);
    await addDoc('birth_certificate', d.birthCertificate);

    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'submit_barangay_id',
      dbName: AppConfig.dbName,
      fields: fields,
      files: files,
    );
  }

  /// Cascading address lookup (backend `get_locations` over `app_locations`).
  /// Pass the parent selections to drill down a level; pass nothing for the
  /// top-level region list. Returns the distinct option names, or `[]`.
  ///
  ///   getLocations()                                  -> regions
  ///   getLocations(region: r)                         -> provinces
  ///   getLocations(region: r, province: p)            -> cities/municipalities
  ///   getLocations(region: r, province: p, city: c)   -> barangays
  Future<List<String>> getLocations({
    String? region,
    String? province,
    String? city,
  }) async {
    final res = await _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'get_locations',
      dbName: AppConfig.dbName,
      fields: {
        if (region != null && region.isNotEmpty) 'region': region,
        if (province != null && province.isNotEmpty) 'province': province,
        // Backend column is `city_municipality`; the app calls this level "city".
        if (city != null && city.isNotEmpty) 'city_municipality': city,
      },
    );
    if (res['status'] == true && res['items'] is List) {
      return (res['items'] as List).map((e) => e.toString()).toList();
    }
    return const [];
  }

  /// Fetch a short-lived (5 min) presigned GET URL for one of the caller's
  /// uploaded documents (backend `get_document_url`). Pass the stored document
  /// URL or its S3 key. Returns the viewable URL, or null on failure.
  ///
  /// Presigned URLs expire quickly, so call this on demand when displaying a
  /// document rather than caching the result.
  Future<String?> getDocumentUrl({String? key, String? url}) async {
    final res = await _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'get_document_url',
      dbName: AppConfig.dbName,
      fields: {
        if (key != null && key.isNotEmpty) 'key': key,
        if (url != null && url.isNotEmpty) 'url': url,
      },
    );
    if (res['status'] == true) {
      return res['url'] as String?;
    }
    return null;
  }

  String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
