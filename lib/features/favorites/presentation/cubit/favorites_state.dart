import 'package:equatable/equatable.dart';

import '../../../books/data/models/book_model.dart';

/// States emitted by [FavoritesCubit].
sealed class FavoritesState extends Equatable {
  const FavoritesState();

  Set<int> get favoriteIds => const <int>{};
  List<BookModel> get books => const <BookModel>[];

  @override
  List<Object?> get props => [favoriteIds, books];
}

/// Initial state before favorites are loaded for the active session.
final class FavoritesInitial extends FavoritesState {
  const FavoritesInitial();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Asynchronous favorites fetch in flight while optionally retaining cached
/// [favoriteIds] and [books].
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

/// Loaded favorites shelf containing [favoriteIds], [books], and an optional
/// transient [actionError] from a rolled-back toggle mutation.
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

/// Failure state retaining the last known [favoriteIds] and [books] alongside
/// a localized error [message].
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
