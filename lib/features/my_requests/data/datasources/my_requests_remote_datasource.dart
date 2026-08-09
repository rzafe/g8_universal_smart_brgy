import '../../../../config/app_config.dart';
import '../../../../core/network/api_client.dart';

class MyRequestsRemoteDataSource {
  final ApiClient _apiClient;

  MyRequestsRemoteDataSource(this._apiClient);

  /// Fetch every certificate-type request for the logged-in resident
  /// (backend `list_my_requests`). The JWT is attached automatically by
  /// ApiClient's interceptor.
  Future<Map<String, dynamic>> listMyRequests() async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'list_my_requests',
      dbName: AppConfig.dbName,
      fields: const {},
    );
  }
}
