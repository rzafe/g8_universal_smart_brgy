import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../config/app_config.dart';
import '../error/exceptions.dart';

/// API Client that supports both JSON and multipart/form-data (matching the
/// existing SAM pattern).
///
/// The backend Lambdas receive multipart/form-data with an `endpoint` field
/// for routing, a `token` for auth, and a `db_name` for database selection.
class ApiClient {
  late final Dio _dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const _maxRetries = 2;
  static const _initialRetryDelayMs = 600;

  ApiClient() {
    _dio = Dio(BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 25),
      sendTimeout: const Duration(seconds: 25),
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'access_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (error, handler) async {
        // 1) 401 → try refresh token once
        if (error.response?.statusCode == 401) {
          final refreshed = await _refreshToken();
          if (refreshed) {
            final opts = error.requestOptions;
            final token = await _storage.read(key: 'access_token');
            opts.headers['Authorization'] = 'Bearer $token';
            final response = await _dio.fetch(opts);
            return handler.resolve(response);
          }
        }

        // 2) Transient network error → retry with exponential backoff
        if (_shouldRetry(error)) {
          final opts = error.requestOptions;
          final attempt = (opts.extra['retry_attempt'] as int? ?? 0) + 1;
          if (attempt <= _maxRetries) {
            opts.extra['retry_attempt'] = attempt;
            final delayMs = _initialRetryDelayMs * (1 << (attempt - 1));
            await Future<void>.delayed(Duration(milliseconds: delayMs));
            try {
              final response = await _dio.fetch(opts);
              return handler.resolve(response);
            } catch (_) {
              // fall through to next handler on retry failure
            }
          }
        }

        return handler.next(error);
      },
    ));
  }

  static bool _shouldRetry(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.badResponse:
        final code = e.response?.statusCode ?? 0;
        return code >= 500 && code < 600;
      default:
        return false;
    }
  }

  Future<bool> _refreshToken() async {
    try {
      final refreshToken = await _storage.read(key: 'refresh_token');
      if (refreshToken == null) return false;
      final response = await _dio.post('/auth/refresh-token', data: {
        'refresh_token': refreshToken,
      });
      if (response.statusCode == 200) {
        await _storage.write(
            key: 'access_token', value: response.data['access_token']);
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Send a request matching the existing SAM pattern:
  /// multipart/form-data with `endpoint`, `token`, `db_name`, + data fields.
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    required String endpoint,
    required Map<String, dynamic> fields,
    List<MapEntry<String, MultipartFile>>? files,
    String? dbName,
  }) async {
    try {
      // TODO: replace with the real Smart Barangay app token.
      const String appToken = '1234567890123smart_barangay_app_token';

      final formFields = <String, dynamic>{
        'endpoint': endpoint,
        'token': appToken,
        'db_name': dbName ?? AppConfig.dbName,
        ...fields,
      };

      final formData = FormData.fromMap(formFields);

      if (files != null) {
        for (final file in files) {
          formData.files.add(file);
        }
      }

      debugPrint(
          '[ApiClient] POST ${_dio.options.baseUrl}$path  endpoint=$endpoint  db=${formFields['db_name']}  fields=${fields.keys.toList()}');
      final response = await _dio.post(
        path,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      debugPrint('[ApiClient] <- ${response.statusCode} for endpoint=$endpoint');

      if (response.data is String) {
        return Map<String, dynamic>.from(
          _parseJsonString(response.data as String),
        );
      }
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      debugPrint(
          '[ApiClient] DioException endpoint=$endpoint type=${e.type} msg=${e.message} resp=${e.response?.data}');
      throw _handleDioError(e);
    } catch (e, st) {
      debugPrint('[ApiClient] generic exception endpoint=$endpoint err=$e');
      debugPrint('[ApiClient] stack: $st');
      rethrow;
    }
  }

  Map<String, dynamic> _parseJsonString(String json) {
    try {
      return Map<String, dynamic>.from(
        (json.isNotEmpty) ? _jsonDecode(json) : {},
      );
    } catch (_) {
      return {'message': json};
    }
  }

  dynamic _jsonDecode(String source) {
    return Uri.splitQueryString(source).isNotEmpty
        ? throw const FormatException('Not JSON')
        : {};
  }

  // Standard JSON methods (for any new endpoints)
  Future<Map<String, dynamic>> get(String path,
      {Map<String, dynamic>? queryParameters}) async {
    try {
      final response = await _dio.get(path, queryParameters: queryParameters);
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  Future<Map<String, dynamic>> post(String path,
      {Map<String, dynamic>? data}) async {
    try {
      final response = await _dio.post(path, data: data);
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  ServerException _handleDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ServerException(message: 'Connection timeout', statusCode: 408);
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        final message = e.response?.data?['message'] ?? 'Server error occurred';
        return ServerException(message: message, statusCode: statusCode);
      case DioExceptionType.connectionError:
        return ServerException(message: 'No internet connection');
      default:
        return ServerException(message: 'Unexpected error occurred');
    }
  }
}
