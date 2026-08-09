import '../../../../config/app_config.dart';
import '../../../../core/network/api_client.dart';

class DeleteAccountRemoteDataSource {
  final ApiClient _apiClient;

  DeleteAccountRemoteDataSource(this._apiClient);

  /// Immediately delete the logged-in resident's own account
  /// (endpoint='request_account_deletion'). The backend resolves the
  /// account from the JWT, records [reason] (+ [otherReason] when [reason]
  /// is "OTHERS"), and flips app_users.status to 'DELETED'.
  Future<Map<String, dynamic>> requestAccountDeletion({
    required String reason,
    String? otherReason,
  }) async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'request_account_deletion',
      dbName: AppConfig.dbName,
      fields: {
        'reason': reason,
        'other_reason': ?otherReason,
      },
    );
  }
}
