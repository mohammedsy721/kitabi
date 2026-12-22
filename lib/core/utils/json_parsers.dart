/// Defensive JSON type coercion helpers for Laravel REST API payloads.
///
/// Safely normalizes Laravel `decimal` strings (e.g. `"15.50"`), numeric IDs
/// encoded as strings or numbers, booleans encoded as `0`/`1`/`"true"`, and
/// ISO-8601 date strings.
abstract final class JsonParsers {
  static int parseInt(dynamic value, [int fallback = 0]) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    final raw = value?.toString().trim();
    if (raw == null || raw.isEmpty) return fallback;
    return int.tryParse(raw) ?? double.tryParse(raw)?.toInt() ?? fallback;
  }

  static double parseDouble(dynamic value, [double fallback = 0.0]) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    final raw = value?.toString().trim();
    if (raw == null || raw.isEmpty) return fallback;
    return double.tryParse(raw) ?? fallback;
  }

  static double? parseNullableDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    final raw = value.toString().trim();
    if (raw.isEmpty) return null;
    return double.tryParse(raw);
  }

  static bool parseBool(dynamic value, [bool fallback = false]) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    final raw = value?.toString().trim().toLowerCase();
    if (raw == null || raw.isEmpty) return fallback;
    if (raw == 'true' || raw == '1' || raw == 'yes') return true;
    if (raw == 'false' || raw == '0' || raw == 'no') return false;
    return fallback;
  }

  static DateTime parseDateTime(dynamic value, {DateTime? fallback}) {
    if (value is DateTime) return value;
    final raw = value?.toString().trim();
    if (raw != null && raw.isNotEmpty) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) return parsed;
    }
    return fallback ?? DateTime.now();
  }
}
