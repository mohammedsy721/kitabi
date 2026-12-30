// حالات المفضلة

import 'package:equatable/equatable.dart';

import '../../../books/data/models/book_model.dart';

sealed class FavoritesState extends Equatable {
  const FavoritesState();

  Set<int> get favoriteIds => const <int>{};
  List<BookModel> get books => const <BookModel>[];

  @override
  List<Object?> get props => [favoriteIds, books];
}

final class FavoritesInitial extends FavoritesState {
  const FavoritesInitial();

  @override
  List<Object?> get props => const <Object?>[];
}

final class FavoritesLoading extends FavoritesState {
  const FavoritesLoading({
    this.favoriteIds = const <int>{},
    this.books = const <BookModel>[],
  });

  @override
  final Set<int> favoriteIds;

  @override
  final List<BookModel> books;
}

final class FavoritesLoaded extends FavoritesState {
  const FavoritesLoaded({
    required this.favoriteIds,
    required this.books,
    this.actionError,
  });

  @override
  final Set<int> favoriteIds;

  @override
  final List<BookModel> books;

  final String? actionError;

  FavoritesLoaded copyWith({
    Set<int>? favoriteIds,
    List<BookModel>? books,
    String? actionError,
    bool clearActionError = false,
  }) {
    return FavoritesLoaded(
      favoriteIds: favoriteIds ?? this.favoriteIds,
      books: books ?? this.books,
      actionError: clearActionError ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [favoriteIds, books, actionError];
}

final class FavoritesError extends FavoritesState {
  const FavoritesError(
    this.message, {
    this.favoriteIds = const <int>{},
    this.books = const <BookModel>[],
  });

  final String message;

  @override
  final Set<int> favoriteIds;

  @override
  final List<BookModel> books;

  @override
  List<Object?> get props => [message, favoriteIds, books];
}
