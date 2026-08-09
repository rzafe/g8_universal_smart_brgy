import '../../../../config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/signup_data.dart';

class AuthRemoteDataSource {
  final ApiClient _apiClient;

  AuthRemoteDataSource(this._apiClient);

  /// Login via the SAM multipart pattern: POST loginPath, endpoint='login'.
  /// Residents authenticate with their mobile number + MPIN.
  Future<Map<String, dynamic>> login({
    required String mobileNumber,
    required String mpin,
  }) async {
    final response = await _apiClient.postMultipart(
      AppConfig.loginPath,
      endpoint: 'login',
      dbName: AppConfig.dbName,
      fields: {
        'mobile_number': mobileNumber,
        'mpin': mpin,
      },
    );
    return response;
  }

  /// Create a resident account via the SAM multipart pattern:
  /// POST postPath, endpoint='register'. Returns the same shape as login on
  /// success (status, jwt, refresh_token, user_profile_id, data). The mobile
  /// number doubles as the account username (see [SignupData.username]).
  Future<Map<String, dynamic>> register(SignupData data) async {
    final response = await _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'register',
      dbName: AppConfig.dbName,
      fields: data.toFields(),
    );
    return response;
  }

  /// Send a first-time sign-up OTP over [channel] ('sms' or 'email') using
  /// endpoint='otp_send_channel'. The backend refuses (409, surfaced as a
  /// thrown ServerException) when the recipient already belongs to an account,
  /// so this is scoped to registration. Pass [mobileNumber] for SMS or [email]
  /// for Email.
  Future<Map<String, dynamic>> sendSignupOtp({
    required String channel,
    String? mobileNumber,
    String? email,
  }) async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'otp_send_channel',
      dbName: AppConfig.dbName,
      fields: {
        'channel': channel,
        'mobile_number': ?mobileNumber,
        'email': ?email,
        'sender_name': AppConfig.smsSenderName,
      },
    );
  }

  /// Send a forgot-PIN OTP over [channel] ('sms' or 'email') using
  /// endpoint='otp_send_reset'. The backend 404s (thrown ServerException) if the
  /// recipient has no account, so this is scoped to PIN recovery.
  Future<Map<String, dynamic>> sendResetOtp({
    required String channel,
    String? mobileNumber,
    String? email,
  }) async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'otp_send_reset',
      dbName: AppConfig.dbName,
      fields: {
        'channel': channel,
        'mobile_number': ?mobileNumber,
        'email': ?email,
        'sender_name': AppConfig.smsSenderName,
      },
    );
  }

  /// Reset the account's MPIN after a verified forgot-PIN OTP
  /// (endpoint='reset_mpin'). The backend re-validates [otpCode] before changing
  /// the PIN. Returns the backend map with a `success`/`status` flag.
  Future<Map<String, dynamic>> resetMpin({
    required String otpCode,
    required String newMpin,
    String channel = 'sms',
    String? mobileNumber,
    String? email,
  }) async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'reset_mpin',
      dbName: AppConfig.dbName,
      fields: {
        'channel': channel,
        'otp_code': otpCode,
        'new_mpin': newMpin,
        'mobile_number': ?mobileNumber,
        'email': ?email,
      },
    );
  }

  /// Resend a plain SMS OTP (endpoint='otp_send'); used for non-registration
  /// resends where the recipient may already exist.
  Future<Map<String, dynamic>> sendOtp({required String mobileNumber}) async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'otp_send',
      dbName: AppConfig.dbName,
      fields: {
        'mobile_number': mobileNumber,
        'sender_name': AppConfig.smsSenderName,
      },
    );
  }

  /// Validate an OTP code (endpoint='otp_validation'). Returns the backend map
  /// with `success`/`status` flags (HTTP 200 either way). For an email OTP pass
  /// [channel]='email' and [email]; otherwise [mobileNumber].
  Future<Map<String, dynamic>> verifyOtp({
    required String otpCode,
    String channel = 'sms',
    String? mobileNumber,
    String? email,
  }) async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'otp_validation',
      dbName: AppConfig.dbName,
      fields: {
        'channel': channel,
        'otp_code': otpCode,
        'mobile_number': ?mobileNumber,
        'email': ?email,
      },
    );
  }

  /// Change-PIN (settings menu): send an SMS OTP to the *logged-in* resident's
  /// own mobile number (endpoint='send_change_pin_otp'). No identifier is
  /// sent — the backend resolves the recipient from the JWT, so this call
  /// requires the user to already be authenticated.
  Future<Map<String, dynamic>> sendChangePinOtp() async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'send_change_pin_otp',
      dbName: AppConfig.dbName,
      fields: {
        'sender_name': AppConfig.smsSenderName,
      },
    );
  }

  /// Validate a change-PIN OTP against the logged-in resident's own mobile
  /// number (endpoint='verify_change_pin_otp').
  Future<Map<String, dynamic>> verifyChangePinOtp({
    required String otpCode,
  }) async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'verify_change_pin_otp',
      dbName: AppConfig.dbName,
      fields: {'otp_code': otpCode},
    );
  }

  /// Change the logged-in resident's MPIN (endpoint='change_mpin'). The
  /// backend re-verifies [otpCode] and the current [oldMpin] before setting
  /// [newMpin].
  Future<Map<String, dynamic>> changeMpin({
    required String otpCode,
    required String oldMpin,
    required String newMpin,
  }) async {
    return _apiClient.postMultipart(
      AppConfig.postPath,
      endpoint: 'change_mpin',
      dbName: AppConfig.dbName,
      fields: {
        'otp_code': otpCode,
        'old_mpin': oldMpin,
        'new_mpin': newMpin,
      },
    );
  }
}
