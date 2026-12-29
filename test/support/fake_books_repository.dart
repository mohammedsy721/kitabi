import 'package:kitabi/core/config/app_config.dart';
import 'package:kitabi/core/localization/app_localizations.dart';
import 'package:kitabi/core/network/api_exception.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/features/books/data/models/book_form_payload.dart';
import 'package:kitabi/features/books/data/models/book_model.dart';
import 'package:kitabi/features/books/data/models/category_model.dart';
import 'package:kitabi/features/books/data/repositories/books_repository.dart';

import 'test_memory_store.dart';

/// In-memory mock implementation of [BooksRepository] backed by [MockDatabase].
///
/// Simulates realistic network latency and hydrates live category counts and
/// favorite status from the shared reactive mock stores.
class MockBooksRepository implements BooksRepository {
  MockBooksRepository({
    MockDatabase? database,
    LocaleCodeProvider? localeProvider,
    this.simulatedDelay = const Duration(milliseconds: 400),
  })  : _database = database ?? MockDatabase.instance,
        _localeProvider =
            localeProvider ?? (() => AppConfig.defaultLocaleCode);

  final MockDatabase _database;
  final LocaleCodeProvider _localeProvider;
  final Duration simulatedDelay;

  @override
  Future<List<CategoryModel>> getCategories() async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final countsByCategoryId = <int, int>{};
    for (final bookMap in _database.books.value) {
      final book = BookModel.fromJson(bookMap);
      countsByCategoryId[book.categoryId] =
          (countsByCategoryId[book.categoryId] ?? 0) + 1;
    }

    return _database.categories.value.map((categoryMap) {
      final category = CategoryModel.fromJson(categoryMap);
      return category.copyWith(
        booksCount: countsByCategoryId[category.id] ?? 0,
      );
    }).toList();
  }

  @override
  Future<List<BookModel>> getBooks({int? categoryId, String? search}) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final normalizedQuery = search?.trim().toLowerCase() ?? '';
    final favoriteIds = _database.favoriteBookIds.value;

    final results = <BookModel>[];
    for (final bookMap in _database.books.value) {
      final book = _hydrateBook(bookMap, favoriteIds: favoriteIds);

      if (categoryId != null && book.categoryId != categoryId) {
        continue;
      }

      if (normalizedQuery.isNotEmpty) {
        final matches = book.title.toLowerCase().contains(normalizedQuery) ||
            book.author.toLowerCase().contains(normalizedQuery) ||
            book.categoryNameAr.toLowerCase().contains(normalizedQuery) ||
            book.categoryNameEn.toLowerCase().contains(normalizedQuery);
        if (!matches) {
          continue;
        }
      }

      results.add(book);
    }

    return results;
  }

  @override
  Future<BookModel> getBookById(int id) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final favoriteIds = _database.favoriteBookIds.value;
    for (final bookMap in _database.books.value) {
      final book = _hydrateBook(bookMap, favoriteIds: favoriteIds);
      if (book.id == id) {
        return book;
      }
    }

    throw ApiException(
      type: ApiErrorType.notFound,
      statusCode: 404,
      message: AppLocalizations.translateForLocale(
        _localeProvider(),
        'error_not_found',
      ),
    );
  }

  @override
  Future<BookModel> addBook(BookFormPayload payload) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final categoryMap = _resolveOrCreateCategory(payload);
    if (categoryMap == null ||
        payload.title.trim().isEmpty ||
        payload.author.trim().isEmpty ||
        payload.availableQuantity < 0 ||
        payload.price < 0) {
      throw ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_validation',
        ),
      );
    }

    final nextId = _database.books.value.fold<int>(0, (maxId, item) {
          final raw = item['id'];
          final parsed = raw is int ? raw : int.tryParse('$raw') ?? 0;
          return parsed > maxId ? parsed : maxId;
        }) +
        1;

    final activeUser = _database.currentUser.value;
    final currentOwnerId =
        activeUser != null && activeUser['role'] == 'owner'
            ? activeUser['id']
            : 2;

    final newBookMap = <String, dynamic>{
      'id': nextId,
      'title': payload.title.trim(),
      'author': payload.author.trim(),
      'category_id': categoryMap['id'],
      'category_name_ar': categoryMap['name_ar'],
      'category_name_en': categoryMap['name_en'],
      'available_quantity': payload.availableQuantity,
      'price': payload.price,
      'description': payload.description.trim(),
      'cover_url': payload.normalizedCoverUrl,
      'owner_id': currentOwnerId,
    };

    _database.books.value = <Map<String, dynamic>>[
      newBookMap,
      ..._database.books.value,
    ];
    _database.recalculateCategoryCounts();

    return _hydrateBook(
      newBookMap,
      favoriteIds: _database.favoriteBookIds.value,
    );
  }

  @override
  Future<BookModel> updateBook(int bookId, BookFormPayload payload) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final booksList = _database.books.value
        .map((book) => Map<String, dynamic>.from(book))
        .toList();
    final targetIndex = booksList.indexWhere((book) => book['id'] == bookId);
    if (targetIndex == -1) {
      throw ApiException(
        type: ApiErrorType.notFound,
        statusCode: 404,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_not_found',
        ),
      );
    }

    final categoryMap = _resolveOrCreateCategory(payload);
    if (categoryMap == null ||
        payload.title.trim().isEmpty ||
        payload.author.trim().isEmpty ||
        payload.availableQuantity < 0 ||
        payload.price < 0) {
      throw ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_validation',
        ),
      );
    }

    final updatedMap = <String, dynamic>{
      ...booksList[targetIndex],
      'title': payload.title.trim(),
      'author': payload.author.trim(),
      'category_id': categoryMap['id'],
      'category_name_ar': categoryMap['name_ar'],
      'category_name_en': categoryMap['name_en'],
      'available_quantity': payload.availableQuantity,
      'price': payload.price,
      'description': payload.description.trim(),
      'cover_url': payload.normalizedCoverUrl,
    };

    booksList[targetIndex] = updatedMap;
    _database.books.value = booksList;
    _database.recalculateCategoryCounts();

    return _hydrateBook(
      updatedMap,
      favoriteIds: _database.favoriteBookIds.value,
    );
  }

  @override
  Future<BookModel> adjustStock(int bookId, int newQuantity) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final booksList = _database.books.value
        .map((book) => Map<String, dynamic>.from(book))
        .toList();
    final targetIndex = booksList.indexWhere((book) => book['id'] == bookId);
    if (targetIndex == -1) {
      throw ApiException(
        type: ApiErrorType.notFound,
        statusCode: 404,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_not_found',
        ),
      );
    }

    final safeQuantity = newQuantity < 0 ? 0 : newQuantity;
    booksList[targetIndex]['available_quantity'] = safeQuantity;
    _database.books.value = booksList;

    return _hydrateBook(
      booksList[targetIndex],
      favoriteIds: _database.favoriteBookIds.value,
    );
  }

  BookModel _hydrateBook(
    Map<String, dynamic> rawBookMap, {
    required Set<int> favoriteIds,
  }) {
    final ownerId = rawBookMap['owner_id'];
    Map<String, dynamic>? ownerRecord;
    if (ownerId != null) {
      for (final user in _database.users.value) {
        if (user['id'] == ownerId) {
          ownerRecord = user;
          break;
        }
      }
    }
    ownerRecord ??= _database.users.value
        .where((user) => user['role'] == 'owner')
        .firstOrNull;

    final hydratedMap = <String, dynamic>{
      ...rawBookMap,
      'owner': ?ownerRecord,
    };
    final book = BookModel.fromJson(hydratedMap);
    return book.copyWith(isFavorite: favoriteIds.contains(book.id));
  }

  Map<String, dynamic>? _resolveOrCreateCategory(BookFormPayload payload) {
    final customName = payload.normalizedCategoryName;
    final customIcon = payload.normalizedCategoryIconKey;

    if (customName != null) {
      final normalized = customName.toLowerCase();
      final categories = _database.categories.value
          .map((cat) => Map<String, dynamic>.from(cat))
          .toList();

      for (var i = 0; i < categories.length; i++) {
        final existingAr =
            categories[i]['name_ar']?.toString().trim().toLowerCase() ?? '';
        final existingEn =
            categories[i]['name_en']?.toString().trim().toLowerCase() ?? '';
        if (existingAr == normalized || existingEn == normalized) {
          if (customIcon != null && categories[i]['icon_key'] != customIcon) {
            categories[i]['icon_key'] = customIcon;
            _database.categories.value = categories;
          }
          return categories[i];
        }
      }

      final nextCategoryId = categories.fold<int>(0, (maxId, item) {
            final raw = item['id'];
            final parsed = raw is int ? raw : int.tryParse('$raw') ?? 0;
            return parsed > maxId ? parsed : maxId;
          }) +
          1;
      final created = <String, dynamic>{
        'id': nextCategoryId,
        'name_ar': customName,
        'name_en': customName,
        'icon_key': customIcon ?? 'book_open',
        'books_count': 0,
      };
      _database.categories.value = <Map<String, dynamic>>[
        ...categories,
        created,
      ];
      return created;
    }

    final existing = _findCategoryMap(payload.categoryId);
    if (existing != null && customIcon != null) {
      final categories = _database.categories.value
          .map((cat) => Map<String, dynamic>.from(cat))
          .toList();
      final idx = categories.indexWhere((c) => c['id'] == payload.categoryId);
      if (idx != -1 && categories[idx]['icon_key'] != customIcon) {
        categories[idx]['icon_key'] = customIcon;
        _database.categories.value = categories;
        return categories[idx];
      }
    }
    return existing;
  }

  Map<String, dynamic>? _findCategoryMap(int categoryId) {
    for (final category in _database.categories.value) {
      if (category['id'] == categoryId) {
        return category;
      }
    }
    return null;
  }
}
