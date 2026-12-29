import 'package:equatable/equatable.dart';

/// Sequential steps of the Laravel-ready OTP customer registration workflow.
enum RegisterStep {
  enterDetails,
  verifyOtp,
}

/// Immutable state for [RegisterCubit].
class RegisterState extends Equatable {
  const RegisterState({
    this.step = RegisterStep.enterDetails,
    this.name = '',
    this.phone = '',
    this.password = '',
    this.resendSecondsRemaining = 0,
    this.isLoading = false,
    this.isResending = false,
    this.isOtpVerified = false,
    this.errorMessage,
    this.fieldErrors,
    this.infoMessage,
  });

  final RegisterStep step;
  final String name;
  final String phone;
  final String password;
  final int resendSecondsRemaining;
  final bool isLoading;
  final bool isResending;
  final bool isOtpVerified;
  final String? errorMessage;
  final Map<String, List<String>>? fieldErrors;
  final String? infoMessage;

  bool get canResend =>
      resendSecondsRemaining <= 0 &&
      !isResending &&
      !isLoading &&
      !isOtpVerified;

  String? fieldError(String field) {
    final list = fieldErrors?[field];
    if (list == null || list.isEmpty) return null;
    return list.first;
  }

  RegisterState copyWith({
    RegisterStep? step,
    String? name,
    String? phone,
    String? password,
    int? resendSecondsRemaining,
    bool? isLoading,
    bool? isResending,
    bool? isOtpVerified,
    String? errorMessage,
    bool clearError = false,
    Map<String, List<String>>? fieldErrors,
    bool clearFieldErrors = false,
    String? infoMessage,
    bool clearInfo = false,
  }) {
    return RegisterState(
      step: step ?? this.step,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      resendSecondsRemaining:
          resendSecondsRemaining ?? this.resendSecondsRemaining,
      isLoading: isLoading ?? this.isLoading,
      isResending: isResending ?? this.isResending,
      isOtpVerified: isOtpVerified ?? this.isOtpVerified,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      fieldErrors:
          clearFieldErrors ? null : (fieldErrors ?? this.fieldErrors),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }

  @override
  List<Object?> get props => [
        step,
        name,
        phone,
        password,
        resendSecondsRemaining,
        isLoading,
        isResending,
        isOtpVerified,
        errorMessage,
        fieldErrors,
        infoMessage,
      ];
}
