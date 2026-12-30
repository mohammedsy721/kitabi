// نماذج استعادة كلمة المرور ورمز التحقق OTP

import 'package:equatable/equatable.dart';

import '../../../../core/utils/json_parsers.dart';

class OtpRequestResult extends Equatable {
  const OtpRequestResult({
    required this.message,
    this.expiresInSeconds = 300,
    this.resendAfterSeconds = 60,
  });

  final String message;
  final int expiresInSeconds;
  final int resendAfterSeconds;

  factory OtpRequestResult.fromJson(
    Map<String, dynamic> json, {
    String fallbackMessage = '',
  }) {
    final rawData = json['data'];
    final data = rawData is Map ? Map<String, dynamic>.from(rawData) : json;
    final rawMessage =
        (json['message'] ?? data['message'])?.toString().trim() ?? '';
    final expires = JsonParsers.parseInt(
      data['expires_in'] ?? data['expiresIn'] ?? json['expires_in'],
      300,
    );
    final resend = JsonParsers.parseInt(
      data['resend_after'] ?? data['resendAfter'] ?? json['resend_after'],
      60,
    );

    return OtpRequestResult(
      message: rawMessage.isNotEmpty ? rawMessage : fallbackMessage,
      expiresInSeconds: expires > 0 ? expires : 300,
      resendAfterSeconds: resend > 0 ? resend : 60,
    );
  }

  @override
  List<Object?> get props => [message, expiresInSeconds, resendAfterSeconds];
}

class OtpVerificationResult extends Equatable {
  const OtpVerificationResult({required this.message, this.resetToken});

  final String message;

  final String? resetToken;

  factory OtpVerificationResult.fromJson(
    Map<String, dynamic> json, {
    String fallbackMessage = '',
  }) {
    final rawData = json['data'];
    final data = rawData is Map ? Map<String, dynamic>.from(rawData) : json;
    final rawMessage =
        (json['message'] ?? data['message'])?.toString().trim() ?? '';
    final rawToken =
        (data['reset_token'] ??
                data['resetToken'] ??
                data['token'] ??
                json['reset_token'] ??
                json['resetToken'] ??
                json['token'])
            ?.toString()
            .trim();

    return OtpVerificationResult(
      message: rawMessage.isNotEmpty ? rawMessage : fallbackMessage,
      resetToken: (rawToken == null || rawToken.isEmpty) ? null : rawToken,
    );
  }

  @override
  List<Object?> get props => [message, resetToken];
}
