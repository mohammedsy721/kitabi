import 'package:equatable/equatable.dart';

import '../../data/models/book_model.dart';
import '../../data/models/category_model.dart';

/// Catalog browsing, filtering, and search states emitted by [BooksCubit].
sealed class BooksState extends Equatable {
  const BooksState();

  @override
  List<Object?> get props => [];
}

/// Initial state before the book catalog has been requested.
final class BooksInitial extends BooksState {
  const BooksInitial();
}

/// Catalog fetch, category filter, or debounced search in flight.
final class BooksLoading extends BooksState {
  const BooksLoading({
    this.categories = const [],
    this.selectedCategoryId,
    this.searchQuery = '',
  });

  final List<CategoryModel> categories;
  final int? selectedCategoryId;
  final String searchQuery;

  @override
  List<Object?> get props => [categories, selectedCategoryId, searchQuery];
}

/// Loaded catalog state holding [categories], filtered [books], and active filters.
final class BooksLoaded extends BooksState {
  const BooksLoaded({
    required this.categories,
    required this.books,
    this.selectedCategoryId,
    this.searchQuery = '',
    this.isRefreshing = false,
  });

  final List<CategoryModel> categories;
  final List<BookModel> books;
  final int? selectedCategoryId;
  final String searchQuery;
  final bool isRefreshing;

  bool get hasActiveFilters =>
      selectedCategoryId != null || searchQuery.trim().isNotEmpty;

  BooksLoaded copyWith({
    List<CategoryModel>? categories,
    List<BookModel>? books,
    int? selectedCategoryId,
    bool clearSelectedCategory = false,
    String? searchQuery,
    bool? isRefreshing,
  }) {
    return BooksLoaded(
      categories: categories ?? this.categories,
      books: books ?? this.books,
      selectedCategoryId: clearSelectedCategory
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      searchQuery: searchQuery ?? this.searchQuery,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [
        categories,
        books,
        selectedCategoryId,
        searchQuery,
        isRefreshing,
      ];
}

/// Catalog loading failure carrying a localized error [message] and last known filters.
final class BooksError extends BooksState {
  const BooksError(
    this.message, {
    this.categories = const [],
    this.books = const [],
    this.selectedCategoryId,
    this.searchQuery = '',
  });

  final String message;
  final List<CategoryModel> categories;
  final List<BookModel> books;
  final int? selectedCategoryId;
  final String searchQuery;

  @override
  List<Object?> get props => [
        message,
        categories,
        books,
        selectedCategoryId,
        searchQuery,
      ];
}
