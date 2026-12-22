import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository.dart';
import 'auth_state.dart';

/// Coordinates Sanctum/Mock authentication, session restoration, profile
/// updates, and sign-out across the entire application.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required AuthRepository authRepository,
    required LocaleCodeProvider localeProvider,
    Future<void> Function()? onClearToken,
  }) : _authRepository = authRepository,
       _localeProvider = localeProvider,
       _onClearToken = onClearToken,
       super(const AuthInitial());

  final AuthRepository _authRepository;
  final LocaleCodeProvider _localeProvider;
  final Future<void> Function()? _onClearToken;

  /// Returns the currently active [UserModel], even while a profile mutation
  /// or logout transition is in progress.
  UserModel? get currentUser {
    final current = state;
    return switch (current) {
      Authenticated(:final user) => user,
      AuthLoading(:final previousUser) => previousUser,
      AuthError(:final previousUser) => previousUser,
      _ => null,
    };
  }

  bool get isAuthenticated => state is Authenticated;

  /// Restores the [Authenticated] state if a profile mutation failed while
  /// keeping [previousUser], so dismissed sheets leave no stale [AuthError].
  void restoreAuthenticatedIfNeeded() {
    final current = state;
    if (current is AuthError && current.previousUser != null) {
      emit(Authenticated(current.previousUser!));
    }
  }

  /// Restores an existing Sanctum/mock session if a valid token is stored.
  Future<void> checkAuthStatus() async {
    try {
      final user = await _authRepository.getCurrentUser();
      if (isClosed) return;
      if (user != null) {
        emit(Authenticated(user));
      } else {
        emit(const Unauthenticated());
      }
    } catch (_) {
      if (isClosed) return;
      emit(const Unauthenticated());
    }
  }

  /// Signs in using mobile [phone] and [password].
  Future<bool> login({
    required String phone,
    required String password,
  }) async {
    emit(const AuthLoading());
    try {
      final user = await _authRepository.login(
        phone: phone,
        password: password,
      );
      if (isClosed) return false;
      emit(Authenticated(user));
      return true;
    } on ApiException catch (error) {
      if (isClosed) return false;
      emit(AuthError(error.message, fieldErrors: error.fieldErrors));
      return false;
    } catch (_) {
      if (isClosed) return false;
      emit(
        AuthError(
          AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  /// Registers a new Borrower or Library Owner account via mobile [phone].
  Future<bool> register({
    required String name,
    required String phone,
    required String password,
    UserRole role = UserRole.borrower,
    String? location,
    String? paymentInfo,
    double? latitude,
    double? longitude,
  }) async {
    emit(const AuthLoading());
    try {
      final user = await _authRepository.register(
        name: name,
        phone: phone,
        password: password,
        role: role,
        location: location,
        paymentInfo: paymentInfo,
        latitude: latitude,
        longitude: longitude,
      );
      if (isClosed) return false;
      emit(Authenticated(user));
      return true;
    } on ApiException catch (error) {
      if (isClosed) return false;
      emit(AuthError(error.message, fieldErrors: error.fieldErrors));
      return false;
    } catch (_) {
      if (isClosed) return false;
      emit(
        AuthError(
          AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  /// Updates the active user's display name, delivery/library location,
  /// payment info, and optional real map coordinates.
  Future<bool> updateProfile({
    required String name,
    String? location,
    String? paymentInfo,
    double? latitude,
    double? longitude,
    bool clearCoordinates = false,
    String? shamCashImageUrl,
    bool clearShamCashImage = false,
  }) async {
    final activeUser = currentUser;
    emit(AuthLoading(previousUser: activeUser));
    try {
      final updated = await _authRepository.updateProfile(
        name: name,
        location: location,
        paymentInfo: paymentInfo,
        latitude: latitude,
        longitude: longitude,
        clearCoordinates: clearCoordinates,
        shamCashImageUrl: shamCashImageUrl,
        clearShamCashImage: clearShamCashImage,
      );
      if (isClosed) return false;
      emit(Authenticated(updated));
      return true;
    } on ApiException catch (error) {
      if (isClosed) return false;
      emit(
        AuthError(
          error.message,
          previousUser: activeUser,
          fieldErrors: error.fieldErrors,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) return false;
      emit(
        AuthError(
          AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
          previousUser: activeUser,
        ),
      );
      return false;
    }
  }

  /// Handles global `401 Unauthorized` session expiry from [DioClient]: clears
  /// stored credentials locally and emits [Unauthenticated] with a toast
  /// message so [GoRouter] redirects safely back to `/login`.
  Future<void> handleSessionExpired([String? customMessage]) async {
    if (isClosed || state is Unauthenticated) return;
    try {
      await _onClearToken?.call();
    } catch (_) {
      // Ignore storage cleanup failures during forced session reset.
    }
    if (isClosed) return;
    final localizedToast =
        (customMessage != null && customMessage.trim().isNotEmpty)
        ? customMessage.trim()
        : AppLocalizations.translateForLocale(
            _localeProvider(),
            'auth_session_expired_toast',
          );
    emit(Unauthenticated(sessionExpiredMessage: localizedToast));
  }

  /// Clears local Sanctum credentials cleanly without calling the remote
  /// `/logout` endpoint (used when switching servers or Demo <-> Live mode).
  Future<void> resetSession() async {
    try {
      await _onClearToken?.call();
    } catch (_) {
      // Ignore storage cleanup errors when resetting server configuration.
    }
    if (!isClosed && state is! Unauthenticated) {
      emit(const Unauthenticated());
    }
  }

  /// Clears token and resets session back to [Unauthenticated].
  Future<void> logout() async {
    final activeUser = currentUser;
    emit(AuthLoading(previousUser: activeUser));
    try {
      await _authRepository.logout();
    } catch (_) {
      // Ensure local sign-out completes cleanly even on transient network errors.
    } finally {
      if (!isClosed) {
        emit(const Unauthenticated());
      }
    }
  }
}
