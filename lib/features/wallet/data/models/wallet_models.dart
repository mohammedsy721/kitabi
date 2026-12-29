import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/json_parsers.dart';

/// Lifecycle states of a customer wallet top-up request.
enum WalletTopupStatus {
  pending('pending'),
  approved('approved'),
  rejected('rejected');

  const WalletTopupStatus(this.apiValue);

  final String apiValue;

  static WalletTopupStatus fromValue(dynamic value) {
    final normalized = value?.toString().trim().toLowerCase();
    switch (normalized) {
      case 'approved':
        return WalletTopupStatus.approved;
      case 'rejected':
        return WalletTopupStatus.rejected;
      case 'pending':
      default:
        return WalletTopupStatus.pending;
    }
  }

  String localizedLabel(AppLocalizations l10n) => switch (this) {
    WalletTopupStatus.pending => l10n.walletStatusPending,
    WalletTopupStatus.approved => l10n.walletStatusApproved,
    WalletTopupStatus.rejected => l10n.walletStatusRejected,
  };

  IconData get icon => switch (this) {
    WalletTopupStatus.pending => PhosphorIconsRegular.hourglassMedium,
    WalletTopupStatus.approved => PhosphorIconsRegular.checkCircle,
    WalletTopupStatus.rejected => PhosphorIconsRegular.xCircle,
  };

  Color statusColor(KitabiPalette palette) => switch (this) {
    WalletTopupStatus.pending => palette.warning,
    WalletTopupStatus.approved => palette.success,
    WalletTopupStatus.rejected => palette.error,
  };

  Color statusSoftColor(KitabiPalette palette) => switch (this) {
    WalletTopupStatus.pending => palette.warningSoft,
    WalletTopupStatus.approved => palette.successSoft,
    WalletTopupStatus.rejected => palette.errorSoft,
  };
}

/// Type of recorded wallet ledger movement.
enum WalletTransactionType {
  topup('topup'),
  orderPayment('order_payment'),
  refund('refund');

  const WalletTransactionType(this.apiValue);

  final String apiValue;

  bool get isCredit =>
      this == WalletTransactionType.topup ||
      this == WalletTransactionType.refund;

  static WalletTransactionType fromValue(dynamic value) {
    final normalized = value?.toString().trim().toLowerCase();
    switch (normalized) {
      case 'order_payment':
        return WalletTransactionType.orderPayment;
      case 'refund':
        return WalletTransactionType.refund;
      case 'topup':
      default:
        return WalletTransactionType.topup;
    }
  }
}

/// Customer top-up request submitted via transfer to the Library Owner.
class WalletTopupRequestModel extends Equatable {
  const WalletTopupRequestModel({
    required this.id,
    required this.userId,
    required this.customerName,
    required this.customerPhone,
    required this.amount,
    required this.transferReference,
    required this.status,
    required this.createdAt,
    this.notes,
    this.rejectionReason,
    this.reviewedAt,
  });

  final int id;
  final int userId;
  final String customerName;
  final String customerPhone;
  final double amount;
  final String transferReference;
  final String? notes;
  final WalletTopupStatus status;
  final String? rejectionReason;
  final DateTime? reviewedAt;
  final DateTime createdAt;

  bool get isPending => status == WalletTopupStatus.pending;
  bool get hasRejectionReason =>
      rejectionReason != null && rejectionReason!.trim().isNotEmpty;

  factory WalletTopupRequestModel.fromJson(Map<String, dynamic> json) {
    final rawNotes = json['notes']?.toString().trim();
    final rawReason =
        (json['rejection_reason'] ?? json['rejectionReason'])?.toString().trim();
    final rawReviewed = json['reviewed_at'] ?? json['reviewedAt'];

    return WalletTopupRequestModel(
      id: JsonParsers.parseInt(json['id']),
      userId: JsonParsers.parseInt(json['user_id'] ?? json['userId']),
      customerName:
          (json['customer_name'] ?? json['customerName'] ?? '').toString().trim(),
      customerPhone:
          (json['customer_phone'] ?? json['customerPhone'] ?? '')
              .toString()
              .trim(),
      amount: JsonParsers.parseDouble(json['amount']),
      transferReference:
          (json['transfer_reference'] ?? json['transferReference'] ?? '')
              .toString()
              .trim(),
      notes: (rawNotes == null || rawNotes.isEmpty) ? null : rawNotes,
      status: WalletTopupStatus.fromValue(json['status']),
      rejectionReason:
          (rawReason == null || rawReason.isEmpty) ? null : rawReason,
      reviewedAt: rawReviewed == null
          ? null
          : JsonParsers.parseDateTime(rawReviewed),
      createdAt: JsonParsers.parseDateTime(
        json['created_at'] ?? json['createdAt'],
      ),
    );
  }

  WalletTopupRequestModel copyWith({
    WalletTopupStatus? status,
    String? rejectionReason,
    bool clearRejectionReason = false,
    DateTime? reviewedAt,
  }) {
    return WalletTopupRequestModel(
      id: id,
      userId: userId,
      customerName: customerName,
      customerPhone: customerPhone,
      amount: amount,
      transferReference: transferReference,
      notes: notes,
      status: status ?? this.status,
      rejectionReason: clearRejectionReason
          ? null
          : (rejectionReason ?? this.rejectionReason),
      reviewedAt: reviewedAt ?? this.reviewedAt,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    userId,
    customerName,
    customerPhone,
    amount,
    transferReference,
    notes,
    status,
    rejectionReason,
    reviewedAt,
    createdAt,
  ];
}

/// Immutable wallet financial audit log item.
class WalletTransactionModel extends Equatable {
  const WalletTransactionModel({
    required this.id,
    required this.type,
    required this.isCredit,
    required this.amount,
    required this.balanceAfter,
    required this.descriptionAr,
    required this.descriptionEn,
    required this.createdAt,
    this.reference,
  });

  final int id;
  final WalletTransactionType type;
  final bool isCredit;
  final double amount;
  final double balanceAfter;
  final String descriptionAr;
  final String descriptionEn;
  final String? reference;
  final DateTime createdAt;

  String localizedDescription(Locale locale) {
    if (locale.languageCode == 'ar') {
      return descriptionAr.isNotEmpty ? descriptionAr : descriptionEn;
    }
    return descriptionEn.isNotEmpty ? descriptionEn : descriptionAr;
  }

  factory WalletTransactionModel.fromJson(Map<String, dynamic> json) {
    final type = WalletTransactionType.fromValue(json['type']);
    final direction = json['direction']?.toString().trim().toLowerCase();
    final isCredit = direction != null
        ? direction == 'credit'
        : type.isCredit;
    final rawRef = json['reference']?.toString().trim();

    return WalletTransactionModel(
      id: JsonParsers.parseInt(json['id']),
      type: type,
      isCredit: isCredit,
      amount: JsonParsers.parseDouble(json['amount']),
      balanceAfter: JsonParsers.parseDouble(
        json['balance_after'] ?? json['balanceAfter'],
      ),
      descriptionAr:
          (json['description_ar'] ?? json['descriptionAr'] ?? '')
              .toString()
              .trim(),
      descriptionEn:
          (json['description_en'] ?? json['descriptionEn'] ?? '')
              .toString()
              .trim(),
      reference: (rawRef == null || rawRef.isEmpty) ? null : rawRef,
      createdAt: JsonParsers.parseDateTime(
        json['created_at'] ?? json['createdAt'],
      ),
    );
  }

  @override
  List<Object?> get props => [
    id,
    type,
    isCredit,
    amount,
    balanceAfter,
    descriptionAr,
    descriptionEn,
    reference,
    createdAt,
  ];
}

/// Complete customer wallet snapshot returned by `GET /api/wallet`.
class WalletSummaryModel extends Equatable {
  const WalletSummaryModel({
    required this.balance,
    this.ownerName,
    this.ownerPhone,
    this.ownerPaymentInfo,
    this.ownerShamCashImageUrl,
    this.topupRequests = const <WalletTopupRequestModel>[],
    this.transactions = const <WalletTransactionModel>[],
  });

  final double balance;
  final String? ownerName;
  final String? ownerPhone;
  final String? ownerPaymentInfo;
  final String? ownerShamCashImageUrl;
  final List<WalletTopupRequestModel> topupRequests;
  final List<WalletTransactionModel> transactions;

  String? get resolvedOwnerShamCashImageUrl =>
      AppConfig.resolveMediaUrl(ownerShamCashImageUrl);

  bool get hasOwnerShamCashImage =>
      resolvedOwnerShamCashImageUrl != null &&
      resolvedOwnerShamCashImageUrl!.isNotEmpty;

  factory WalletSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawRequests = json['topup_requests'] ?? json['topupRequests'];
    final requests = rawRequests is List
        ? rawRequests
              .whereType<Map<dynamic, dynamic>>()
              .map((m) => WalletTopupRequestModel.fromJson(
                    m.map((k, v) => MapEntry(k.toString(), v)),
                  ))
              .toList(growable: false)
        : const <WalletTopupRequestModel>[];

    final rawTx = json['transactions'];
    final transactions = rawTx is List
        ? rawTx
              .whereType<Map<dynamic, dynamic>>()
              .map((m) => WalletTransactionModel.fromJson(
                    m.map((k, v) => MapEntry(k.toString(), v)),
                  ))
              .toList(growable: false)
        : const <WalletTransactionModel>[];

    String? cleanStr(dynamic raw) {
      final s = raw?.toString().trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    return WalletSummaryModel(
      balance: JsonParsers.parseDouble(json['balance']),
      ownerName: cleanStr(json['owner_name'] ?? json['ownerName']),
      ownerPhone: cleanStr(json['owner_phone'] ?? json['ownerPhone']),
      ownerPaymentInfo: cleanStr(
        json['owner_payment_info'] ?? json['ownerPaymentInfo'],
      ),
      ownerShamCashImageUrl: cleanStr(
        json['owner_sham_cash_image_url'] ?? json['ownerShamCashImageUrl'],
      ),
      topupRequests: requests,
      transactions: transactions,
    );
  }

  WalletSummaryModel copyWith({
    double? balance,
    List<WalletTopupRequestModel>? topupRequests,
    List<WalletTransactionModel>? transactions,
  }) {
    return WalletSummaryModel(
      balance: balance ?? this.balance,
      ownerName: ownerName,
      ownerPhone: ownerPhone,
      ownerPaymentInfo: ownerPaymentInfo,
      ownerShamCashImageUrl: ownerShamCashImageUrl,
      topupRequests: topupRequests ?? this.topupRequests,
      transactions: transactions ?? this.transactions,
    );
  }

  @override
  List<Object?> get props => [
    balance,
    ownerName,
    ownerPhone,
    ownerPaymentInfo,
    ownerShamCashImageUrl,
    topupRequests,
    transactions,
  ];
}

/// Paginated/meta response for `GET /api/owner/wallet/topup-requests`.
class OwnerWalletRequestsResponse extends Equatable {
  const OwnerWalletRequestsResponse({
    required this.requests,
    required this.pendingCount,
    required this.approvedCount,
    required this.rejectedCount,
  });

  final List<WalletTopupRequestModel> requests;
  final int pendingCount;
  final int approvedCount;
  final int rejectedCount;

  @override
  List<Object?> get props => [
    requests,
    pendingCount,
    approvedCount,
    rejectedCount,
  ];
}
