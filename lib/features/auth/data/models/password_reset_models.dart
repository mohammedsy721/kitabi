import 'package:equatable/equatable.dart';

import '../../../../core/utils/json_parsers.dart';

/// Response payload returned by `POST /api/register/send-otp` or
/// `POST /api/forgot-password` when requesting a server-side 6-digit OTP code.
///
/// For security, OTP codes are delivered exclusively on the backend and are
/// never parsed, stored, or surfaced in the Flutter client.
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
  List<Object?> get props => [
        message,
        expiresInSeconds,
        resendAfterSeconds,
      ];
}

/// Response payload returned by `POST /api/verify-otp` once Laravel validates
/// the user's 6-digit OTP code.
class OtpVerificationResult extends Equatable {
  const OtpVerificationResult({
    required this.message,
    this.resetToken,
  });

  final String message;

  /// Short-lived single-use cryptographic reset token returned by Laravel to
  /// authorize the subsequent `POST /api/reset-password` call.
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
