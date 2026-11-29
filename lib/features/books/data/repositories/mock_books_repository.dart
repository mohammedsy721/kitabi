import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/mock/mock_database.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../models/book_form_payload.dart';
import '../models/book_model.dart';
import '../models/category_model.dart';
import 'books_repository.dart';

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
      final book = BookModel.fromJson(bookMap);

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

      results.add(book.copyWith(isFavorite: favoriteIds.contains(book.id)));
    }

    return results;
  }

  @override
  Future<BookModel> getBookById(int id) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final favoriteIds = _database.favoriteBookIds.value;
    for (final bookMap in _database.books.value) {
      final book = BookModel.fromJson(bookMap);
      if (book.id == id) {
        return book.copyWith(isFavorite: favoriteIds.contains(book.id));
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

    final categoryMap = _findCategoryMap(payload.categoryId);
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

    final newBookMap = <String, dynamic>{
      'id': nextId,
      'title': payload.title.trim(),
      'author': payload.author.trim(),
      'category_id': payload.categoryId,
      'category_name_ar': categoryMap['name_ar'],
      'category_name_en': categoryMap['name_en'],
      'available_quantity': payload.availableQuantity,
      'price': payload.price,
      'description': payload.description.trim(),
      'cover_url': payload.normalizedCoverUrl,
    };

    _database.books.value = <Map<String, dynamic>>[
      newBookMap,
      ..._database.books.value,
    ];
    _database.recalculateCategoryCounts();

    return BookModel.fromJson(newBookMap);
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

    final categoryMap = _findCategoryMap(payload.categoryId);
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
      'category_id': payload.categoryId,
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

    final isFav = _database.favoriteBookIds.value.contains(bookId);
    return BookModel.fromJson(updatedMap).copyWith(isFavorite: isFav);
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

    final isFav = _database.favoriteBookIds.value.contains(bookId);
    return BookModel.fromJson(booksList[targetIndex]).copyWith(
      isFavorite: isFav,
    );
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
