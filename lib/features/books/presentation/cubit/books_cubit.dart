import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/models/book_model.dart';
import '../../data/models/category_model.dart';
import '../../data/repositories/books_repository.dart';
import 'books_state.dart';

/// Coordinates book catalog loading, category filtering, debounced search,
/// pull-to-refresh, and single-book lookups.
class BooksCubit extends Cubit<BooksState> {
  BooksCubit({
    required BooksRepository booksRepository,
    LocaleCodeProvider? localeProvider,
    Duration searchDebounceDuration = const Duration(milliseconds: 300),
  })  : _booksRepository = booksRepository,
        _localeProvider =
            localeProvider ?? (() => AppConfig.defaultLocaleCode),
        _searchDebounceDuration = searchDebounceDuration,
        super(const BooksInitial());

  final BooksRepository _booksRepository;
  final LocaleCodeProvider _localeProvider;
  final Duration _searchDebounceDuration;

  List<CategoryModel> _categories = const [];
  List<BookModel> _books = const [];
  int? _selectedCategoryId;
  String _searchQuery = '';
  Timer? _searchDebounceTimer;
  int _requestId = 0;

  /// Currently selected category filter (`null` represents "All").
  int? get selectedCategoryId => _selectedCategoryId;

  /// Current search query applied to the catalog.
  String get searchQuery => _searchQuery;

  /// Loads categories and books for the active filters.
  Future<void> loadCatalog() {
    _searchDebounceTimer?.cancel();
    return _loadData(showLoadingState: true, fetchCategories: true);
  }

  /// Selects a category filter (`null` for all categories) and reloads books.
  Future<void> selectCategory(int? categoryId) {
    _searchDebounceTimer?.cancel();
    if (_selectedCategoryId == categoryId && state is BooksLoaded) {
      return Future<void>.value();
    }
    _selectedCategoryId = categoryId;
    return _loadData(showLoadingState: true, fetchCategories: false);
  }

  /// Applies a real-time search [query] debounced by 300ms.
  void search(String query) {
    if (isClosed) return;
    _searchQuery = query;
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(_searchDebounceDuration, () {
      if (isClosed) return;
      _loadData(showLoadingState: true, fetchCategories: false);
    });
  }

  /// Clears active category and search filters and reloads the full catalog.
  Future<void> resetFilters() {
    _searchDebounceTimer?.cancel();
    _selectedCategoryId = null;
    _searchQuery = '';
    return _loadData(showLoadingState: true, fetchCategories: false);
  }

  /// Refreshes categories and books while preserving visible content if loaded.
  Future<void> refreshCatalog() {
    _searchDebounceTimer?.cancel();
    return _loadData(showLoadingState: false, fetchCategories: true);
  }

  /// Fetches the latest details for a single book by [id], or `null` if not found.
  Future<BookModel?> getBookById(int id) async {
    try {
      final book = await _booksRepository.getBookById(id);
      if (isClosed) return null;
      return book;
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadData({
    required bool showLoadingState,
    required bool fetchCategories,
  }) async {
    if (isClosed) return;
    final requestId = ++_requestId;

    if (!showLoadingState && state is BooksLoaded) {
      emit((state as BooksLoaded).copyWith(isRefreshing: true));
    } else {
      emit(
        BooksLoading(
          categories: _categories,
          selectedCategoryId: _selectedCategoryId,
          searchQuery: _searchQuery,
        ),
      );
    }

    try {
      final trimmedSearch = _searchQuery.trim();
      final searchArg = trimmedSearch.isEmpty ? null : trimmedSearch;

      if (fetchCategories || _categories.isEmpty) {
        final results = await Future.wait<dynamic>(<Future<dynamic>>[
          _booksRepository.getCategories(),
          _booksRepository.getBooks(
            categoryId: _selectedCategoryId,
            search: searchArg,
          ),
        ]);
        if (isClosed || requestId != _requestId) return;
        _categories = results[0] as List<CategoryModel>;
        _books = results[1] as List<BookModel>;
      } else {
        final books = await _booksRepository.getBooks(
          categoryId: _selectedCategoryId,
          search: searchArg,
        );
        if (isClosed || requestId != _requestId) return;
        _books = books;
      }

      emit(
        BooksLoaded(
          categories: _categories,
          books: _books,
          selectedCategoryId: _selectedCategoryId,
          searchQuery: _searchQuery,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed || requestId != _requestId) return;
      emit(
        BooksError(
          error.message,
          categories: _categories,
          books: _books,
          selectedCategoryId: _selectedCategoryId,
          searchQuery: _searchQuery,
        ),
      );
    } catch (_) {
      if (isClosed || requestId != _requestId) return;
      emit(
        BooksError(
          AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
          categories: _categories,
          books: _books,
          selectedCategoryId: _selectedCategoryId,
          searchQuery: _searchQuery,
        ),
      );
    }
  }

  /// Returns the latest in-memory [BookModel] for [id], if loaded.
  BookModel? findCachedBookById(int id) {
    final current = state;
    final pool = current is BooksLoaded ? current.books : _books;
    for (final book in pool) {
      if (book.id == id) return book;
    }
    return null;
  }

  @override
  Future<void> close() {
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = null;
    return super.close();
  }
}
