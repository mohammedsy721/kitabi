import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../../books/data/models/book_model.dart';
import '../../data/repositories/favorites_repository.dart';
import 'favorites_state.dart';

/// Manages the user's favorited reading shelf with optimistic UI updates,
/// server reconciliation, rollback on error, and clean session reset.
class FavoritesCubit extends Cubit<FavoritesState> {
  FavoritesCubit({
    required FavoritesRepository favoritesRepository,
    LocaleCodeProvider? localeProvider,
  }) : _repository = favoritesRepository,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode),
       super(const FavoritesInitial());

  final FavoritesRepository _repository;
  final LocaleCodeProvider _localeProvider;

  int _sessionEpoch = 0;
  int _toggleOpSequence = 0;
  final Map<int, int> _latestToggleOpByBook = <int, int>{};

  Set<int> get favoriteIds => state.favoriteIds;

  List<BookModel> get favoriteBooks => state.books;

  bool isFavorite(int bookId) => favoriteIds.contains(bookId);

  /// Fetches the current user's favorited books from [_repository].
  Future<void> loadFavorites() async {
    final epoch = _sessionEpoch;
    final previousIds = state.favoriteIds;
    final previousBooks = state.books;

    emit(FavoritesLoading(favoriteIds: previousIds, books: previousBooks));

    try {
      final fetched = await _repository.getFavorites();
      if (isClosed || epoch != _sessionEpoch) return;

      final normalizedBooks = List<BookModel>.unmodifiable(
        fetched.map(
          (book) => book.isFavorite ? book : book.copyWith(isFavorite: true),
        ),
      );
      final ids = Set<int>.unmodifiable(normalizedBooks.map((book) => book.id));

      emit(FavoritesLoaded(favoriteIds: ids, books: normalizedBooks));
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        FavoritesError(
          error.message,
          favoriteIds: previousIds,
          books: previousBooks,
        ),
      );
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        FavoritesError(
          AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
          favoriteIds: previousIds,
          books: previousBooks,
        ),
      );
    }
  }

  /// Optimistically toggles [book] in favorites immediately, awaits the
  /// repository response, reconciles if needed, or rolls back on failure.
  Future<bool> toggleFavorite(BookModel book) async {
    final epoch = _sessionEpoch;
    final opId = ++_toggleOpSequence;
    _latestToggleOpByBook[book.id] = opId;

    final previousState = state;
    final previousIds = state.favoriteIds;
    final previousBooks = state.books;
    final previousIndex = previousBooks.indexWhere((b) => b.id == book.id);
    final previousBookEntry = previousIndex >= 0
        ? previousBooks[previousIndex]
        : null;
    final wasFavorite = previousIds.contains(book.id);
    final optimisticFavorite = !wasFavorite;

    final optimistic = _applyBookFavoriteState(
      ids: previousIds,
      books: previousBooks,
      book: book,
      isFavorite: optimisticFavorite,
    );

    emit(FavoritesLoaded(favoriteIds: optimistic.ids, books: optimistic.books));

    try {
      final serverFavorite = await _repository.toggleFavorite(book.id);
      if (isClosed || epoch != _sessionEpoch) return serverFavorite;

      if (_latestToggleOpByBook[book.id] != opId) {
        return serverFavorite;
      }

      final currentlyMarked = state.favoriteIds.contains(book.id);
      final currentlyInBooks = state.books.any((b) => b.id == book.id);
      final matchesCurrentState =
          currentlyMarked == serverFavorite &&
          (!serverFavorite || currentlyInBooks);

      if (!matchesCurrentState || state is! FavoritesLoaded) {
        final reconciled = _applyBookFavoriteState(
          ids: state.favoriteIds,
          books: state.books,
          book: book,
          isFavorite: serverFavorite,
        );
        emit(
          FavoritesLoaded(favoriteIds: reconciled.ids, books: reconciled.books),
        );
      }

      return serverFavorite;
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return wasFavorite;
      _rollbackToggle(
        book: book,
        opId: opId,
        wasFavorite: wasFavorite,
        previousState: previousState,
        previousBookEntry: previousBookEntry,
        previousIndex: previousIndex,
        errorMessage: error.message,
      );
      return wasFavorite;
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return wasFavorite;
      _rollbackToggle(
        book: book,
        opId: opId,
        wasFavorite: wasFavorite,
        previousState: previousState,
        previousBookEntry: previousBookEntry,
        previousIndex: previousIndex,
        errorMessage: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_unknown',
        ),
      );
      return wasFavorite;
    }
  }

  /// Clears transient toggle error from [FavoritesLoaded] after presentation.
  void clearActionError() {
    final current = state;
    if (current is FavoritesLoaded && current.actionError != null) {
      emit(current.copyWith(clearActionError: true));
    }
  }

  /// Resets favorites state back to [FavoritesInitial] when signing out.
  void clearSession() {
    _sessionEpoch++;
    _latestToggleOpByBook.clear();
    if (!isClosed) {
      emit(const FavoritesInitial());
    }
  }

  void _rollbackToggle({
    required BookModel book,
    required int opId,
    required bool wasFavorite,
    required FavoritesState previousState,
    required BookModel? previousBookEntry,
    required int previousIndex,
    required String errorMessage,
  }) {
    if (_latestToggleOpByBook[book.id] != opId) return;

    final rolledBack = _applyBookFavoriteState(
      ids: state.favoriteIds,
      books: state.books,
      book: previousBookEntry ?? book,
      isFavorite: wasFavorite,
      insertIndex: previousIndex >= 0 ? previousIndex : null,
    );

    if (previousState is FavoritesLoaded) {
      emit(
        FavoritesLoaded(
          favoriteIds: rolledBack.ids,
          books: rolledBack.books,
          actionError: errorMessage,
        ),
      );
    } else {
      emit(
        FavoritesError(
          errorMessage,
          favoriteIds: rolledBack.ids,
          books: rolledBack.books,
        ),
      );
    }
  }

  ({Set<int> ids, List<BookModel> books}) _applyBookFavoriteState({
    required Set<int> ids,
    required List<BookModel> books,
    required BookModel book,
    required bool isFavorite,
    int? insertIndex,
  }) {
    final nextIds = Set<int>.from(ids);
    final nextBooks = List<BookModel>.from(books);

    if (isFavorite) {
      nextIds.add(book.id);
      final normalizedBook = book.isFavorite
          ? book
          : book.copyWith(isFavorite: true);
      final existingIndex = nextBooks.indexWhere((b) => b.id == book.id);
      if (existingIndex >= 0) {
        nextBooks[existingIndex] = normalizedBook;
      } else if (insertIndex != null) {
        final clampedIndex = insertIndex.clamp(0, nextBooks.length);
        nextBooks.insert(clampedIndex, normalizedBook);
      } else {
        nextBooks.add(normalizedBook);
      }
    } else {
      nextIds.remove(book.id);
      nextBooks.removeWhere((b) => b.id == book.id);
    }

    return (
      ids: Set<int>.unmodifiable(nextIds),
      books: List<BookModel>.unmodifiable(nextBooks),
    );
  }
}
