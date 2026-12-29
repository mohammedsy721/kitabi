import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/repositories/auth_repository.dart';
import 'forgot_password_state.dart';

/// Coordinates the 3-step Forgot Password flow (`Phone` -> `6-Digit OTP` ->
/// `Reset Password`) against the Laravel Sanctum REST API.
class ForgotPasswordCubit extends Cubit<ForgotPasswordState> {
  ForgotPasswordCubit({
    required AuthRepository authRepository,
    LocaleCodeProvider? localeProvider,
    String? initialPhone,
  })  : _authRepository = authRepository,
        _localeProvider =
            localeProvider ?? (() => AppConfig.defaultLocaleCode),
        super(
          ForgotPasswordState(phone: initialPhone?.trim() ?? ''),
        );

  final AuthRepository _authRepository;
  final LocaleCodeProvider _localeProvider;
  Timer? _resendTimer;

  /// Step 1: Requests an OTP code from `POST /api/forgot-password`.
  Future<bool> sendOtp(String phone) async {
    final trimmedPhone = phone.trim();
    emit(
      state.copyWith(
        phone: trimmedPhone,
        isLoading: true,
        clearError: true,
        clearFieldErrors: true,
        clearInfo: true,
      ),
    );

    try {
      final result = await _authRepository.requestPasswordResetOtp(
        phone: trimmedPhone,
      );
      if (isClosed) return false;

      _startResendCooldown(result.resendAfterSeconds);
      emit(
        state.copyWith(
          step: ForgotPasswordStep.verifyOtp,
          phone: trimmedPhone,
          otp: '',
          clearResetToken: true,
          resendSecondsRemaining: result.resendAfterSeconds,
          isLoading: false,
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: error.message,
          fieldErrors: error.fieldErrors,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  /// Resends a fresh OTP code once the cooldown timer reaches zero.
  Future<bool> resendOtp() async {
    if (!state.canResend || state.phone.isEmpty) return false;

    emit(
      state.copyWith(
        isResending: true,
        clearError: true,
        clearFieldErrors: true,
        clearInfo: true,
      ),
    );

    try {
      final result = await _authRepository.requestPasswordResetOtp(
        phone: state.phone,
      );
      if (isClosed) return false;

      _startResendCooldown(result.resendAfterSeconds);
      emit(
        state.copyWith(
          isResending: false,
          resendSecondsRemaining: result.resendAfterSeconds,
          infoMessage: result.message.isNotEmpty
              ? result.message
              : AppLocalizations.translateForLocale(
                  _localeProvider(),
                  'auth_otp_sent_toast',
                ),
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          isResending: false,
          errorMessage: error.message,
          fieldErrors: error.fieldErrors,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          isResending: false,
          errorMessage: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  /// Step 2: Verifies the 6-digit OTP via `POST /api/verify-otp`.
  Future<bool> verifyOtp(String otp) async {
    final trimmedOtp = otp.trim();
    emit(
      state.copyWith(
        otp: trimmedOtp,
        isLoading: true,
        clearError: true,
        clearFieldErrors: true,
        clearInfo: true,
      ),
    );

    try {
      final result = await _authRepository.verifyPasswordResetOtp(
        phone: state.phone,
        otp: trimmedOtp,
      );
      if (isClosed) return false;

      _resendTimer?.cancel();
      emit(
        state.copyWith(
          otp: trimmedOtp,
          resetToken: result.resetToken,
          clearResetToken: result.resetToken == null,
          resendSecondsRemaining: 0,
          isLoading: false,
          isOtpVerified: true,
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: error.message,
          fieldErrors: error.fieldErrors,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  /// Step 3: Persists the new password via `POST /api/reset-password`.
  Future<bool> submitNewPassword(String newPassword) async {
    emit(
      state.copyWith(
        isLoading: true,
        clearError: true,
        clearFieldErrors: true,
        clearInfo: true,
      ),
    );

    try {
      await _authRepository.resetPassword(
        phone: state.phone,
        otp: state.otp,
        newPassword: newPassword,
        resetToken: state.resetToken,
      );
      if (isClosed) return false;

      emit(
        state.copyWith(
          isLoading: false,
          isCompleted: true,
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: error.message,
          fieldErrors: error.fieldErrors,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  /// Advances from the OTP celebration view to Step 3 (Set New Password).
  void proceedToResetPassword() {
    if (state.step == ForgotPasswordStep.verifyOtp && state.isOtpVerified) {
      emit(
        state.copyWith(
          step: ForgotPasswordStep.resetPassword,
          isOtpVerified: false,
        ),
      );
    }
  }

  /// Returns to Step 1 so the user can edit their phone number.
  void goBackToPhone() {
    _resendTimer?.cancel();
    emit(
      state.copyWith(
        step: ForgotPasswordStep.enterPhone,
        otp: '',
        clearResetToken: true,
        resendSecondsRemaining: 0,
        isOtpVerified: false,
        clearError: true,
        clearFieldErrors: true,
        clearInfo: true,
      ),
    );
  }

  void clearInfoMessage() {
    if (state.infoMessage != null) {
      emit(state.copyWith(clearInfo: true));
    }
  }

  void _startResendCooldown(int seconds) {
    _resendTimer?.cancel();
    if (seconds <= 0) return;

    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (isClosed) {
        timer.cancel();
        return;
      }
      final next = state.resendSecondsRemaining - 1;
      if (next <= 0) {
        timer.cancel();
        emit(state.copyWith(resendSecondsRemaining: 0));
      } else {
        emit(state.copyWith(resendSecondsRemaining: next));
      }
    });
  }

  @override
  Future<void> close() {
    _resendTimer?.cancel();
    return super.close();
  }
}
