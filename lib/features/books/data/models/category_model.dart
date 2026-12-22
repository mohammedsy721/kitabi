import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/utils/json_parsers.dart';

/// Descriptor for a selectable category icon in the Library Owner book form.
class CategoryIconOption {
  const CategoryIconOption({
    required this.key,
    required this.icon,
    required this.labelAr,
    required this.labelEn,
  });

  final String key;
  final IconData icon;
  final String labelAr;
  final String labelEn;

  String localizedLabel(Locale locale) =>
      locale.languageCode == 'ar' ? labelAr : labelEn;
}

/// Immutable book category domain model aligned with Laravel REST API payloads.
class CategoryModel extends Equatable {
  const CategoryModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.iconKey = 'book_open',
    this.booksCount = 0,
  });

  /// Curated library icon catalog available when a Library Owner adds or
  /// edits a book category.
  static const List<CategoryIconOption> availableIconOptions =
      <CategoryIconOption>[
    CategoryIconOption(
      key: 'book_open',
      icon: PhosphorIconsRegular.bookOpen,
      labelAr: 'أدب',
      labelEn: 'Literature',
    ),
    CategoryIconOption(
      key: 'code',
      icon: PhosphorIconsRegular.code,
      labelAr: 'تقنية',
      labelEn: 'Tech',
    ),
    CategoryIconOption(
      key: 'hourglass',
      icon: PhosphorIconsRegular.hourglass,
      labelAr: 'تاريخ',
      labelEn: 'History',
    ),
    CategoryIconOption(
      key: 'sparkle',
      icon: PhosphorIconsRegular.sparkle,
      labelAr: 'تطوير ذات',
      labelEn: 'Growth',
    ),
    CategoryIconOption(
      key: 'compass',
      icon: PhosphorIconsRegular.compass,
      labelAr: 'فلسفة',
      labelEn: 'Philosophy',
    ),
    CategoryIconOption(
      key: 'atom',
      icon: PhosphorIconsRegular.atom,
      labelAr: 'علوم',
      labelEn: 'Science',
    ),
    CategoryIconOption(
      key: 'moon_stars',
      icon: PhosphorIconsRegular.moonStars,
      labelAr: 'دين',
      labelEn: 'Religion',
    ),
    CategoryIconOption(
      key: 'feather',
      icon: PhosphorIconsRegular.feather,
      labelAr: 'شعر',
      labelEn: 'Poetry',
    ),
    CategoryIconOption(
      key: 'briefcase',
      icon: PhosphorIconsRegular.briefcase,
      labelAr: 'أعمال',
      labelEn: 'Business',
    ),
    CategoryIconOption(
      key: 'palette',
      icon: PhosphorIconsRegular.palette,
      labelAr: 'فنون',
      labelEn: 'Arts',
    ),
    CategoryIconOption(
      key: 'heartbeat',
      icon: PhosphorIconsRegular.heartbeat,
      labelAr: 'طب',
      labelEn: 'Medicine',
    ),
    CategoryIconOption(
      key: 'scales',
      icon: PhosphorIconsRegular.scales,
      labelAr: 'قانون',
      labelEn: 'Law',
    ),
    CategoryIconOption(
      key: 'graduation_cap',
      icon: PhosphorIconsRegular.graduationCap,
      labelAr: 'تعليم',
      labelEn: 'Academic',
    ),
    CategoryIconOption(
      key: 'globe',
      icon: PhosphorIconsRegular.globeHemisphereEast,
      labelAr: 'سفر',
      labelEn: 'Travel',
    ),
    CategoryIconOption(
      key: 'brain',
      icon: PhosphorIconsRegular.brain,
      labelAr: 'علم نفس',
      labelEn: 'Psychology',
    ),
    CategoryIconOption(
      key: 'baby',
      icon: PhosphorIconsRegular.baby,
      labelAr: 'أطفال',
      labelEn: 'Children',
    ),
  ];

  /// Resolves an arbitrary [iconKey] to its Phosphor icon with a safe fallback.
  static IconData iconForKey(String iconKey) {
    final normalized = iconKey.trim().toLowerCase();
    for (final option in availableIconOptions) {
      if (option.key == normalized) {
        return option.icon;
      }
    }
    return PhosphorIconsRegular.bookOpen;
  }

  final int id;
  final String nameAr;
  final String nameEn;
  final String iconKey;
  final int booksCount;

  /// Returns the localized category name based on the active [locale].
  String localizedName(Locale locale) =>
      locale.languageCode == 'ar' ? nameAr : nameEn;

  /// Resolves [iconKey] to a corresponding Phosphor regular icon.
  IconData get iconData => iconForKey(iconKey);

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
