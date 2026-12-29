import 'package:equatable/equatable.dart';

import 'book_model.dart';

/// Validated payload submitted when creating or updating a library book via
/// Laravel Sanctum (`POST /owner/books` or `PUT /owner/books/{id}`).
class BookFormPayload extends Equatable {
  const BookFormPayload({
    required this.title,
    required this.author,
    required this.categoryId,
    required this.availableQuantity,
    required this.price,
    required this.description,
    this.coverUrl,
    this.categoryName,
    this.categoryIconKey,
  });

  final String title;
  final String author;
  final int categoryId;
  final int availableQuantity;
  final double price;
  final String description;
  final String? coverUrl;
  final String? categoryName;
  final String? categoryIconKey;

  factory BookFormPayload.fromBook(BookModel book) {
    return BookFormPayload(
      title: book.title,
      author: book.author,
      categoryId: book.categoryId,
      availableQuantity: book.availableQuantity,
      price: book.price,
      description: book.description,
      coverUrl: book.coverUrl,
    );
  }

  /// Returns trimmed `coverUrl` or `null` when empty.
  String? get normalizedCoverUrl {
    final trimmed = coverUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  /// Returns trimmed `categoryName` or `null` when empty.
  String? get normalizedCategoryName {
    final trimmed = categoryName?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  /// Returns trimmed `categoryIconKey` or `null` when empty.
  String? get normalizedCategoryIconKey {
    final trimmed = categoryIconKey?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  Map<String, dynamic> toJson() {
    final customName = normalizedCategoryName;
    final customIcon = normalizedCategoryIconKey;
    return <String, dynamic>{
      'title': title.trim(),
      'author': author.trim(),
      if (categoryId > 0) 'category_id': categoryId,
      'category_name': ?customName,
      'category_icon_key': ?customIcon,
      'available_quantity': availableQuantity,
      'price': price,
      'description': description.trim(),
      'cover_url': normalizedCoverUrl,
    };
  }

  @override
  List<Object?> get props => [
        title,
        author,
        categoryId,
        availableQuantity,
        price,
        description,
        coverUrl,
        categoryName,
        categoryIconKey,
      ];
}
