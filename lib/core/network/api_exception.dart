import '../localization/app_localizations.dart';

/// Semantic categories of REST API failures returned by [DioClient].
enum ApiErrorType {
  network,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  validation,
  tooManyRequests,
  server,
  cancelled,
  unknown,
}

/// Clean, localized exception representing HTTP and connectivity errors
/// returned by the Laravel REST API.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    required this.type,
    this.statusCode,
    this.fieldErrors,
    this.rawError,
  });

  final String message;
  final ApiErrorType type;
  final int? statusCode;

  /// Laravel 422 validation errors keyed by field name.
  final Map<String, List<String>>? fieldErrors;

  final Object? rawError;

  /// Convenience getter returning `true` if Laravel 422 field errors are present.
  bool get hasFieldErrors => fieldErrors != null && fieldErrors!.isNotEmpty;

  /// Convenience getter for the first validation message on [field], if any.
  String? firstFieldError(String field) {
    final errors = fieldErrors?[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.first;
  }

  /// Concatenates unique 422 validation messages into a clean user-facing summary.
  String get formattedValidationSummary {
    if (fieldErrors == null || fieldErrors!.isEmpty) return message;
    final seen = <String>{};
    final lines = <String>[];
    for (final list in fieldErrors!.values) {
      for (final item in list) {
        if (item.isNotEmpty && seen.add(item)) {
          lines.add(item);
        }
      }
    }
    return lines.isEmpty ? message : lines.join('\n');
  }

  /// Builds an [ApiException] from an HTTP status code and optional Laravel body.
  factory ApiException.fromHttpStatus({
    required int? statusCode,
    required String languageCode,
    dynamic responseData,
    Object? rawError,
  }) {
    final parsedMessage = _extractLaravelMessage(responseData);
    final parsedErrors = _extractLaravelValidationErrors(responseData);

    switch (statusCode) {
      case 401:
        return ApiException(
          statusCode: statusCode,
          type: ApiErrorType.unauthorized,
          message: parsedMessage ??
              AppLocalizations.translateForLocale(
                languageCode,
                'error_unauthorized',
              ),
          rawError: rawError,
        );
      case 403:
        return ApiException(
          statusCode: statusCode,
          type: ApiErrorType.forbidden,
          message: parsedMessage ??
              AppLocalizations.translateForLocale(
                languageCode,
                'error_forbidden',
              ),
          rawError: rawError,
        );
      case 404:
        return ApiException(
          statusCode: statusCode,
          type: ApiErrorType.notFound,
          message: parsedMessage ??
              AppLocalizations.translateForLocale(
                languageCode,
                'error_not_found',
              ),
          rawError: rawError,
        );
      case 422:
        final firstValidation = _firstValidationSummary(parsedErrors);
        return ApiException(
          statusCode: statusCode,
          type: ApiErrorType.validation,
          message: firstValidation ??
              parsedMessage ??
              AppLocalizations.translateForLocale(
                languageCode,
                'error_validation',
              ),
          fieldErrors: parsedErrors,
          rawError: rawError,
        );
      case 429:
        return ApiException(
          statusCode: statusCode,
          type: ApiErrorType.tooManyRequests,
          message: parsedMessage ??
              AppLocalizations.translateForLocale(
                languageCode,
                'error_too_many_requests',
              ),
          fieldErrors: parsedErrors,
          rawError: rawError,
        );
      default:
        if (statusCode != null && statusCode >= 500) {
          return ApiException(
            statusCode: statusCode,
            type: ApiErrorType.server,
            message: AppLocalizations.translateForLocale(
              languageCode,
              'error_server',
            ),
            rawError: rawError,
          );
        }
        return ApiException(
          statusCode: statusCode,
          type: ApiErrorType.unknown,
          message: parsedMessage ??
              AppLocalizations.translateForLocale(
                languageCode,
                'error_unknown',
              ),
          fieldErrors: parsedErrors,
          rawError: rawError,
        );
    }
  }

  static String? _extractLaravelMessage(dynamic data) {
    if (data is Map) {
      final msg = data['message'];
      if (msg is String && msg.trim().isNotEmpty) {
        return msg.trim();
      }
    }
    return null;
  }

  static Map<String, List<String>>? _extractLaravelValidationErrors(
    dynamic data,
  ) {
    if (data is! Map) return null;
    final rawErrors = data['errors'];
    if (rawErrors is! Map) return null;

    final result = <String, List<String>>{};
    rawErrors.forEach((key, value) {
      final field = key.toString();
      if (value is List) {
        final messages = value
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (messages.isNotEmpty) {
          result[field] = messages;
        }
      } else if (value is String && value.trim().isNotEmpty) {
        result[field] = [value.trim()];
      }
    });

    return result.isEmpty ? null : result;
  }

  static String? _firstValidationSummary(
    Map<String, List<String>>? fieldErrors,
  ) {
    if (fieldErrors == null || fieldErrors.isEmpty) return null;
    for (final entries in fieldErrors.values) {
      if (entries.isNotEmpty) return entries.first;
    }
    return null;
  }

  @override
  String toString() =>
      'ApiException(type: $type, statusCode: $statusCode, message: $message)';
}
