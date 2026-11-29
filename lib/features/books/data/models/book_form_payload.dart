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
  });

  final String title;
  final String author;
  final int categoryId;
  final int availableQuantity;
  final double price;
  final String description;
  final String? coverUrl;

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

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'title': title.trim(),
      'author': author.trim(),
      'category_id': categoryId,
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
  ];
}
