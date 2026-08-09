import '../../../../config/app_config.dart';
import '../../../../core/network/api_client.dart';

class DashboardRemoteDataSource {
  final ApiClient _apiClient;

  DashboardRemoteDataSource(this._apiClient);

  /// Fetch the logged-in resident's profile (backend `get_user`). The JWT is
  /// attached automatically by ApiClient's interceptor.
  Future<Map<String, dynamic>> getUser() async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'get_user',
      dbName: AppConfig.dbName,
      fields: const {},
    );
  }
}
