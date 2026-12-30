// واجهة مستودع المصادقة

import '../models/password_reset_models.dart';
import '../models/user_model.dart';

abstract interface class AuthRepository {
  Future<UserModel> login({required String phone, required String password});

  Future<UserModel> register({
    required String name,
    required String phone,
    required String password,
    UserRole role = UserRole.borrower,
    String? location,
    String? paymentInfo,
    double? latitude,
    double? longitude,
  });

  Future<OtpRequestResult> requestRegistrationOtp({
    required String name,
    required String phone,
    required String password,
  });

  Future<UserModel> verifyRegistrationOtp({
    required String name,
    required String phone,
    required String password,
    required String otp,
  });

  Future<UserModel?> getCurrentUser();

  Future<UserModel> updateProfile({
    required String name,
    String? location,
    String? paymentInfo,
    double? latitude,
    double? longitude,
    bool clearCoordinates = false,
    String? shamCashImageUrl,
    bool clearShamCashImage = false,
  });

  Future<OtpRequestResult> requestPasswordResetOtp({required String phone});

  Future<OtpVerificationResult> verifyPasswordResetOtp({
    required String phone,
    required String otp,
  });

  Future<void> resetPassword({
    required String phone,
    required String otp,
    required String newPassword,
    String? resetToken,
  });

  Future<void> logout();
}
