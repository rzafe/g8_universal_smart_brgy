import 'dart:convert';

import '../../../../config/app_config.dart';
import '../../../../core/network/api_client.dart';

class ProfileRemoteDataSource {
  final ApiClient _apiClient;

  ProfileRemoteDataSource(this._apiClient);

  /// Fetch the logged-in resident's profile (backend `get_user`). The JWT is
  /// attached automatically by ApiClient's interceptor.
  Future<Map<String, dynamic>> getProfile() async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'get_user',
      dbName: AppConfig.dbName,
      fields: const {},
    );
  }

  /// Queue resident-requested profile changes for barangay-admin review
  /// (backend `request_profile_update`). [updates] is a list of
  /// `{field_name, requested_value}` maps. The user is resolved server-side
  /// from the JWT, so no identifier is sent.
  Future<Map<String, dynamic>> requestProfileUpdate({
    required List<Map<String, String>> updates,
  }) async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'request_profile_update',
      dbName: AppConfig.dbName,
      fields: {'updates': jsonEncode(updates)},
    );
  }

  /// List the resident's own profile-update requests and their review status
  /// (backend `get_profile_update_requests`).
  Future<Map<String, dynamic>> getProfileUpdateRequests() async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'get_profile_update_requests',
      dbName: AppConfig.dbName,
      fields: const {},
    );
  }
}
