import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/utils/json_parsers.dart';
import '../../../auth/data/models/user_model.dart';

/// Semantic categories for Kitabi in-app notifications.
enum NotificationType {
  returnReminder('return_reminder'),
  newOrder('new_order'),
  orderStatusChanged('order_status_changed'),
  walletTopupRequest('wallet_topup_request'),
  walletTopupApproved('wallet_topup_approved'),
  walletTopupRejected('wallet_topup_rejected');

  const NotificationType(this.apiValue);

  final String apiValue;

  static NotificationType fromValue(dynamic value) {
    final normalized = value?.toString().trim().toLowerCase();
    switch (normalized) {
      case 'new_order':
      case 'neworder':
        return NotificationType.newOrder;
      case 'order_status_changed':
      case 'orderstatuschanged':
        return NotificationType.orderStatusChanged;
      case 'wallet_topup_request':
      case 'wallettopuprequest':
        return NotificationType.walletTopupRequest;
      case 'wallet_topup_approved':
      case 'wallettopupapproved':
        return NotificationType.walletTopupApproved;
      case 'wallet_topup_rejected':
      case 'wallettopuprejected':
        return NotificationType.walletTopupRejected;
      case 'return_reminder':
      case 'returnreminder':
      default:
        return NotificationType.returnReminder;
    }
  }
}

/// Immutable notification domain model compatible with both Laravel REST
/// payloads and reactive mock notifications.
class NotificationModel extends Equatable {
  const NotificationModel({
    required this.id,
    required this.targetRole,
    required this.type,
    required this.titleAr,
    required this.titleEn,
    required this.bodyAr,
    required this.bodyEn,
    this.relatedOrderId,
    this.remainingDays,
    this.isRead = false,
    required this.createdAt,
  });

  final String id;
  final UserRole targetRole;
  final NotificationType type;
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final int? relatedOrderId;
  final int? remainingDays;
  final bool isRead;
  final DateTime createdAt;

  /// Returns localized notification title matching [locale].
  String localizedTitle(Locale locale) {
    if (locale.languageCode == 'ar') {
      return titleAr.isNotEmpty ? titleAr : titleEn;
    }
    return titleEn.isNotEmpty ? titleEn : titleAr;
  }

  /// Returns localized notification message matching [locale].
  String localizedBody(Locale locale) {
    if (locale.languageCode == 'ar') {
      return bodyAr.isNotEmpty ? bodyAr : bodyEn;
    }
    return bodyEn.isNotEmpty ? bodyEn : bodyAr;
  }

  bool get isUrgent =>
      type == NotificationType.returnReminder &&
      remainingDays != null &&
      remainingDays! <= 2;

  bool get isOverdue =>
      type == NotificationType.returnReminder &&
      remainingDays != null &&
      remainingDays! < 0;

  bool get isWalletNotification =>
      type == NotificationType.walletTopupRequest ||
      type == NotificationType.walletTopupApproved ||
      type == NotificationType.walletTopupRejected;

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final fallbackTitle = json['title']?.toString().trim() ?? '';
    final fallbackBody = json['body']?.toString().trim() ?? '';

    final rawTitleAr = (json['title_ar'] ?? json['titleAr'])?.toString().trim();
    final rawTitleEn = (json['title_en'] ?? json['titleEn'])?.toString().trim();
    final rawBodyAr = (json['body_ar'] ?? json['bodyAr'])?.toString().trim();
    final rawBodyEn = (json['body_en'] ?? json['bodyEn'])?.toString().trim();

    final rawRole = json['target_role'] ?? json['targetRole'] ?? json['role'];
    final targetRole = UserRole.fromValue(rawRole?.toString());

    final parsedCreatedAt = JsonParsers.parseDateTime(
      json['created_at'] ?? json['createdAt'],
    );

    final rawRelatedId = json['related_order_id'] ?? json['relatedOrderId'];
    final rawRemainingDays = json['remaining_days'] ?? json['remainingDays'];

    return NotificationModel(
      id: (json['id'] ?? '').toString().trim(),
      targetRole: targetRole,
      type: NotificationType.fromValue(json['type']),
      titleAr: (rawTitleAr != null && rawTitleAr.isNotEmpty)
          ? rawTitleAr
          : fallbackTitle,
      titleEn: (rawTitleEn != null && rawTitleEn.isNotEmpty)
          ? rawTitleEn
          : fallbackTitle,
      bodyAr: (rawBodyAr != null && rawBodyAr.isNotEmpty)
          ? rawBodyAr
          : fallbackBody,
      bodyEn: (rawBodyEn != null && rawBodyEn.isNotEmpty)
          ? rawBodyEn
          : fallbackBody,
      relatedOrderId:
          rawRelatedId == null ? null : JsonParsers.parseInt(rawRelatedId),
      remainingDays: rawRemainingDays == null
          ? null
          : JsonParsers.parseInt(rawRemainingDays),
      isRead: JsonParsers.parseBool(json['is_read'] ?? json['isRead']),
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'target_role': targetRole.apiValue,
      'type': type.apiValue,
      'title_ar': titleAr,
      'title_en': titleEn,
      'body_ar': bodyAr,
      'body_en': bodyEn,
      'related_order_id': relatedOrderId,
      'remaining_days': remainingDays,
      'is_read': isRead,
      'created_at': createdAt.toIso8601String(),
    };
  }

  NotificationModel copyWith({
    String? id,
    UserRole? targetRole,
    NotificationType? type,
    String? titleAr,
    String? titleEn,
    String? bodyAr,
    String? bodyEn,
    int? relatedOrderId,
    int? remainingDays,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      targetRole: targetRole ?? this.targetRole,
      type: type ?? this.type,
      titleAr: titleAr ?? this.titleAr,
      titleEn: titleEn ?? this.titleEn,
      bodyAr: bodyAr ?? this.bodyAr,
      bodyEn: bodyEn ?? this.bodyEn,
      relatedOrderId: relatedOrderId ?? this.relatedOrderId,
      remainingDays: remainingDays ?? this.remainingDays,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    targetRole,
    type,
    titleAr,
    titleEn,
    bodyAr,
    bodyEn,
    relatedOrderId,
    remainingDays,
    isRead,
    createdAt,
  ];
}
