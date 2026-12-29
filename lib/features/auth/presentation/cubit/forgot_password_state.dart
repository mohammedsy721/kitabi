import 'package:equatable/equatable.dart';

/// Sequential steps of the Laravel-ready OTP password recovery workflow.
enum ForgotPasswordStep {
  enterPhone,
  verifyOtp,
  resetPassword,
}

/// Immutable state for [ForgotPasswordCubit].
class ForgotPasswordState extends Equatable {
  const ForgotPasswordState({
    this.step = ForgotPasswordStep.enterPhone,
    this.phone = '',
    this.otp = '',
    this.resetToken,
    this.resendSecondsRemaining = 0,
    this.isLoading = false,
    this.isResending = false,
    this.isOtpVerified = false,
    this.isCompleted = false,
    this.errorMessage,
    this.fieldErrors,
    this.infoMessage,
  });

  final ForgotPasswordStep step;
  final String phone;
  final String otp;
  final String? resetToken;
  final int resendSecondsRemaining;
  final bool isLoading;
  final bool isResending;
  final bool isOtpVerified;
  final bool isCompleted;
  final String? errorMessage;
  final Map<String, List<String>>? fieldErrors;
  final String? infoMessage;

  bool get canResend => resendSecondsRemaining <= 0 && !isResending && !isLoading;

  String? fieldError(String field) {
    final list = fieldErrors?[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  ForgotPasswordState copyWith({
    ForgotPasswordStep? step,
    String? phone,
    String? otp,
    String? resetToken,
    bool clearResetToken = false,
    int? resendSecondsRemaining,
    bool? isLoading,
    bool? isResending,
    bool? isOtpVerified,
    bool? isCompleted,
    String? errorMessage,
    bool clearError = false,
    Map<String, List<String>>? fieldErrors,
    bool clearFieldErrors = false,
    String? infoMessage,
    bool clearInfo = false,
  }) {
    return ForgotPasswordState(
      step: step ?? this.step,
      phone: phone ?? this.phone,
      otp: otp ?? this.otp,
      resetToken: clearResetToken ? null : (resetToken ?? this.resetToken),
      resendSecondsRemaining:
          resendSecondsRemaining ?? this.resendSecondsRemaining,
      isLoading: isLoading ?? this.isLoading,
      isResending: isResending ?? this.isResending,
      isOtpVerified: isOtpVerified ?? this.isOtpVerified,
      isCompleted: isCompleted ?? this.isCompleted,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      fieldErrors:
          clearFieldErrors ? null : (fieldErrors ?? this.fieldErrors),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }

  @override
  List<Object?> get props => [
        step,
        phone,
        otp,
        resetToken,
        resendSecondsRemaining,
        isLoading,
        isResending,
        isOtpVerified,
        isCompleted,
        errorMessage,
        fieldErrors,
        infoMessage,
      ];
}
