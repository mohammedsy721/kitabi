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

  /// Whether at least one copy is currently available for borrowing.
  bool get isAvailable => availableQuantity > 0;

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

    final rawCoverUrl =
        (json['cover_url'] ?? json['coverUrl'])?.toString().trim();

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
      ];
}
