import '../../../../config/app_config.dart';
import '../../../../core/network/api_client.dart';

/// Cascading address lookup (backend `get_locations` over `app_locations`),
/// shared by the sign-up wizard's Address step.
///
///   getLocations()                                       -> regions
///   getLocations(region: r)                              -> provinces
///   getLocations(region: r, province: p)                 -> municipalities
///   getLocations(region: r, province: p, municipality: m)-> barangays
class LocationsRemoteDataSource {
  final ApiClient _apiClient;

  LocationsRemoteDataSource(this._apiClient);

  Future<List<String>> getLocations({
    String? region,
    String? province,
    String? municipality,
  }) async {
    final res = await _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'get_locations',
      dbName: AppConfig.dbName,
      fields: {
        if (region != null && region.isNotEmpty) 'region': region,
        if (province != null && province.isNotEmpty) 'province': province,
        // Backend column is `city_municipality`.
        if (municipality != null && municipality.isNotEmpty)
          'city_municipality': municipality,
      },
    );
    if (res['status'] == true && res['items'] is List) {
      return (res['items'] as List).map((e) => e.toString()).toList();
    }
    return const [];
  }
}
