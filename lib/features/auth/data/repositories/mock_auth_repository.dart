import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/mock/mock_database.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../models/user_model.dart';
import 'auth_repository.dart';

/// In-memory & locally persisted mock implementation of [AuthRepository].
///
/// Mirrors Laravel Sanctum's token lifecycle via [FlutterSecureStorage] and
/// simulates realistic network latency so UI loading states behave faithfully.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({
    MockDatabase? database,
    FlutterSecureStorage? secureStorage,
    LocaleCodeProvider? localeProvider,
    this.simulatedDelay = const Duration(milliseconds: 600),
  })  : _database = database ?? MockDatabase.instance,
        _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _localeProvider =
            localeProvider ?? (() => AppConfig.defaultLocaleCode);

  static const String _tokenPrefix = 'mock_sanctum_token_';

  final MockDatabase _database;
  final FlutterSecureStorage _secureStorage;
  final LocaleCodeProvider _localeProvider;
  final Duration simulatedDelay;

  String _normalizePhone(String input) =>
      input.replaceAll(RegExp(r'\s+'), '').trim();

  Future<void> _hydrateMockUsers() async {
    _database.ensureSeeded();
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = prefs.getString(AppConfig.mockUsersStorageKey);
      if (encoded == null || encoded.isEmpty) return;

      final decoded = jsonDecode(encoded);
      if (decoded is! List) return;

      final merged = <int, Map<String, dynamic>>{
        for (final entry in _database.users.value)
          (entry['id'] as int): Map<String, dynamic>.from(entry),
      };
      for (final item in decoded) {
        if (item is Map<String, dynamic> && item['id'] is int) {
          merged[item['id'] as int] = Map<String, dynamic>.from(item);
        }
      }
      _database.users.value = merged.values.toList();
    } catch (_) {
      // Ignore storage errors gracefully and retain seeded users in memory.
    }
  }

  Future<void> _persistMockUsers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        AppConfig.mockUsersStorageKey,
        jsonEncode(_database.users.value),
      );
    } catch (_) {
      // Non-fatal in mock mode.
    }
  }

  @override
  Future<UserModel> login({
    required String phone,
    required String password,
  }) async {
    await Future<void>.delayed(simulatedDelay);
    await _hydrateMockUsers();

    final normalizedPhone = _normalizePhone(phone);
    final match = _database.users.value.where((record) {
      return _normalizePhone(record['phone']?.toString() ?? '') ==
              normalizedPhone &&
          record['password'] == password;
    }).firstOrNull;

    if (match == null) {
      throw ApiException(
        type: ApiErrorType.unauthorized,
        statusCode: 401,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_invalid_credentials',
        ),
      );
    }

    final user = UserModel.fromJson(match);
    _database.currentUser.value = Map<String, dynamic>.from(match);
    await _secureStorage.write(
      key: AppConfig.secureTokenKey,
      value: '$_tokenPrefix${user.id}',
    );
    return user;
  }

  @override
  Future<UserModel> register({
    required String name,
    required String phone,
    required String password,
    UserRole role = UserRole.borrower,
    String? location,
    String? paymentInfo,
    double? latitude,
    double? longitude,
  }) async {
    await Future<void>.delayed(simulatedDelay);
    await _hydrateMockUsers();

    final normalizedPhone = _normalizePhone(phone);
    final exists = _database.users.value.any(
      (record) =>
          _normalizePhone(record['phone']?.toString() ?? '') == normalizedPhone,
    );

    if (exists) {
      final message = AppLocalizations.translateForLocale(
        _localeProvider(),
        'error_phone_already_registered',
      );
      throw ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: message,
        fieldErrors: <String, List<String>>{
          'phone': <String>[message],
        },
      );
    }

    final nextId = _database.users.value.fold<int>(
          0,
          (maxId, item) => (item['id'] as int) > maxId ? item['id'] as int : maxId,
        ) +
        1;

    final normalizedLocation = location?.trim();
    final normalizedPayment = paymentInfo?.trim();

    final newRecord = <String, dynamic>{
      'id': nextId,
      'name': name.trim(),
      'phone': normalizedPhone,
      'password': password,
      'role': role.apiValue,
      'location': (normalizedLocation == null || normalizedLocation.isEmpty)
          ? null
          : normalizedLocation,
      'payment_info': (normalizedPayment == null || normalizedPayment.isEmpty)
          ? null
          : normalizedPayment,
      'latitude': latitude,
      'longitude': longitude,
      'avatar_url': null,
      'created_at': DateTime.now().toIso8601String(),
    };

    _database.users.value = <Map<String, dynamic>>[
      ..._database.users.value,
      newRecord,
    ];
    _database.currentUser.value = Map<String, dynamic>.from(newRecord);

    await _persistMockUsers();
    await _secureStorage.write(
      key: AppConfig.secureTokenKey,
      value: '$_tokenPrefix$nextId',
    );

    return UserModel.fromJson(newRecord);
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final token = await _secureStorage.read(key: AppConfig.secureTokenKey);
    if (token == null || !token.startsWith(_tokenPrefix)) {
      return null;
    }

    final userId = int.tryParse(token.substring(_tokenPrefix.length));
    if (userId == null) {
      await _secureStorage.delete(key: AppConfig.secureTokenKey);
      return null;
    }

    await _hydrateMockUsers();
    final match = _database.users.value
        .where((record) => record['id'] == userId)
        .firstOrNull;

    if (match == null) {
      await _secureStorage.delete(key: AppConfig.secureTokenKey);
      _database.currentUser.value = null;
      return null;
    }

    _database.currentUser.value = Map<String, dynamic>.from(match);
    return UserModel.fromJson(match);
  }

  @override
  Future<UserModel> updateProfile({
    required String name,
    String? location,
    String? paymentInfo,
    double? latitude,
    double? longitude,
    bool clearCoordinates = false,
    String? shamCashImageUrl,
    bool clearShamCashImage = false,
  }) async {
    await Future<void>.delayed(simulatedDelay);
    await _hydrateMockUsers();

    final current = _database.currentUser.value ??
        (await getCurrentUser())?.toJson();
    if (current == null) {
      throw ApiException(
        type: ApiErrorType.unauthorized,
        statusCode: 401,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_unauthorized',
        ),
      );
    }

    final userId = current['id'] as int;
    Map<String, dynamic>? updatedRecord;

    final normalizedLocation = location?.trim();
    final normalizedPayment = paymentInfo?.trim();
    final normalizedShamCash = shamCashImageUrl?.trim();

    final updatedUsers = _database.users.value.map((record) {
      if (record['id'] != userId) return record;
      updatedRecord = <String, dynamic>{
        ...record,
        'name': name.trim(),
        'location': (normalizedLocation == null || normalizedLocation.isEmpty)
            ? null
            : normalizedLocation,
        'payment_info':
            (normalizedPayment == null || normalizedPayment.isEmpty)
                ? null
                : normalizedPayment,
        'latitude':
            clearCoordinates ? null : (latitude ?? record['latitude']),
        'longitude':
            clearCoordinates ? null : (longitude ?? record['longitude']),
        'sham_cash_image_url': clearShamCashImage
            ? null
            : ((normalizedShamCash != null && normalizedShamCash.isNotEmpty)
                  ? normalizedShamCash
                  : record['sham_cash_image_url']),
      };
      return updatedRecord!;
    }).toList();

    if (updatedRecord == null) {
      throw ApiException(
        type: ApiErrorType.notFound,
        statusCode: 404,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_not_found',
        ),
      );
    }

    _database.users.value = updatedUsers;
    _database.currentUser.value = Map<String, dynamic>.from(updatedRecord!);
    await _persistMockUsers();

    return UserModel.fromJson(updatedRecord!);
  }

  @override
  Future<void> logout() async {
    await Future<void>.delayed(
      simulatedDelay > const Duration(milliseconds: 250)
          ? const Duration(milliseconds: 250)
          : simulatedDelay,
    );
    _database.currentUser.value = null;
    await _secureStorage.delete(key: AppConfig.secureTokenKey);
  }
}
