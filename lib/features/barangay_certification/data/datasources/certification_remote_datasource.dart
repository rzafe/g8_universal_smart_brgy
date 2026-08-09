import '../../../../config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/certification_application.dart';

class CertificationRemoteDataSource {
  final ApiClient _apiClient;

  CertificationRemoteDataSource(this._apiClient);

  /// Submit a Barangay Certification request (backend
  /// `submit_certificate_barangay`). The JWT is attached automatically by
  /// ApiClient's interceptor.
  Future<Map<String, dynamic>> submitCertification(CertificationApplication d) async {
    final dob = d.dateOfBirth;
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'submit_certificate_barangay',
      dbName: AppConfig.dbName,
      fields: {
        'requester_type': d.requesterType?.trim() ?? '',
        'purpose': d.purpose?.trim() ?? '',
        'years_of_residency': d.yearsOfResidency.trim(),
        'relationship': d.relationship?.trim() ?? '',
        'first_name': d.firstName.trim(),
        'middle_name': d.middleName.trim(),
        'last_name': d.lastName.trim(),
        'sex': d.sex?.trim() ?? '',
        'civil_status': d.civilStatus?.trim() ?? '',
        if (dob != null) 'date_of_birth': _fmtDate(dob),
        'place_of_birth': d.placeOfBirth.trim(),
        'email': d.email.trim(),
        'contact_number': d.contactNumber.trim(),
        'region': d.region?.trim() ?? '',
        'province': d.province?.trim() ?? '',
        'city': d.city?.trim() ?? '',
        'barangay': d.barangay?.trim() ?? '',
        'street_address': d.streetAddress.trim(),
      },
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

  String _fmtDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
