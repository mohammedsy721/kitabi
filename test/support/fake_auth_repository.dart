import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kitabi/core/config/app_config.dart';
import 'package:kitabi/core/localization/app_localizations.dart';
import 'package:kitabi/core/network/api_exception.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/features/auth/data/models/password_reset_models.dart';
import 'package:kitabi/features/auth/data/models/user_model.dart';
import 'package:kitabi/features/auth/data/repositories/auth_repository.dart';

import 'test_memory_store.dart';

class _PendingMockOtp {
  const _PendingMockOtp({
    required this.code,
    required this.expiresAt,
    this.resetToken,
    this.attempts = 0,
    this.lockedUntil,
  });

  final String code;
  final DateTime expiresAt;
  final String? resetToken;
  final int attempts;
  final DateTime? lockedUntil;

  bool get isLocked =>
      lockedUntil != null && DateTime.now().isBefore(lockedUntil!);
}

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

  /// Deterministic demo OTP code surfaced gently in Demo Mode so reviewers and
  /// tests can complete the full Forgot Password -> OTP -> Reset flow offline.
  static const String demoOtpCode = '123456';

  final Map<String, _PendingMockOtp> _pendingOtps =
      <String, _PendingMockOtp>{};
  final Map<String, _PendingMockOtp> _pendingRegisterOtps =
      <String, _PendingMockOtp>{};

  final MockDatabase _database;
  final FlutterSecureStorage _secureStorage;
  final LocaleCodeProvider _localeProvider;
  final Duration simulatedDelay;

  String _normalizePhone(String input) =>
      input.replaceAll(RegExp(r'\s+'), '').trim();

  static const String _mockUsersKey = 'kitabi_test_users_v1';

  Future<void> _hydrateMockUsers() async {
    _database.ensureSeeded();
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = prefs.getString(_mockUsersKey);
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
        _mockUsersKey,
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
      // Single-library architecture: public registration always creates a Customer/Borrower.
      'role': UserRole.borrower.apiValue,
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
  Future<OtpRequestResult> requestRegistrationOtp({
    required String name,
    required String phone,
    required String password,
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

    _pendingRegisterOtps[normalizedPhone] = _PendingMockOtp(
      code: demoOtpCode,
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
    );

    return OtpRequestResult(
      message: AppLocalizations.translateForLocale(
        _localeProvider(),
        'auth_otp_sent_toast',
      ),
      expiresInSeconds: 300,
      resendAfterSeconds: 60,
    );
  }

  @override
  Future<UserModel> verifyRegistrationOtp({
    required String name,
    required String phone,
    required String password,
    required String otp,
  }) async {
    await Future<void>.delayed(simulatedDelay);
    await _hydrateMockUsers();

    final normalizedPhone = _normalizePhone(phone);
    final pending = _pendingRegisterOtps[normalizedPhone];
    if (pending != null && pending.isLocked) {
      throw ApiException(
        type: ApiErrorType.tooManyRequests,
        statusCode: 429,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_too_many_requests',
        ),
      );
    }
    final isValid =
        pending != null &&
        pending.code == otp.trim() &&
        DateTime.now().isBefore(pending.expiresAt);

    if (!isValid) {
      if (pending != null) {
        final nextAttempts = pending.attempts + 1;
        if (nextAttempts >= 5) {
          _pendingRegisterOtps[normalizedPhone] = _PendingMockOtp(
            code: '__LOCKED__',
            expiresAt: pending.expiresAt,
            attempts: nextAttempts,
            lockedUntil: DateTime.now().add(const Duration(minutes: 15)),
          );
          throw ApiException(
            type: ApiErrorType.tooManyRequests,
            statusCode: 429,
            message: AppLocalizations.translateForLocale(
              _localeProvider(),
              'error_too_many_requests',
            ),
          );
        }
        _pendingRegisterOtps[normalizedPhone] = _PendingMockOtp(
          code: pending.code,
          expiresAt: pending.expiresAt,
          attempts: nextAttempts,
        );
      }
      final message = AppLocalizations.translateForLocale(
        _localeProvider(),
        'auth_error_otp_invalid',
      );
      throw ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: message,
        fieldErrors: <String, List<String>>{
          'otp': <String>[message],
        },
      );
    }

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

    final newRecord = <String, dynamic>{
      'id': nextId,
      'name': name.trim(),
      'phone': normalizedPhone,
      'password': password,
      'role': UserRole.borrower.apiValue,
      'location': null,
      'payment_info': null,
      'latitude': null,
      'longitude': null,
      'avatar_url': null,
      'created_at': DateTime.now().toIso8601String(),
    };

    _database.users.value = <Map<String, dynamic>>[
      ..._database.users.value,
      newRecord,
    ];
    _pendingRegisterOtps.remove(normalizedPhone);
    await _persistMockUsers();

    // Intentionally do NOT persist a login token so the user lands on
    // LoginScreen to sign in with their newly verified account.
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
  Future<OtpRequestResult> requestPasswordResetOtp({
    required String phone,
  }) async {
    await Future<void>.delayed(simulatedDelay);
    await _hydrateMockUsers();

    final normalizedPhone = _normalizePhone(phone);
    final match = _database.users.value
        .where(
          (record) =>
              _normalizePhone(record['phone']?.toString() ?? '') ==
              normalizedPhone,
        )
        .firstOrNull;

    if (match == null) {
      final message = AppLocalizations.translateForLocale(
        _localeProvider(),
        'auth_error_phone_not_found',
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

    _pendingOtps[normalizedPhone] = _PendingMockOtp(
      code: demoOtpCode,
      expiresAt: DateTime.now().add(const Duration(minutes: 5)),
    );

    return OtpRequestResult(
      message: AppLocalizations.translateForLocale(
        _localeProvider(),
        'auth_otp_sent_toast',
      ),
      expiresInSeconds: 300,
      resendAfterSeconds: 60,
    );
  }

  @override
  Future<OtpVerificationResult> verifyPasswordResetOtp({
    required String phone,
    required String otp,
  }) async {
    await Future<void>.delayed(simulatedDelay);
    final normalizedPhone = _normalizePhone(phone);
    final trimmedOtp = otp.trim();
    final pending = _pendingOtps[normalizedPhone];

    if (pending != null && pending.isLocked) {
      throw ApiException(
        type: ApiErrorType.tooManyRequests,
        statusCode: 429,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_too_many_requests',
        ),
      );
    }

    final isValid =
        pending != null &&
        pending.code == trimmedOtp &&
        DateTime.now().isBefore(pending.expiresAt);

    if (!isValid) {
      if (pending != null) {
        final nextAttempts = pending.attempts + 1;
        if (nextAttempts >= 5) {
          _pendingOtps[normalizedPhone] = _PendingMockOtp(
            code: '__LOCKED__',
            expiresAt: pending.expiresAt,
            attempts: nextAttempts,
            lockedUntil: DateTime.now().add(const Duration(minutes: 15)),
          );
          throw ApiException(
            type: ApiErrorType.tooManyRequests,
            statusCode: 429,
            message: AppLocalizations.translateForLocale(
              _localeProvider(),
              'error_too_many_requests',
            ),
          );
        }
        _pendingOtps[normalizedPhone] = _PendingMockOtp(
          code: pending.code,
          expiresAt: pending.expiresAt,
          attempts: nextAttempts,
        );
      }
      final message = AppLocalizations.translateForLocale(
        _localeProvider(),
        'auth_error_otp_invalid',
      );
      throw ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: message,
        fieldErrors: <String, List<String>>{
          'otp': <String>[message],
        },
      );
    }

    final resetToken =
        'mock_reset_${normalizedPhone}_${DateTime.now().millisecondsSinceEpoch}';
    _pendingOtps[normalizedPhone] = _PendingMockOtp(
      code: pending.code,
      expiresAt: pending.expiresAt,
      resetToken: resetToken,
    );

    return OtpVerificationResult(
      message: 'OTP verified.',
      resetToken: resetToken,
    );
  }

  @override
  Future<void> resetPassword({
    required String phone,
    required String otp,
    required String newPassword,
    String? resetToken,
  }) async {
    await Future<void>.delayed(simulatedDelay);
    await _hydrateMockUsers();

    final normalizedPhone = _normalizePhone(phone);
    final pending = _pendingOtps[normalizedPhone];
    final tokenMatches =
        pending != null &&
        !pending.isLocked &&
        DateTime.now().isBefore(pending.expiresAt) &&
        pending.code == otp.trim() &&
        pending.resetToken != null &&
        resetToken != null &&
        pending.resetToken == resetToken.trim();

    if (!tokenMatches) {
      final message = AppLocalizations.translateForLocale(
        _localeProvider(),
        'auth_error_otp_invalid',
      );
      throw ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: message,
        fieldErrors: <String, List<String>>{
          'otp': <String>[message],
        },
      );
    }

    if (newPassword.length < 6) {
      final message = AppLocalizations.translateForLocale(
        _localeProvider(),
        'auth_error_password_short',
      );
      throw ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: message,
        fieldErrors: <String, List<String>>{
          'password': <String>[message],
        },
      );
    }

    var found = false;
    final updatedUsers = _database.users.value.map((record) {
      if (_normalizePhone(record['phone']?.toString() ?? '') !=
          normalizedPhone) {
        return record;
      }
      found = true;
      return <String, dynamic>{
        ...record,
        'password': newPassword,
      };
    }).toList();

    if (!found) {
      throw ApiException(
        type: ApiErrorType.notFound,
        statusCode: 404,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'auth_error_phone_not_found',
        ),
      );
    }

    _database.users.value = updatedUsers;
    _pendingOtps.remove(normalizedPhone);
    await _persistMockUsers();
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
