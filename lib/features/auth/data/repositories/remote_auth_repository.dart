import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../models/user_model.dart';
import 'auth_repository.dart';

/// Production Laravel Sanctum REST API implementation of [AuthRepository].
class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository({required DioClient dioClient}) : _dioClient = dioClient;

  final DioClient _dioClient;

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
    final response = await _dioClient.post<dynamic>(
      ApiEndpoints.register,
      data: <String, dynamic>{
        'name': name.trim(),
        'phone': phone.trim(),
        'password': password,
        'password_confirmation': password,
        'role': role.apiValue,
        if (location != null && location.trim().isNotEmpty)
          'location': location.trim(),
        if (paymentInfo != null && paymentInfo.trim().isNotEmpty)
          'payment_info': paymentInfo.trim(),
        'latitude': ?latitude,
        'longitude': ?longitude,
      },
    );

    return _handleAuthPayload(response.data);
  }

  @override
  Future<UserModel> login({
    required String phone,
    required String password,
  }) async {
    final response = await _dioClient.post<dynamic>(
      ApiEndpoints.login,
      data: <String, dynamic>{
        'phone': phone.trim(),
        'password': password,
      },
    );

    return _handleAuthPayload(response.data);
  }

  @override
  Future<UserModel?> getCurrentUser() async {
    final token = await _dioClient.readAuthToken();
    if (token == null || token.trim().isEmpty) {
      return null;
    }

    try {
      final response = await _dioClient.get<dynamic>(ApiEndpoints.user);
      final userMap = _extractUserMap(response.data);
      return UserModel.fromJson(userMap);
    } on ApiException catch (error) {
      if (error.type == ApiErrorType.unauthorized) {
        await _dioClient.clearAuthToken();
        return null;
      }
      rethrow;
    }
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
    final trimmedShamCash = shamCashImageUrl?.trim();
    final payload = <String, dynamic>{
      'name': name.trim(),
      'location': location?.trim(),
      'payment_info': paymentInfo?.trim(),
      if (clearCoordinates) ...{
        'latitude': null,
        'longitude': null,
      } else ...{
        'latitude': ?latitude,
        'longitude': ?longitude,
      },
      if (clearShamCashImage)
        'sham_cash_image_url': null
      else if (trimmedShamCash != null &&
          trimmedShamCash.isNotEmpty &&
          !AppConfig.isLocalFilePath(trimmedShamCash))
        'sham_cash_image_url': trimmedShamCash,
    };

    final Response<dynamic> response;
    if (!kIsWeb &&
        !clearShamCashImage &&
        trimmedShamCash != null &&
        AppConfig.isLocalFilePath(trimmedShamCash)) {
      final resolvedPath = AppConfig.toLocalFilePath(trimmedShamCash);
      final file = File(resolvedPath);
      final formFields = Map<String, dynamic>.from(payload)
        ..['_method'] = 'PUT';
      if (await file.exists()) {
        formFields['sham_cash_image'] = await MultipartFile.fromFile(
          resolvedPath,
        );
      }
      response = await _dioClient.post<dynamic>(
        ApiEndpoints.updateProfile,
        data: FormData.fromMap(formFields),
      );
    } else {
      response = await _dioClient.put<dynamic>(
        ApiEndpoints.updateProfile,
        data: payload,
      );
    }

    final userMap = _extractUserMap(response.data);
    return UserModel.fromJson(userMap);
  }

  @override
  Future<void> logout() async {
    try {
      await _dioClient.post<dynamic>(ApiEndpoints.logout);
    } on ApiException catch (error) {
      // Allow clean local sign-out even if server token was already revoked.
      if (error.type != ApiErrorType.unauthorized) {
        rethrow;
      }
    } finally {
      await _dioClient.clearAuthToken();
    }
  }

  Future<UserModel> _handleAuthPayload(dynamic raw) async {
    final payload = extractData(raw);
    final token = (payload['token'] ?? payload['access_token'])?.toString();
    if (token != null && token.trim().isNotEmpty) {
      await _dioClient.saveAuthToken(token.trim());
    }

    final userMap = _extractUserMap(payload);
    return UserModel.fromJson(userMap);
  }

  Map<String, dynamic> _extractUserMap(dynamic raw) {
    final map = extractData(raw, fallbackKey: 'user');
    return map;
  }
}
