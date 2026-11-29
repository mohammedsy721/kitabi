import '../utils/json_parsers.dart';
import 'api_exception.dart';

/// Top-level helper unwrapping a single Laravel JSON resource/object.
///
/// Gracefully handles:
/// - `{ "data": { ... } }`
/// - `{ "data": { "<fallbackKey>": { ... } } }`
/// - `{ "<fallbackKey>": { ... } }`
/// - Direct raw JSON objects `{ ... }`
Map<String, dynamic> extractData(dynamic body, {String? fallbackKey}) =>
    ApiResponse.extractData(body, fallbackKey: fallbackKey);

/// Top-level helper unwrapping a Laravel JSON list or paginated collection.
///
/// Gracefully handles:
/// - Raw JSON lists `[ ... ]`
/// - Laravel API Resource collections `{ "data": [ ... ] }`
/// - Laravel Paginator envelopes `{ "data": [ ... ], "meta": {...}, "links": {...} }`
/// - Nested wrapped collections `{ "data": { "data": [ ... ] } }` or `{ "<fallbackKey>": [ ... ] }`
List<Map<String, dynamic>> extractList(dynamic body, {String? fallbackKey}) =>
    ApiResponse.extractList(body, fallbackKey: fallbackKey);

/// Pagination metadata mirroring Laravel's standard JSON paginator (`meta`).
class PaginationMeta {
  const PaginationMeta({
    required this.currentPage,
    required this.lastPage,
    required this.perPage,
    required this.total,
  });

  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  bool get hasNextPage => currentPage < lastPage;

  factory PaginationMeta.fromJson(Map<String, dynamic> json) {
    return PaginationMeta(
      currentPage: JsonParsers.parseInt(json['current_page'], 1),
      lastPage: JsonParsers.parseInt(json['last_page'], 1),
      perPage: JsonParsers.parseInt(json['per_page'], 15),
      total: JsonParsers.parseInt(json['total'], 0),
    );
  }
}

/// Generic envelope for Laravel REST API responses.
///
/// Supports wrapped responses (`{ "success": true, "message": "...", "data": ... }`),
/// standard Laravel Resource collections (`{ "data": [...], "meta": {...}, "links": {...} }`),
/// and raw JSON payloads.
class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.message,
    this.data,
    this.meta,
  });

  final bool success;
  final String message;
  final T? data;
  final PaginationMeta? meta;

  factory ApiResponse.fromJson(
    dynamic json, {
    T Function(dynamic rawData)? fromJsonT,
  }) {
    if (json is Map) {
      final map = Map<String, dynamic>.from(json);
      final rawData = map.containsKey('data') ? map['data'] : map;
      final rawMeta = map['meta'];
      return ApiResponse<T>(
        success: map['success'] is bool ? map['success'] as bool : true,
        message: (map['message'] as String?) ?? '',
        data: fromJsonT != null && rawData != null
            ? fromJsonT(rawData)
            : rawData as T?,
        meta: rawMeta is Map
            ? PaginationMeta.fromJson(Map<String, dynamic>.from(rawMeta))
            : null,
      );
    }

    return ApiResponse<T>(
      success: true,
      message: '',
      data: fromJsonT != null && json != null ? fromJsonT(json) : json as T?,
    );
  }

  /// Unwraps a Laravel object/resource payload into `Map<String, dynamic>`.
  static Map<String, dynamic> extractData(
    dynamic body, {
    String? fallbackKey,
  }) {
    if (body is Map) {
      var map = Map<String, dynamic>.from(body);
      final nestedData = map['data'];
      if (nestedData is Map) {
        map = Map<String, dynamic>.from(nestedData);
      }
      if (fallbackKey != null && map[fallbackKey] is Map) {
        map = Map<String, dynamic>.from(map[fallbackKey] as Map);
      }
      return map;
    }

    throw const ApiException(
      type: ApiErrorType.unknown,
      message: 'Invalid server response format.',
    );
  }

  /// Unwraps a Laravel array, Resource collection, or Paginator envelope into
  /// a normalized `List<Map<String, dynamic>>`.
  static List<Map<String, dynamic>> extractList(
    dynamic body, {
    String? fallbackKey,
  }) {
    dynamic candidate = body;
    if (candidate is Map) {
      final map = Map<String, dynamic>.from(candidate);
      if (map.containsKey('data')) {
        candidate = map['data'];
        if (candidate is Map) {
          final inner = Map<String, dynamic>.from(candidate);
          if (inner['data'] is List) {
            candidate = inner['data'];
          } else if (fallbackKey != null && inner[fallbackKey] is List) {
            candidate = inner[fallbackKey];
          } else {
            for (final key in const <String>[
              'items',
              'books',
              'categories',
              'orders',
              'favorites',
              'notifications',
            ]) {
              if (inner[key] is List) {
                candidate = inner[key];
                break;
              }
            }
          }
        }
      } else if (fallbackKey != null && map[fallbackKey] is List) {
        candidate = map[fallbackKey];
      } else {
        for (final key in const <String>[
          'items',
          'books',
          'categories',
          'orders',
          'favorites',
          'notifications',
        ]) {
          if (map[key] is List) {
            candidate = map[key];
            break;
          }
        }
      }
    }

    if (candidate is List) {
      return candidate
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    throw const ApiException(
      type: ApiErrorType.unknown,
      message: 'Invalid server response format.',
    );
  }
}
