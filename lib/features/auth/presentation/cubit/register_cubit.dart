// إدارة إنشاء حساب الزبون والتحقق عبر OTP

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/repositories/auth_repository.dart';
import 'register_state.dart';

class RegisterCubit extends Cubit<RegisterState> {
  RegisterCubit({
    required AuthRepository authRepository,
    LocaleCodeProvider? localeProvider,
  }) : _authRepository = authRepository,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode),
       super(const RegisterState());

  final AuthRepository _authRepository;
  final LocaleCodeProvider _localeProvider;
  Timer? _resendTimer;

  Future<bool> sendRegistrationOtp({
    required String name,
    required String phone,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final trimmedPhone = phone.trim();

    emit(
      state.copyWith(
        name: trimmedName,
        phone: trimmedPhone,
        password: password,
        isLoading: true,
        isOtpVerified: false,
        clearError: true,
        clearFieldErrors: true,
        clearInfo: true,
      ),
    );

    try {
      final result = await _authRepository.requestRegistrationOtp(
        name: trimmedName,
        phone: trimmedPhone,
        password: password,
      );
      if (isClosed) return false;

      _startResendCooldown(result.resendAfterSeconds);
      emit(
        state.copyWith(
          step: RegisterStep.verifyOtp,
          name: trimmedName,
          phone: trimmedPhone,
          password: password,
          resendSecondsRemaining: result.resendAfterSeconds,
          isLoading: false,
          isOtpVerified: false,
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
      final result = await _authRepository.requestRegistrationOtp(
        name: state.name,
        phone: state.phone,
        password: state.password,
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

  Future<bool> verifyOtp(String otp) async {
    final trimmedOtp = otp.trim();
    emit(
      state.copyWith(
        isLoading: true,
        clearError: true,
        clearFieldErrors: true,
        clearInfo: true,
      ),
    );

    try {
      await _authRepository.verifyRegistrationOtp(
        name: state.name,
        phone: state.phone,
        password: state.password,
        otp: trimmedOtp,
      );
      if (isClosed) return false;

      _resendTimer?.cancel();
      emit(
        state.copyWith(
          isLoading: false,
          resendSecondsRemaining: 0,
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

  void goBackToDetails() {
    _resendTimer?.cancel();
    emit(
      state.copyWith(
        step: RegisterStep.enterDetails,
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
