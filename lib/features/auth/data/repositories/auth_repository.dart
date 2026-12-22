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

  Future<void> logout();
}
