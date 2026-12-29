import 'package:equatable/equatable.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/utils/json_parsers.dart';

/// User role inside the Kitabi ecosystem.
enum UserRole {
  borrower('borrower'),
  owner('owner');

  const UserRole(this.apiValue);

  final String apiValue;

  static UserRole fromValue(dynamic value) {
    final normalized = value?.toString().trim().toLowerCase();
    if (normalized == 'owner' || normalized == 'library_owner') {
      return UserRole.owner;
    }
    return UserRole.borrower;
  }
}

/// Immutable user domain model aligned with Laravel Sanctum API payloads.
class UserModel extends Equatable {
  const UserModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.role,
    required this.createdAt,
    this.location,
    this.paymentInfo,
    this.avatarUrl,
    this.shamCashImageUrl,
    this.latitude,
    this.longitude,
    this.walletBalance = 0.0,
  });

  final int id;
  final String name;
  final String phone;
  final UserRole role;
  final String? location;
  final String? paymentInfo;
  final String? avatarUrl;
  final String? shamCashImageUrl;
  final double? latitude;
  final double? longitude;
  final double walletBalance;
  final DateTime createdAt;

  bool get isOwner => role == UserRole.owner;
  bool get isBorrower => role == UserRole.borrower;
  bool get hasMapLocation => latitude != null && longitude != null;
  bool get hasShamCashImage =>
      resolvedShamCashImageUrl != null && resolvedShamCashImageUrl!.isNotEmpty;
  String? get resolvedAvatarUrl => AppConfig.resolveMediaUrl(avatarUrl);
  String? get resolvedShamCashImageUrl =>
      AppConfig.resolveMediaUrl(shamCashImageUrl);

  /// Generates 1-2 clean monogram initials for avatar badges across Arabic & English.
  String get initials {
    final primarySegment = name.split('/').first.trim();
    final parts = primarySegment
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'K';
    if (parts.length == 1) {
      return String.fromCharCodes(parts.first.runes.take(2)).toUpperCase();
    }
    final first = String.fromCharCode(parts.first.runes.first);
    final second = String.fromCharCode(parts[1].runes.first);
    return '$first$second'.toUpperCase();
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final parsedId = JsonParsers.parseInt(json['id']);
    final parsedCreatedAt = JsonParsers.parseDateTime(
      json['created_at'] ?? json['createdAt'],
    );
    final rawLocation = json['location']?.toString().trim();
    final rawPayment =
        (json['payment_info'] ?? json['paymentInfo'])?.toString().trim();
    final parsedLat = JsonParsers.parseNullableDouble(
      json['latitude'] ?? json['lat'] ?? json['library_latitude'],
    );
    final parsedLng = JsonParsers.parseNullableDouble(
      json['longitude'] ?? json['lng'] ?? json['library_longitude'],
    );

    return UserModel(
      id: parsedId,
      name: json['name']?.toString().trim() ?? '',
      phone: json['phone']?.toString().trim() ?? '',
      role: UserRole.fromValue(json['role']),
      location:
          (rawLocation == null || rawLocation.isEmpty) ? null : rawLocation,
      paymentInfo:
          (rawPayment == null || rawPayment.isEmpty) ? null : rawPayment,
      avatarUrl: AppConfig.resolveMediaUrl(
        (json['avatar_url'] ?? json['avatarUrl'])?.toString(),
      ),
      shamCashImageUrl: AppConfig.resolveMediaUrl(
        (json['sham_cash_image_url'] ??
                json['shamCashImageUrl'] ??
                json['sham_cash_qr'] ??
                json['shamCashQr'])
            ?.toString(),
      ),
      latitude: parsedLat,
      longitude: parsedLng,
      walletBalance: JsonParsers.parseDouble(
        json['wallet_balance'] ?? json['walletBalance'],
      ),
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'phone': phone,
      'role': role.apiValue,
      'location': location,
      'payment_info': paymentInfo,
      'avatar_url': avatarUrl,
      'sham_cash_image_url': ?shamCashImageUrl,
      'latitude': latitude,
      'longitude': longitude,
      'wallet_balance': walletBalance,
      'created_at': createdAt.toIso8601String(),
    };
  }

  UserModel copyWith({
    int? id,
    String? name,
    String? phone,
    UserRole? role,
    String? location,
    String? paymentInfo,
    String? avatarUrl,
    String? shamCashImageUrl,
    double? latitude,
    double? longitude,
    double? walletBalance,
    DateTime? createdAt,
    bool clearLocation = false,
    bool clearPaymentInfo = false,
    bool clearAvatarUrl = false,
    bool clearShamCashImage = false,
    bool clearCoordinates = false,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      location: clearLocation ? null : (location ?? this.location),
      paymentInfo: clearPaymentInfo ? null : (paymentInfo ?? this.paymentInfo),
      avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
      shamCashImageUrl: clearShamCashImage
          ? null
          : (shamCashImageUrl ?? this.shamCashImageUrl),
      latitude: clearCoordinates ? null : (latitude ?? this.latitude),
      longitude: clearCoordinates ? null : (longitude ?? this.longitude),
      walletBalance: walletBalance ?? this.walletBalance,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        phone,
        role,
        location,
        paymentInfo,
        avatarUrl,
        shamCashImageUrl,
        latitude,
        longitude,
        walletBalance,
        createdAt,
      ];
}
