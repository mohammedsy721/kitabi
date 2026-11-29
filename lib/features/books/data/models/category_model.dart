import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/utils/json_parsers.dart';

/// Immutable book category domain model aligned with Laravel REST API payloads.
class CategoryModel extends Equatable {
  const CategoryModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.iconKey = 'book_open',
    this.booksCount = 0,
  });

  final int id;
  final String nameAr;
  final String nameEn;
  final String iconKey;
  final int booksCount;

  /// Returns the localized category name based on the active [locale].
  String localizedName(Locale locale) =>
      locale.languageCode == 'ar' ? nameAr : nameEn;

  /// Resolves [iconKey] to a corresponding Phosphor regular icon.
  IconData get iconData {
    switch (iconKey.trim().toLowerCase()) {
      case 'code':
        return PhosphorIconsRegular.code;
      case 'hourglass':
        return PhosphorIconsRegular.hourglass;
      case 'sparkle':
        return PhosphorIconsRegular.sparkle;
      case 'compass':
        return PhosphorIconsRegular.compass;
      case 'atom':
        return PhosphorIconsRegular.atom;
      case 'book_open':
      default:
        return PhosphorIconsRegular.bookOpen;
    }
  }

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final rawIconKey = (json['icon_key'] ?? json['iconKey'])?.toString().trim();
    return CategoryModel(
      id: JsonParsers.parseInt(json['id']),
      nameAr:
          (json['name_ar'] ?? json['nameAr'] ?? json['name'])
              ?.toString()
              .trim() ??
          '',
      nameEn:
          (json['name_en'] ?? json['nameEn'] ?? json['name'])
              ?.toString()
              .trim() ??
          '',
      iconKey: (rawIconKey == null || rawIconKey.isEmpty)
          ? 'book_open'
          : rawIconKey,
      booksCount: JsonParsers.parseInt(
        json['books_count'] ?? json['booksCount'],
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name_ar': nameAr,
      'name_en': nameEn,
      'icon_key': iconKey,
      'books_count': booksCount,
    };
  }

  CategoryModel copyWith({
    int? id,
    String? nameAr,
    String? nameEn,
    String? iconKey,
    int? booksCount,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      iconKey: iconKey ?? this.iconKey,
      booksCount: booksCount ?? this.booksCount,
    );
  }

  @override
  List<Object?> get props => [
        id,
        nameAr,
        nameEn,
        iconKey,
        booksCount,
      ];
}
