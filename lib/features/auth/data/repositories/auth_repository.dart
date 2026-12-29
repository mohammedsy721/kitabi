import '../models/password_reset_models.dart';
import '../models/user_model.dart';

/// Authentication and profile management contract shared by mock and
/// Laravel Sanctum remote implementations.
abstract interface class AuthRepository {
  Future<UserModel> login({
    required String phone,
    required String password,
  });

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

  /// Step 1 of OTP-verified registration: validates fields & dispatches a
  /// 6-digit OTP to [phone] (`POST /api/register/send-otp`).
  Future<OtpRequestResult> requestRegistrationOtp({
    required String name,
    required String phone,
    required String password,
  });

  /// Step 2 of OTP-verified registration: verifies [otp] and finalizes the
  /// Borrower account WITHOUT automatically starting an authenticated session,
  /// so the user proceeds to `LoginScreen` to sign in (`POST /api/register/verify-otp`).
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

  Future<OtpRequestResult> requestPasswordResetOtp({
    required String phone,
  });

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
