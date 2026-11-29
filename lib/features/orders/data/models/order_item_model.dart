import 'package:equatable/equatable.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/utils/json_parsers.dart';

/// Immutable line item belonging to a borrowing cart or submitted [OrderModel].
class OrderItemModel extends Equatable {
  const OrderItemModel({
    this.id,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    this.bookCoverUrl,
    this.quantity = 1,
    required this.unitPrice,
    required this.returnDate,
  });

  final int? id;
  final int bookId;
  final String bookTitle;
  final String bookAuthor;
  final String? bookCoverUrl;
  final int quantity;
  final double unitPrice;
  final DateTime returnDate;

  /// Total borrowing fee for this line item.
  double get lineTotal => unitPrice * quantity;

  /// Normalized cover URL joined with [AppConfig.serverBaseOrigin] if relative.
  String? get resolvedCoverUrl => AppConfig.resolveMediaUrl(bookCoverUrl);

  /// Whole calendar days between [referenceNow] (or today) and [returnDate].
  int daysFrom([DateTime? referenceNow]) {
    final now = referenceNow ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(returnDate.year, returnDate.month, returnDate.day);
    return due.difference(today).inDays;
  }

  /// Formats [returnDate] as `YYYY-MM-DD` for Laravel API payloads.
  String get formattedReturnDateApi =>
      '${returnDate.year.toString().padLeft(4, '0')}-'
      '${returnDate.month.toString().padLeft(2, '0')}-'
      '${returnDate.day.toString().padLeft(2, '0')}';

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    final rawBook = json['book'];
    final bookMap = rawBook is Map
        ? Map<String, dynamic>.from(rawBook)
        : null;

    final rawCover =
        (json['book_cover_url'] ??
                json['bookCoverUrl'] ??
                bookMap?['cover_url'] ??
                bookMap?['coverUrl'])
            ?.toString()
            .trim();

    final parsedReturnDate = _parseDateOnly(
      json['return_date'] ?? json['returnDate'],
    );

    return OrderItemModel(
      id: json['id'] == null ? null : JsonParsers.parseInt(json['id']),
      bookId: JsonParsers.parseInt(
        json['book_id'] ?? json['bookId'] ?? bookMap?['id'],
      ),
      bookTitle:
          (json['book_title'] ?? json['bookTitle'] ?? bookMap?['title'])
              ?.toString()
              .trim() ??
          '',
      bookAuthor:
          (json['book_author'] ?? json['bookAuthor'] ?? bookMap?['author'])
              ?.toString()
              .trim() ??
          '',
      bookCoverUrl: AppConfig.resolveMediaUrl(rawCover),
      quantity: JsonParsers.parseInt(json['quantity'], 1).clamp(1, 999),
      unitPrice: JsonParsers.parseDouble(
        json['unit_price'] ?? json['unitPrice'] ?? json['price'],
      ),
      returnDate: parsedReturnDate,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      if (id != null) 'id': id,
      'book_id': bookId,
      'book_title': bookTitle,
      'book_author': bookAuthor,
      'book_cover_url': bookCoverUrl,
      'quantity': quantity,
      'unit_price': unitPrice,
      'return_date': formattedReturnDateApi,
    };
  }

  /// Compact payload expected by `POST /api/orders`.
  Map<String, dynamic> toCreatePayload() {
    return <String, dynamic>{
      'book_id': bookId,
      'quantity': quantity,
      'return_date': formattedReturnDateApi,
    };
  }

  OrderItemModel copyWith({
    int? id,
    bool clearId = false,
    int? bookId,
    String? bookTitle,
    String? bookAuthor,
    String? bookCoverUrl,
    bool clearCoverUrl = false,
    int? quantity,
    double? unitPrice,
    DateTime? returnDate,
  }) {
    return OrderItemModel(
      id: clearId ? null : (id ?? this.id),
      bookId: bookId ?? this.bookId,
      bookTitle: bookTitle ?? this.bookTitle,
      bookAuthor: bookAuthor ?? this.bookAuthor,
      bookCoverUrl: clearCoverUrl ? null : (bookCoverUrl ?? this.bookCoverUrl),
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      returnDate: returnDate ?? this.returnDate,
    );
  }

  static DateTime _parseDateOnly(dynamic value) {
    if (value is DateTime) {
      return DateTime(value.year, value.month, value.day);
    }
    final raw = value?.toString().trim();
    if (raw != null && raw.isNotEmpty) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) {
        return DateTime(parsed.year, parsed.month, parsed.day);
      }
    }
    final fallback = DateTime.now().add(const Duration(days: 7));
    return DateTime(fallback.year, fallback.month, fallback.day);
  }

  @override
  List<Object?> get props => [
    id,
    bookId,
    bookTitle,
    bookAuthor,
    bookCoverUrl,
    quantity,
    unitPrice,
    returnDate.year,
    returnDate.month,
    returnDate.day,
  ];
}
