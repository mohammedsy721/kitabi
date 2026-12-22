import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/utils/json_parsers.dart';

/// Immutable book domain model aligned with Laravel REST API payloads.
class BookModel extends Equatable {
  const BookModel({
    required this.id,
    required this.title,
    required this.author,
    required this.categoryId,
    required this.categoryNameAr,
    required this.categoryNameEn,
    required this.availableQuantity,
    required this.price,
    required this.description,
    this.coverUrl,
    this.isFavorite = false,
    this.ownerId,
    this.libraryName,
    this.libraryLocation,
    this.libraryLatitude,
    this.libraryLongitude,
    this.libraryShamCashImageUrl,
  });

  final int id;
  final String title;
  final String author;
  final int categoryId;
  final String categoryNameAr;
  final String categoryNameEn;
  final int availableQuantity;
  final double price;
  final String description;
  final String? coverUrl;
  final bool isFavorite;
  final int? ownerId;
  final String? libraryName;
  final String? libraryLocation;
  final double? libraryLatitude;
  final double? libraryLongitude;
  final String? libraryShamCashImageUrl;

  /// Whether at least one copy is currently available for borrowing.
  bool get isAvailable => availableQuantity > 0;

  /// Whether this book's library has real map coordinates attached.
  bool get hasLibraryMapLocation =>
      libraryLatitude != null && libraryLongitude != null;

  /// Whether the library owner has uploaded a Sham Cash account image.
  bool get hasLibraryShamCashImage =>
      resolvedLibraryShamCashImageUrl != null &&
      resolvedLibraryShamCashImageUrl!.isNotEmpty;

  /// Normalized Sham Cash image URL or local file path.
  String? get resolvedLibraryShamCashImageUrl =>
      AppConfig.resolveMediaUrl(libraryShamCashImageUrl);

  /// Whether any library identity/location details are present.
  bool get hasLibraryInfo =>
      (libraryName != null && libraryName!.trim().isNotEmpty) ||
      (libraryLocation != null && libraryLocation!.trim().isNotEmpty) ||
      hasLibraryMapLocation;

  /// Normalized cover URL joined with [AppConfig.serverBaseOrigin] if relative.
  String? get resolvedCoverUrl => AppConfig.resolveMediaUrl(coverUrl);

  /// Returns the localized category name based on the active [locale].
  String localizedCategoryName(Locale locale) =>
      locale.languageCode == 'ar' ? categoryNameAr : categoryNameEn;

  factory BookModel.fromJson(Map<String, dynamic> json) {
    final rawCategory = json['category'];
    final categoryMap = rawCategory is Map
        ? Map<String, dynamic>.from(rawCategory)
        : null;

    final rawOwner = json['owner'] ?? json['library'];
    final ownerMap =
        rawOwner is Map ? Map<String, dynamic>.from(rawOwner) : null;

    final rawCoverUrl =
        (json['cover_url'] ?? json['coverUrl'])?.toString().trim();

    final rawOwnerId =
        json['owner_id'] ?? json['ownerId'] ?? ownerMap?['id'];
    final parsedOwnerId =
        rawOwnerId == null ? null : JsonParsers.parseInt(rawOwnerId);

    final rawLibraryName = (json['library_name'] ??
            json['libraryName'] ??
            ownerMap?['name'] ??
            ownerMap?['library_name'])
        ?.toString()
        .trim();
    final rawLibraryLocation = (json['library_location'] ??
            json['libraryLocation'] ??
            ownerMap?['location'])
        ?.toString()
        .trim();
    final parsedLibraryLat = JsonParsers.parseNullableDouble(
      json['library_latitude'] ??
          json['libraryLatitude'] ??
          ownerMap?['latitude'] ??
          ownerMap?['lat'],
    );
    final parsedLibraryLng = JsonParsers.parseNullableDouble(
      json['library_longitude'] ??
          json['libraryLongitude'] ??
          ownerMap?['longitude'] ??
          ownerMap?['lng'],
    );
    final rawLibraryShamCash = (json['library_sham_cash_image_url'] ??
            json['libraryShamCashImageUrl'] ??
            ownerMap?['sham_cash_image_url'] ??
            ownerMap?['shamCashImageUrl'] ??
            ownerMap?['sham_cash_qr'])
        ?.toString()
        .trim();

    return BookModel(
      id: JsonParsers.parseInt(json['id']),
      title: (json['title'])?.toString().trim() ?? '',
      author: (json['author'])?.toString().trim() ?? '',
      categoryId: JsonParsers.parseInt(
        json['category_id'] ?? json['categoryId'] ?? categoryMap?['id'],
      ),
      categoryNameAr: (json['category_name_ar'] ??
                  json['categoryNameAr'] ??
                  categoryMap?['name_ar'] ??
                  categoryMap?['nameAr'] ??
                  categoryMap?['name'])
              ?.toString()
              .trim() ??
          '',
      categoryNameEn: (json['category_name_en'] ??
                  json['categoryNameEn'] ??
                  categoryMap?['name_en'] ??
                  categoryMap?['nameEn'] ??
                  categoryMap?['name'])
              ?.toString()
              .trim() ??
          '',
      availableQuantity: JsonParsers.parseInt(
        json['available_quantity'] ??
            json['availableQuantity'] ??
            json['quantity'],
      ),
      price: JsonParsers.parseDouble(json['price']),
      description: (json['description'])?.toString().trim() ?? '',
      coverUrl: AppConfig.resolveMediaUrl(rawCoverUrl),
      isFavorite: JsonParsers.parseBool(
        json['is_favorite'] ?? json['isFavorite'],
      ),
      ownerId: parsedOwnerId == 0 ? null : parsedOwnerId,
      libraryName: (rawLibraryName == null || rawLibraryName.isEmpty)
          ? null
          : rawLibraryName,
      libraryLocation:
          (rawLibraryLocation == null || rawLibraryLocation.isEmpty)
              ? null
              : rawLibraryLocation,
      libraryLatitude: parsedLibraryLat,
      libraryLongitude: parsedLibraryLng,
      libraryShamCashImageUrl: AppConfig.resolveMediaUrl(rawLibraryShamCash),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'author': author,
      'category_id': categoryId,
      'category_name_ar': categoryNameAr,
      'category_name_en': categoryNameEn,
      'available_quantity': availableQuantity,
      'price': price,
      'description': description,
      'cover_url': coverUrl,
      'is_favorite': isFavorite,
      'owner_id': ?ownerId,
      'library_name': ?libraryName,
      'library_location': ?libraryLocation,
      'library_latitude': ?libraryLatitude,
      'library_longitude': ?libraryLongitude,
      'library_sham_cash_image_url': ?libraryShamCashImageUrl,
    };
  }

  BookModel copyWith({
    int? id,
    String? title,
    String? author,
    int? categoryId,
    String? categoryNameAr,
    String? categoryNameEn,
    int? availableQuantity,
    double? price,
    String? description,
    String? coverUrl,
    bool? isFavorite,
    int? ownerId,
    String? libraryName,
    String? libraryLocation,
    double? libraryLatitude,
    double? libraryLongitude,
    String? libraryShamCashImageUrl,
    bool clearCoverUrl = false,
  }) {
    return BookModel(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      categoryId: categoryId ?? this.categoryId,
      categoryNameAr: categoryNameAr ?? this.categoryNameAr,
      categoryNameEn: categoryNameEn ?? this.categoryNameEn,
      availableQuantity: availableQuantity ?? this.availableQuantity,
      price: price ?? this.price,
      description: description ?? this.description,
      coverUrl: clearCoverUrl ? null : (coverUrl ?? this.coverUrl),
      isFavorite: isFavorite ?? this.isFavorite,
      ownerId: ownerId ?? this.ownerId,
      libraryName: libraryName ?? this.libraryName,
      libraryLocation: libraryLocation ?? this.libraryLocation,
      libraryLatitude: libraryLatitude ?? this.libraryLatitude,
      libraryLongitude: libraryLongitude ?? this.libraryLongitude,
      libraryShamCashImageUrl:
          libraryShamCashImageUrl ?? this.libraryShamCashImageUrl,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        author,
        categoryId,
        categoryNameAr,
        categoryNameEn,
        availableQuantity,
        price,
        description,
        coverUrl,
        isFavorite,
        ownerId,
        libraryName,
        libraryLocation,
        libraryLatitude,
        libraryLongitude,
        libraryShamCashImageUrl,
      ];
}
