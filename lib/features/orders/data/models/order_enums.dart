import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';

/// Lifecycle states of a Kitabi borrowing order.
enum OrderStatus {
  preparing('preparing'),
  sent('sent'),
  received('received'),
  rejected('rejected');

  const OrderStatus(this.apiValue);

  final String apiValue;

  /// Normal forward progression steps rendered on the 3-step timeline stepper.
  static const List<OrderStatus> progressionSteps = <OrderStatus>[
    OrderStatus.preparing,
    OrderStatus.sent,
    OrderStatus.received,
  ];

  static OrderStatus fromValue(dynamic value) {
    final normalized = value?.toString().trim().toLowerCase();
    switch (normalized) {
      case 'sent':
        return OrderStatus.sent;
      case 'received':
        return OrderStatus.received;
      case 'rejected':
        return OrderStatus.rejected;
      case 'preparing':
      default:
        return OrderStatus.preparing;
    }
  }

  /// Zero-based progression index for timeline steppers (`0..2`, `-1` for rejected).
  int get stepIndex => switch (this) {
    OrderStatus.preparing => 0,
    OrderStatus.sent => 1,
    OrderStatus.received => 2,
    OrderStatus.rejected => -1,
  };

  /// Localized display label using the active [AppLocalizations].
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    OrderStatus.preparing => l10n.orderStatusPreparing,
    OrderStatus.sent => l10n.orderStatusSent,
    OrderStatus.received => l10n.orderStatusReceived,
    OrderStatus.rejected => l10n.orderStatusRejected,
  };

  /// Resolves the semantic Phosphor icon representing this status.
  IconData get icon => switch (this) {
    OrderStatus.preparing => PhosphorIconsRegular.hourglassMedium,
    OrderStatus.sent => PhosphorIconsRegular.paperPlaneTilt,
    OrderStatus.received => PhosphorIconsRegular.checkCircle,
    OrderStatus.rejected => PhosphorIconsRegular.xCircle,
  };

  /// Theme-driven foreground status color from [KitabiPalette].
  Color statusColor(KitabiPalette palette) => switch (this) {
    OrderStatus.preparing => palette.warning,
    OrderStatus.sent => palette.info,
    OrderStatus.received => palette.success,
    OrderStatus.rejected => palette.error,
  };

  /// Theme-driven soft badge background color from [KitabiPalette].
  Color statusSoftColor(KitabiPalette palette) => switch (this) {
    OrderStatus.preparing => palette.warningSoft,
    OrderStatus.sent => palette.infoSoft,
    OrderStatus.received => palette.successSoft,
    OrderStatus.rejected => palette.errorSoft,
  };
}

/// Payment settlement status for a borrowing order.
enum PaymentStatus {
  unpaid('unpaid'),
  paid('paid');

  const PaymentStatus(this.apiValue);

  final String apiValue;

  static PaymentStatus fromValue(dynamic value) {
    final normalized = value?.toString().trim().toLowerCase();
    if (normalized == 'paid') {
      return PaymentStatus.paid;
    }
    return PaymentStatus.unpaid;
  }

  String localizedLabel(AppLocalizations l10n) => switch (this) {
    PaymentStatus.unpaid => l10n.paymentStatusUnpaid,
    PaymentStatus.paid => l10n.paymentStatusPaid,
  };

  Color statusColor(KitabiPalette palette) => switch (this) {
    PaymentStatus.unpaid => palette.warning,
    PaymentStatus.paid => palette.success,
  };

  Color statusSoftColor(KitabiPalette palette) => switch (this) {
    PaymentStatus.unpaid => palette.warningSoft,
    PaymentStatus.paid => palette.successSoft,
  };
}

/// Customer's selected payment method for a borrowing order.
enum OrderPaymentMethod {
  cashOnDelivery('cash_on_delivery'),
  electronicShamCash('sham_cash'),
  wallet('wallet');

  const OrderPaymentMethod(this.apiValue);

  final String apiValue;

  static OrderPaymentMethod fromValue(
    dynamic value, {
    String? fallbackPaymentInfo,
  }) {
    final normalized = value?.toString().trim().toLowerCase();
    if (normalized == 'wallet') {
      return OrderPaymentMethod.wallet;
    }
    if (normalized == 'sham_cash' ||
        normalized == 'shamcash' ||
        normalized == 'electronic' ||
        normalized == 'electronic_sham_cash') {
      return OrderPaymentMethod.electronicShamCash;
    }
    if (normalized == 'cash_on_delivery' || normalized == 'cod') {
      return OrderPaymentMethod.cashOnDelivery;
    }

    final fallback = fallbackPaymentInfo?.trim().toLowerCase() ?? '';
    if (fallback.contains('محفظ') || fallback.contains('wallet')) {
      return OrderPaymentMethod.wallet;
    }
    if (fallback.contains('شام كاش') ||
        fallback.contains('sham cash') ||
        fallback.contains('shamcash') ||
        fallback.contains('إلكتروني') ||
        fallback.contains('الكتروني') ||
        fallback.contains('electronic')) {
      return OrderPaymentMethod.electronicShamCash;
    }
    return OrderPaymentMethod.cashOnDelivery;
  }

  bool get isElectronic => this == OrderPaymentMethod.electronicShamCash;
  bool get isWallet => this == OrderPaymentMethod.wallet;

  String localizedLabel(AppLocalizations l10n) => switch (this) {
    OrderPaymentMethod.cashOnDelivery => l10n.paymentMethodCodTitle,
    OrderPaymentMethod.electronicShamCash => l10n.paymentMethodShamCashTitle,
    OrderPaymentMethod.wallet => l10n.paymentMethodWalletTitle,
  };

  IconData get icon => switch (this) {
    OrderPaymentMethod.cashOnDelivery => PhosphorIconsRegular.money,
    OrderPaymentMethod.electronicShamCash => PhosphorIconsRegular.qrCode,
    OrderPaymentMethod.wallet => PhosphorIconsRegular.wallet,
  };
}
