import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

import '../config/app_config.dart';
import '../localization/app_localizations.dart';
import 'api_endpoints.dart';
import 'api_exception.dart';

/// Callback returning the active ISO language code (`'en'` or `'ar'`).
typedef LocaleCodeProvider = String Function();

/// Laravel Sanctum-ready [Dio] HTTP client with dynamic `Accept-Language`
/// headers, Bearer token injection, pretty debug logging, dynamic `baseUrl`
/// switching, global `401` expiry signaling, and localized [ApiException] mapping.
class DioClient {
  DioClient({
    required LocaleCodeProvider localeProvider,
    FlutterSecureStorage? secureStorage,
    Dio? dio,
    VoidCallback? onUnauthorized,
    String? initialBaseUrl,
  }) : _localeProvider = localeProvider,
       _secureStorage = secureStorage ?? const FlutterSecureStorage(),
       _onUnauthorized = onUnauthorized {
    _dio =
        dio ??
        Dio(
          BaseOptions(
            baseUrl: AppConfig.normalizeApiBaseUrl(
              initialBaseUrl ?? AppConfig.activeBaseUrl,
            ),
            connectTimeout: AppConfig.connectTimeout,
            receiveTimeout: AppConfig.receiveTimeout,
            sendTimeout: AppConfig.sendTimeout,
            headers: const <String, dynamic>{
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          ),
        );

    _dio.interceptors.addAll(<Interceptor>[
      _KitabiHeaderAndAuthInterceptor(
        localeProvider: _localeProvider,
        secureStorage: _secureStorage,
      ),
      _KitabiErrorInterceptor(
        localeProvider: _localeProvider,
        onSessionExpired: (exception) {
          _onUnauthorized?.call();
          if (!_unauthorizedController.isClosed) {
            _unauthorizedController.add(exception);
          }
        },
      ),
      if (kDebugMode)
        PrettyDioLogger(
          requestHeader: true,
          requestBody: true,
          responseBody: true,
          responseHeader: false,
          error: true,
          compact: true,
          filter: (options, args) => !_isSensitiveAuthPath(options.path),
        ),
    ]);
  }

  static bool _isSensitiveAuthPath(String path) {
    final normalized = path.toLowerCase();
    return normalized.endsWith(ApiEndpoints.login) ||
        normalized.endsWith(ApiEndpoints.register) ||
        normalized.endsWith(ApiEndpoints.registerSendOtp) ||
        normalized.endsWith(ApiEndpoints.registerVerifyOtp) ||
        normalized.endsWith(ApiEndpoints.forgotPassword) ||
        normalized.endsWith(ApiEndpoints.verifyOtp) ||
        normalized.endsWith(ApiEndpoints.resetPassword);
  }

  late final Dio _dio;
  final LocaleCodeProvider _localeProvider;
  final FlutterSecureStorage _secureStorage;
  final VoidCallback? _onUnauthorized;
  final StreamController<ApiException> _unauthorizedController =
      StreamController<ApiException>.broadcast();

  /// Broadcast stream emitting when a protected endpoint responds with `401`.
  Stream<ApiException> get onUnauthorizedStream => _unauthorizedController.stream;

  /// Active Laravel API base URL.
  String get baseUrl => _dio.options.baseUrl;

  /// Updates the active Laravel API base URL at runtime (e.g. from ServerConfigSheet).
  void updateBaseUrl(String nextBaseUrl) {
    _dio.options.baseUrl = AppConfig.normalizeApiBaseUrl(nextBaseUrl);
  }

  /// Exposes the underlying [Dio] instance for advanced streaming/multipart calls.
  Dio get rawDio => _dio;

  /// Exposes configured encrypted storage for mock/remote auth token parity.
  FlutterSecureStorage get secureStorage => _secureStorage;

  void dispose() {
    _unauthorizedController.close();
  }

  /// Returns a snapshot of default headers including the live locale header.
  Map<String, String> get effectiveStaticHeaders => <String, String>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        'Accept-Language': _localeProvider(),
      };

  /// Persists a Laravel Sanctum Bearer token in encrypted secure storage.
  Future<void> saveAuthToken(String token) =>
      _secureStorage.write(key: AppConfig.secureTokenKey, value: token);

  /// Reads the stored Sanctum Bearer token, if present.
  Future<String?> readAuthToken() =>
      _secureStorage.read(key: AppConfig.secureTokenKey);

  /// Removes the Sanctum Bearer token (e.g. on logout or 401 expiry).
  Future<void> clearAuthToken() =>
      _secureStorage.delete(key: AppConfig.secureTokenKey);

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _guardRequest(
      () => _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _guardRequest(
      () => _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _guardRequest(
      () => _dio.put<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _guardRequest(
      () => _dio.patch<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) {
    return _guardRequest(
      () => _dio.delete<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      ),
    );
  }

  Future<Response<T>> _guardRequest<T>(
    Future<Response<T>> Function() request,
  ) async {
    try {
      return await request();
    } on DioException catch (err) {
      final error = err.error;
      if (error is ApiException) {
        throw error;
      }
      throw ApiException(
        type: ApiErrorType.unknown,
        statusCode: err.response?.statusCode,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_unknown',
        ),
        rawError: err,
      );
    }
  }
}

class _KitabiHeaderAndAuthInterceptor extends Interceptor {
  _KitabiHeaderAndAuthInterceptor({
    required this.localeProvider,
    required this.secureStorage,
  });

  final LocaleCodeProvider localeProvider;
  final FlutterSecureStorage secureStorage;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers['Accept'] = 'application/json';
    options.headers['Content-Type'] ??= 'application/json';
    options.headers['Accept-Language'] = localeProvider();

    final token = await secureStorage.read(key: AppConfig.secureTokenKey);
    if (token != null && token.trim().isNotEmpty) {
      options.headers['Authorization'] = 'Bearer ${token.trim()}';
    }

    handler.next(options);
  }
}

class _KitabiErrorInterceptor extends Interceptor {
  _KitabiErrorInterceptor({
    required this.localeProvider,
    this.onSessionExpired,
  });

  final LocaleCodeProvider localeProvider;
  final ValueChanged<ApiException>? onSessionExpired;

  bool _isPublicAuthEndpoint(String path) =>
      DioClient._isSensitiveAuthPath(path);

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final lang = localeProvider();
    final ApiException mapped;

    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        mapped = ApiException(
          type: ApiErrorType.timeout,
          message: AppLocalizations.translateForLocale(
            lang,
            'error_network_timeout',
          ),
          rawError: err,
        );
      case DioExceptionType.connectionError:
        mapped = ApiException(
          type: ApiErrorType.network,
          message: AppLocalizations.translateForLocale(
            lang,
            'error_network_connection',
          ),
          rawError: err,
        );
      case DioExceptionType.cancel:
        mapped = ApiException(
          type: ApiErrorType.cancelled,
          message: AppLocalizations.translateForLocale(
            lang,
            'error_cancelled',
          ),
          rawError: err,
        );
      case DioExceptionType.badResponse:
        final statusCode = err.response?.statusCode;
        mapped = ApiException.fromHttpStatus(
          statusCode: statusCode,
          languageCode: lang,
          responseData: err.response?.data,
          rawError: err,
        );
        if (statusCode == 401 &&
            !_isPublicAuthEndpoint(err.requestOptions.path)) {
          onSessionExpired?.call(mapped);
        }
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        mapped = ApiException(
          type: ApiErrorType.unknown,
          statusCode: err.response?.statusCode,
          message: AppLocalizations.translateForLocale(
            lang,
            'error_unknown',
          ),
          rawError: err,
        );
    }

    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: mapped,
        message: mapped.message,
      ),
    );
  }
}
