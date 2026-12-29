import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kitabi/core/config/app_config.dart';
import 'package:kitabi/core/localization/ar_strings.dart';
import 'package:kitabi/core/localization/en_strings.dart';
import 'package:kitabi/core/localization/locale_cubit.dart';
import 'package:kitabi/core/network/api_endpoints.dart';
import 'package:kitabi/core/network/api_exception.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/core/routing/app_router.dart';
import 'package:kitabi/core/widgets/kitabi_widgets.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_state.dart';
import 'package:kitabi/features/books/data/models/book_form_payload.dart';
import 'package:kitabi/features/books/data/models/book_model.dart';
import 'package:kitabi/features/books/data/models/category_model.dart';
import 'package:kitabi/features/books/data/repositories/books_repository.dart';
import 'package:kitabi/features/books/data/repositories/remote_books_repository.dart';
import 'package:kitabi/features/books/presentation/cubit/books_cubit.dart';
import 'package:kitabi/features/books/presentation/cubit/books_state.dart';
import 'package:kitabi/features/books/presentation/screens/book_details_screen.dart';
import 'package:kitabi/features/books/presentation/screens/books_catalog_screen.dart';
import 'package:kitabi/features/books/presentation/widgets/animated_search_bar.dart';
import 'package:kitabi/features/books/presentation/widgets/book_card.dart';
import 'package:kitabi/features/books/presentation/widgets/category_chip_bar.dart';
import 'package:kitabi/features/favorites/data/repositories/favorites_repository.dart';
import 'package:kitabi/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:kitabi/features/favorites/presentation/cubit/favorites_state.dart';
import 'package:kitabi/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:kitabi/main.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/test_doubles.dart';

class _FakeSecureStorage extends FlutterSecureStorage {
  final Map<String, String> _store = <String, String>{};

  @override
  Future<void> write({
    required String key,
    required String? value,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value == null) {
      _store.remove(key);
    } else {
      _store[key] = value;
    }
  }

  @override
  Future<String?> read({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    return _store[key];
  }

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    _store.remove(key);
  }
}

typedef _AdapterHandler = ResponseBody Function(RequestOptions options);

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final _AdapterHandler handler;
  final List<RequestOptions> requests = <RequestOptions>[];

  RequestOptions? get lastRequest =>
      requests.isEmpty ? null : requests.last;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

class _SpyBooksRepository implements BooksRepository {
  _SpyBooksRepository(this._inner);

  final BooksRepository _inner;
  final List<({int? categoryId, String? search})> getBooksCalls =
      <({int? categoryId, String? search})>[];
  int getCategoriesCalls = 0;

  @override
  Future<List<CategoryModel>> getCategories() {
    getCategoriesCalls++;
    return _inner.getCategories();
  }

  @override
  Future<List<BookModel>> getBooks({int? categoryId, String? search}) {
    getBooksCalls.add((categoryId: categoryId, search: search));
    return _inner.getBooks(categoryId: categoryId, search: search);
  }

  @override
  Future<BookModel> getBookById(int id) => _inner.getBookById(id);

  @override
  Future<BookModel> addBook(BookFormPayload payload) => _inner.addBook(payload);

  @override
  Future<BookModel> updateBook(int bookId, BookFormPayload payload) =>
      _inner.updateBook(bookId, payload);

  @override
  Future<BookModel> adjustStock(int bookId, int newQuantity) =>
      _inner.adjustStock(bookId, newQuantity);
}

class _StubFavoritesRepository implements FavoritesRepository {
  _StubFavoritesRepository({
    List<BookModel>? initialBooks,
    this.toggleCompleter,
  }) : books = List<BookModel>.from(initialBooks ?? const <BookModel>[]);

  final List<BookModel> books;
  Completer<bool>? toggleCompleter;

  @override
  Future<List<BookModel>> getFavorites() async {
    return List<BookModel>.from(books);
  }

  @override
  Future<bool> toggleFavorite(int bookId) async {
    if (toggleCompleter != null) {
      return toggleCompleter!.future;
    }
    final existingIndex = books.indexWhere((b) => b.id == bookId);
    if (existingIndex >= 0) {
      books.removeAt(existingIndex);
      return false;
    }
    return true;
  }
}

ResponseBody _jsonResponse(dynamic payload, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(payload),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

class _TestAppHarness {
  _TestAppHarness({
    required this.localeCubit,
    required this.authCubit,
    required this.booksCubit,
    required this.favoritesCubit,
    required this.router,
    required this.refreshStream,
  });

  final LocaleCubit localeCubit;
  final AuthCubit authCubit;
  final BooksCubit booksCubit;
  final FavoritesCubit favoritesCubit;
  final GoRouter router;
  final GoRouterRefreshStream refreshStream;

  Future<void> dispose() async {
    refreshStream.dispose();
    router.dispose();
    await favoritesCubit.close();
    await booksCubit.close();
    await authCubit.close();
    await localeCubit.close();
  }
}

Future<_TestAppHarness> _mountKitabiApp(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(360, 690));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final storage = _FakeSecureStorage();
  final localeCubit = LocaleCubit();
  await localeCubit.loadSavedLocale();

  final authRepo = MockAuthRepository(
    secureStorage: storage,
    localeProvider: () => localeCubit.state.languageCode,
    simulatedDelay: const Duration(milliseconds: 30),
  );
  final authCubit = AuthCubit(
    authRepository: authRepo,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final booksRepo = MockBooksRepository(
    localeProvider: () => localeCubit.state.languageCode,
    simulatedDelay: const Duration(milliseconds: 40),
  );
  final booksCubit = BooksCubit(
    booksRepository: booksRepo,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final favoritesRepo = MockFavoritesRepository(
    localeProvider: () => localeCubit.state.languageCode,
    simulatedDelay: const Duration(milliseconds: 40),
  );
  final favoritesCubit = FavoritesCubit(
    favoritesRepository: favoritesRepo,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final refreshStream = GoRouterRefreshStream(authCubit.stream);
  final router = AppRouter.createRouter(
    authCubit: authCubit,
    refreshListenable: refreshStream,
    initialLocation: AppRoutes.login,
  );

  final harness = _TestAppHarness(
    localeCubit: localeCubit,
    authCubit: authCubit,
    booksCubit: booksCubit,
    favoritesCubit: favoritesCubit,
    router: router,
    refreshStream: refreshStream,
  );
  addTearDown(harness.dispose);

  await tester.pumpWidget(
    KitabiApp(
      localeCubit: localeCubit,
      authRepository: authRepo,
      authCubit: authCubit,
      booksRepository: booksRepo,
      booksCubit: booksCubit,
      favoritesRepository: favoritesRepo,
      favoritesCubit: favoritesCubit,
      ordersRepository: MockOrdersRepository(
        localeProvider: () => localeCubit.state.languageCode,
        simulatedDelay: Duration.zero,
      ),
      notificationsRepository: MockNotificationsRepository(
        localeProvider: () => localeCubit.state.languageCode,
        simulatedDelay: Duration.zero,
      ),
      reportsRepository: MockReportsRepository(
        localeProvider: () => localeCubit.state.languageCode,
        simulatedDelay: Duration.zero,
      ),
      router: router,
    ),
  );
  await tester.pump(const Duration(milliseconds: 700));
  return harness;
}

Future<void> _signInWithQuickFill(
  WidgetTester tester, {
  required String quickFillLabel,
}) async {
  final isOwner = quickFillLabel == enStrings['auth_fill_owner'];
  final phoneField = find
      .widgetWithText(KitabiTextField, enStrings['auth_phone_label']!)
      .first;
  await tester.ensureVisible(phoneField);
  await tester.enterText(phoneField, isOwner ? '0922222222' : '0911111111');
  final passField = find
      .widgetWithText(KitabiTextField, enStrings['auth_password_label']!)
      .first;
  await tester.ensureVisible(passField);
  await tester.enterText(passField, 'password123');
  await tester.pump();

  final signInButton = find.text(enStrings['auth_sign_in']!);
  await tester.ensureVisible(signInButton);
  await tester.pump();
  await tester.tap(signInButton);
  await tester.pump(const Duration(milliseconds: 120));
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump(const Duration(milliseconds: 450));
}

Future<void> _pumpCatalogSettled(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump(const Duration(milliseconds: 450));
}

Future<void> _scrollToHitTestable(
  WidgetTester tester,
  Finder finder, {
  required Finder scrollable,
  double delta = 120,
}) async {
  await tester.scrollUntilVisible(
    finder.hitTestable(),
    delta,
    scrollable: scrollable,
  );
  await tester.pump();
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    MockDatabase.instance.reset();
  });

  group('CategoryModel & BookModel', () {
    test(
      'CategoryModel parses snake_case & camelCase, serializes, copies, and localizes',
      () {
        final snake = CategoryModel.fromJson(<String, dynamic>{
          'id': 2,
          'name_ar': 'البرمجة والتقنية',
          'name_en': 'Programming & Tech',
          'icon_key': 'code',
          'books_count': 3,
        });

        expect(snake.id, equals(2));
        expect(snake.localizedName(const Locale('ar')), equals('البرمجة والتقنية'));
        expect(
          snake.localizedName(const Locale('en')),
          equals('Programming & Tech'),
        );
        expect(snake.iconData, equals(PhosphorIconsRegular.code));
        expect(
          snake.toJson(),
          equals(<String, dynamic>{
            'id': 2,
            'name_ar': 'البرمجة والتقنية',
            'name_en': 'Programming & Tech',
            'icon_key': 'code',
            'books_count': 3,
          }),
        );

        final camel = CategoryModel.fromJson(<String, dynamic>{
          'id': '6',
          'nameAr': 'العلوم',
          'nameEn': 'Science',
          'iconKey': 'atom',
          'booksCount': 2,
        });
        expect(camel.id, equals(6));
        expect(camel.iconData, equals(PhosphorIconsRegular.atom));
        expect(camel.booksCount, equals(2));

        final copied = camel.copyWith(booksCount: 9, iconKey: 'compass');
        expect(copied.booksCount, equals(9));
        expect(copied.iconData, equals(PhosphorIconsRegular.compass));
        expect(copied.nameEn, equals('Science'));
      },
    );

    test(
      'BookModel parses flat & nested category JSON, serializes, copies, and checks availability',
      () {
        final nestedJson = <String, dynamic>{
          'id': 5,
          'title': 'Designing Data-Intensive Applications',
          'author': 'Martin Kleppmann',
          'available_quantity': 0,
          'price': 9.5,
          'description': 'Distributed systems guide',
          'cover_url': 'https://covers.openlibrary.org/b/isbn/9781449373320-L.jpg',
          'is_favorite': 1,
          'category': <String, dynamic>{
            'id': 2,
            'name_ar': 'البرمجة والتقنية',
            'name_en': 'Programming & Tech',
          },
        };

        final book = BookModel.fromJson(nestedJson);
        expect(book.id, equals(5));
        expect(book.categoryId, equals(2));
        expect(
          book.localizedCategoryName(const Locale('ar')),
          equals('البرمجة والتقنية'),
        );
        expect(
          book.localizedCategoryName(const Locale('en')),
          equals('Programming & Tech'),
        );
        expect(book.isAvailable, isFalse);
        expect(book.isFavorite, isTrue);
        expect(book.price, equals(9.5));

        final serialized = book.toJson();
        expect(serialized['category_id'], equals(2));
        expect(serialized['available_quantity'], equals(0));
        expect(serialized['is_favorite'], isTrue);

        final restocked = book.copyWith(
          availableQuantity: 4,
          isFavorite: false,
          clearCoverUrl: true,
        );
        expect(restocked.isAvailable, isTrue);
        expect(restocked.isFavorite, isFalse);
        expect(restocked.coverUrl, isNull);
        expect(restocked.title, equals(book.title));
      },
    );
  });

  group('MockDatabase Seeding', () {
    test('seeds 6 categories, 15 books, out-of-stock books, and initial favorites', () {
      final db = MockDatabase.instance;
      db.ensureSeeded();

      expect(db.categories.value.length, equals(6));
      expect(db.books.value.length, equals(15));
      expect(db.favoriteBookIds.value, equals(<int>{1, 4}));

      final parsedCategories = db.categories.value
          .map(CategoryModel.fromJson)
          .toList();
      final totalCategoryBooks = parsedCategories.fold<int>(
        0,
        (sum, category) => sum + category.booksCount,
      );
      expect(totalCategoryBooks, equals(15));

      final parsedBooks = db.books.value.map(BookModel.fromJson).toList();
      expect(parsedBooks.any((book) => !book.isAvailable), isTrue);
      expect(parsedBooks.where((book) => !book.isAvailable).length, equals(2));

      // Idempotency and reset verification
      db.ensureSeeded();
      expect(db.books.value.length, equals(15));

      db.reset();
      expect(db.categories.value, isEmpty);
      expect(db.books.value, isEmpty);
      expect(db.favoriteBookIds.value, isEmpty);
    });
  });

  group('MockBooksRepository', () {
    test(
      'supports category filter, title/category/author search, combined filter, and 404 lookup',
      () async {
        final repo = MockBooksRepository(
          localeProvider: () => 'en',
          simulatedDelay: Duration.zero,
        );

        final categories = await repo.getCategories();
        expect(categories.length, equals(6));
        expect(categories.first.booksCount, equals(3));

        final allBooks = await repo.getBooks();
        expect(allBooks.length, equals(15));
        expect(allBooks.firstWhere((b) => b.id == 1).isFavorite, isTrue);
        expect(allBooks.firstWhere((b) => b.id == 2).isFavorite, isFalse);

        // Category filter
        final techBooks = await repo.getBooks(categoryId: 2);
        expect(techBooks.length, equals(3));
        expect(techBooks.every((b) => b.categoryId == 2), isTrue);

        // Search by title (EN & AR)
        final byEnTitle = await repo.getBooks(search: 'Clean Code');
        expect(byEnTitle.map((b) => b.id).toList(), equals(<int>[2]));

        final byArTitle = await repo.getBooks(search: 'قواعد العشق');
        expect(byArTitle.map((b) => b.id).toList(), equals(<int>[1]));

        // Search by Arabic & English category names (and matching title)
        final byArCategory = await repo.getBooks(search: 'الفلسفة');
        expect(byArCategory.map((b) => b.id).toList(), equals(<int>[12, 13]));

        final byEnCategory = await repo.getBooks(search: 'Self-Development');
        expect(byEnCategory.map((b) => b.id).toList(), equals(<int>[4, 11]));

        final byHistoryQuery = await repo.getBooks(search: 'History');
        expect(
          byHistoryQuery.map((b) => b.id).toList(),
          equals(<int>[3, 9, 10, 15]),
        );

        // Search by author
        final byAuthor = await repo.getBooks(search: 'Orwell');
        expect(byAuthor.map((b) => b.title).toList(), equals(<String>['1984']));

        // Combined category + search
        final combinedMatch = await repo.getBooks(
          categoryId: 3,
          search: 'Harari',
        );
        expect(combinedMatch.length, equals(1));
        expect(combinedMatch.first.id, equals(9));

        final combinedEmpty = await repo.getBooks(
          categoryId: 1,
          search: 'Harari',
        );
        expect(combinedEmpty, isEmpty);

        // Single book fetch & 404 ApiException
        final found = await repo.getBookById(4);
        expect(found.title, equals('Atomic Habits'));
        expect(found.isFavorite, isTrue);

        await expectLater(
          () => repo.getBookById(999),
          throwsA(
            isA<ApiException>()
                .having((e) => e.type, 'type', ApiErrorType.notFound)
                .having((e) => e.statusCode, 'statusCode', 404)
                .having((e) => e.message, 'message', enStrings['error_not_found']),
          ),
        );
      },
    );
  });

  group('RemoteBooksRepository & RemoteFavoritesRepository', () {
    test('calls Laravel REST endpoints with expected paths and query params', () async {
      final storage = _FakeSecureStorage();
      final dio = Dio(BaseOptions(baseUrl: AppConfig.baseUrl));
      final adapter = _FakeHttpClientAdapter((options) {
        if (options.path == ApiEndpoints.categories) {
          return _jsonResponse(<String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 2,
                'name_ar': 'البرمجة والتقنية',
                'name_en': 'Programming & Tech',
                'icon_key': 'code',
                'books_count': 1,
              },
            ],
          });
        }
        if (options.path == ApiEndpoints.books) {
          return _jsonResponse(<String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 2,
                'title': 'Clean Code',
                'author': 'Robert C. Martin',
                'category_id': 2,
                'category_name_ar': 'البرمجة والتقنية',
                'category_name_en': 'Programming & Tech',
                'available_quantity': 4,
                'price': 8.5,
                'description': 'Clean code handbook',
                'is_favorite': false,
              },
            ],
          });
        }
        if (options.path == ApiEndpoints.bookDetail(5)) {
          return _jsonResponse(<String, dynamic>{
            'data': <String, dynamic>{
              'id': 5,
              'title': 'DDIA',
              'author': 'Martin Kleppmann',
              'category': <String, dynamic>{
                'id': 2,
                'name_ar': 'البرمجة والتقنية',
                'name_en': 'Programming & Tech',
              },
              'available_quantity': 0,
              'price': 9.5,
              'description': 'Distributed systems',
              'is_favorite': true,
            },
          });
        }
        if (options.path == ApiEndpoints.favorites) {
          return _jsonResponse(<String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 4,
                'title': 'Atomic Habits',
                'author': 'James Clear',
                'category_id': 4,
                'category_name_ar': 'تطوير الذات',
                'category_name_en': 'Self-Development',
                'available_quantity': 7,
                'price': 6.5,
                'description': 'Habit building',
              },
            ],
          });
        }
        if (options.path == ApiEndpoints.toggleFavorite(4)) {
          return _jsonResponse(<String, dynamic>{
            'data': <String, dynamic>{'is_favorite': false},
          });
        }
        return _jsonResponse(<String, dynamic>{'message': 'Not found'}, statusCode: 404);
      });
      dio.httpClientAdapter = adapter;

      final client = DioClient(
        localeProvider: () => 'en',
        secureStorage: storage,
        dio: dio,
      );
      final remoteBooks = RemoteBooksRepository(dioClient: client);
      final remoteFavorites = RemoteFavoritesRepository(dioClient: client);

      final categories = await remoteBooks.getCategories();
      expect(categories.length, equals(1));
      expect(adapter.lastRequest?.path, equals('/categories'));
      expect(adapter.lastRequest?.method, equals('GET'));

      final books = await remoteBooks.getBooks(categoryId: 2, search: ' Clean ');
      expect(books.length, equals(1));
      expect(adapter.lastRequest?.path, equals('/books'));
      expect(adapter.lastRequest?.queryParameters, equals(<String, dynamic>{
        'category_id': 2,
        'search': 'Clean',
        'per_page': 100,
      }));
      expect(
        adapter.lastRequest?.uri.toString(),
        endsWith('/books?category_id=2&search=Clean&per_page=100'),
      );

      final detail = await remoteBooks.getBookById(5);
      expect(detail.id, equals(5));
      expect(detail.isAvailable, isFalse);
      expect(adapter.lastRequest?.path, equals('/books/5'));

      final favorites = await remoteFavorites.getFavorites();
      expect(favorites.length, equals(1));
      expect(favorites.first.isFavorite, isTrue);
      expect(adapter.lastRequest?.path, equals('/favorites'));

      final toggled = await remoteFavorites.toggleFavorite(4);
      expect(toggled, isFalse);
      expect(adapter.lastRequest?.method, equals('POST'));
      expect(adapter.lastRequest?.path, equals('/favorites/4/toggle'));
    });
  });

  group('BooksCubit & FavoritesCubit', () {
    test(
      'BooksCubit handles loadCatalog, selectCategory, 300ms debounced search, resetFilters, and refreshCatalog',
      () async {
        final spyRepo = _SpyBooksRepository(
          MockBooksRepository(
            localeProvider: () => 'en',
            simulatedDelay: Duration.zero,
          ),
        );
        final cubit = BooksCubit(booksRepository: spyRepo);
        addTearDown(cubit.close);

        expect(cubit.state, isA<BooksInitial>());

        await cubit.loadCatalog();
        expect(cubit.state, isA<BooksLoaded>());
        var loaded = cubit.state as BooksLoaded;
        expect(loaded.categories.length, equals(6));
        expect(loaded.books.length, equals(15));
        expect(spyRepo.getCategoriesCalls, equals(1));
        expect(spyRepo.getBooksCalls.length, equals(1));

        // Category selection
        await cubit.selectCategory(2);
        loaded = cubit.state as BooksLoaded;
        expect(loaded.selectedCategoryId, equals(2));
        expect(loaded.books.length, equals(3));
        expect(loaded.hasActiveFilters, isTrue);

        // 300ms debounced search coalesces rapid typing
        final callsBeforeSearch = spyRepo.getBooksCalls.length;
        cubit.search('Cl');
        await Future<void>.delayed(const Duration(milliseconds: 80));
        cubit.search('Clean');
        await Future<void>.delayed(const Duration(milliseconds: 150));
        expect(spyRepo.getBooksCalls.length, equals(callsBeforeSearch));

        await Future<void>.delayed(const Duration(milliseconds: 220));
        expect(spyRepo.getBooksCalls.length, equals(callsBeforeSearch + 1));
        expect(
          spyRepo.getBooksCalls.last,
          equals((categoryId: 2, search: 'Clean')),
        );
        loaded = cubit.state as BooksLoaded;
        expect(loaded.books.map((b) => b.id).toList(), equals(<int>[2]));

        // Reset filters
        await cubit.resetFilters();
        loaded = cubit.state as BooksLoaded;
        expect(loaded.selectedCategoryId, isNull);
        expect(loaded.searchQuery, isEmpty);
        expect(loaded.hasActiveFilters, isFalse);
        expect(loaded.books.length, equals(15));

        // Pull-to-refresh preserves loaded books while refreshing
        final emitted = <BooksState>[];
        final sub = cubit.stream.listen(emitted.add);
        addTearDown(sub.cancel);

        await cubit.refreshCatalog();
        await Future<void>.delayed(Duration.zero);
        expect(
          emitted.any((s) => s is BooksLoaded && s.isRefreshing),
          isTrue,
        );
        expect(emitted.last, isA<BooksLoaded>());
        expect((emitted.last as BooksLoaded).isRefreshing, isFalse);
      },
    );

    test(
      'FavoritesCubit performs optimistic toggle and rolls back with actionError on error',
      () async {
        const book1 = BookModel(
          id: 1,
          title: 'Book One',
          author: 'Author One',
          categoryId: 1,
          categoryNameAr: 'الأدب',
          categoryNameEn: 'Literature',
          availableQuantity: 5,
          price: 5.5,
          description: 'Desc 1',
          isFavorite: true,
        );
        const book2 = BookModel(
          id: 2,
          title: 'Book Two',
          author: 'Author Two',
          categoryId: 2,
          categoryNameAr: 'البرمجة والتقنية',
          categoryNameEn: 'Programming & Tech',
          availableQuantity: 4,
          price: 8.5,
          description: 'Desc 2',
        );

        final completer = Completer<bool>();
        final repo = _StubFavoritesRepository(
          initialBooks: <BookModel>[book1],
          toggleCompleter: completer,
        );
        final cubit = FavoritesCubit(
          favoritesRepository: repo,
          localeProvider: () => 'en',
        );
        addTearDown(cubit.close);

        await cubit.loadFavorites();
        expect(cubit.favoriteIds, equals(<int>{1}));

        // Optimistic add updates state synchronously before repo resolves
        final addFuture = cubit.toggleFavorite(book2);
        expect(cubit.favoriteIds, equals(<int>{1, 2}));
        expect(cubit.isFavorite(2), isTrue);

        completer.complete(true);
        final result = await addFuture;
        expect(result, isTrue);
        expect(cubit.favoriteIds, equals(<int>{1, 2}));

        // Rollback with actionError on repository failure
        final failingCompleter = Completer<bool>();
        repo.toggleCompleter = failingCompleter;
        final removeFuture = cubit.toggleFavorite(book1);

        // Optimistically removed before error arrives
        expect(cubit.favoriteIds, equals(<int>{2}));

        failingCompleter.completeError(
          const ApiException(
            type: ApiErrorType.server,
            statusCode: 500,
            message: 'Server failed to toggle favorite',
          ),
        );
        final failedResult = await removeFuture;
        expect(failedResult, isTrue); // Restored previous wasFavorite=true
        expect(cubit.favoriteIds, equals(<int>{1, 2}));
        expect(cubit.favoriteBooks.map((b) => b.id).toList(), equals(<int>[1, 2]));
        expect(cubit.state, isA<FavoritesLoaded>());
        expect(
          (cubit.state as FavoritesLoaded).actionError,
          equals('Server failed to toggle favorite'),
        );

        cubit.clearActionError();
        expect((cubit.state as FavoritesLoaded).actionError, isNull);
      },
    );
  });

  group('End-to-End Books & Favorites UI Flows (360x690)', () {
    testWidgets(
      'Borrower Flow: Catalog, filters/search, out-of-stock, Hero details, Favorites sync, empty Explore & AR RTL',
      (tester) async {
        final harness = await _mountKitabiApp(tester);

        await _signInWithQuickFill(
          tester,
          quickFillLabel: enStrings['auth_fill_borrower']!,
        );
        expect(harness.authCubit.state, isA<Authenticated>());
        expect(find.byType(BooksCatalogScreen), findsOneWidget);

        // 1. Greeting, AnimatedSearchBar, CategoryChipBar (All + 6 categories), BookCard grid
        expect(find.text('Hello, Ahmad'), findsOneWidget);
        expect(
          find.text(enStrings['catalog_borrower_subtitle']!),
          findsOneWidget,
        );
        expect(find.byType(AnimatedSearchBar), findsOneWidget);
        expect(find.byType(CategoryChipBar), findsOneWidget);
        expect(find.text('15 books'), findsOneWidget);
        expect(find.byType(BookCard), findsWidgets);

        final categoryScrollable = find.descendant(
          of: find.byType(CategoryChipBar),
          matching: find.byType(Scrollable),
        );
        Finder categoryChip(String label) => find.descendant(
          of: find.byType(CategoryChipBar),
          matching: find.text(label),
        );
        Finder catalogCardBody(int bookId) => find.descendant(
          of: find.byKey(ValueKey<int>(bookId)),
          matching: find.byType(KitabiCard),
        );
        Finder favoriteCardBody(int bookId) => find.descendant(
          of: find.byKey(ValueKey<String>('favorite_book_$bookId')),
          matching: find.byType(KitabiCard),
        );

        expect(
          categoryChip(enStrings['catalog_all_categories']!),
          findsOneWidget,
        );
        for (final categoryName in const <String>[
          'Literature',
          'Programming & Tech',
          'History',
          'Self-Development',
          'Philosophy',
          'Science',
        ]) {
          await _scrollToHitTestable(
            tester,
            categoryChip(categoryName),
            scrollable: categoryScrollable,
          );
          expect(categoryChip(categoryName), findsOneWidget);
        }

        // Scroll back to All, then verify Out of Stock badge in catalog grid
        await _scrollToHitTestable(
          tester,
          categoryChip(enStrings['catalog_all_categories']!),
          scrollable: categoryScrollable,
          delta: -150,
        );
        final catalogScrollable = find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        );
        final outOfStockBook5 = find.descendant(
          of: find.byKey(const ValueKey<int>(5)),
          matching: find.text(enStrings['catalog_out_of_stock']!),
        );
        await _scrollToHitTestable(
          tester,
          outOfStockBook5,
          scrollable: catalogScrollable,
          delta: 200,
        );
        expect(outOfStockBook5, findsOneWidget);
        await _scrollToHitTestable(
          tester,
          find.text('15 books'),
          scrollable: catalogScrollable,
          delta: -240,
        );

        // 2. Category filter + EN & AR search + empty state + Reset Filters
        await _scrollToHitTestable(
          tester,
          categoryChip('Programming & Tech'),
          scrollable: categoryScrollable,
        );
        await tester.tap(categoryChip('Programming & Tech'));
        await _pumpCatalogSettled(tester);
        expect(find.text('3 books'), findsOneWidget);
        expect(
          find.text('Designing Data-Intensive Applications'),
          findsOneWidget,
        );

        final searchField = find.descendant(
          of: find.byType(AnimatedSearchBar),
          matching: find.byType(TextField),
        );
        await tester.enterText(searchField, 'Clean');
        await _pumpCatalogSettled(tester);
        expect(find.text('1 books'), findsOneWidget);
        expect(
          find.text('Clean Code: A Handbook of Agile Software Craftsmanship'),
          findsWidgets,
        );

        // Switch back to All, clear search, and search in Arabic (category name)
        await _scrollToHitTestable(
          tester,
          categoryChip(enStrings['catalog_all_categories']!),
          scrollable: categoryScrollable,
          delta: -150,
        );
        await tester.tap(categoryChip(enStrings['catalog_all_categories']!));
        await _pumpCatalogSettled(tester);

        await tester.tap(find.byTooltip(enStrings['catalog_clear_search']!));
        await _pumpCatalogSettled(tester);

        await tester.enterText(searchField, 'الفلسفة');
        await _pumpCatalogSettled(tester);
        expect(find.text('2 books'), findsOneWidget);
        expect(find.text('رسالة في الفلسفة الأولى'), findsWidgets);
        expect(find.byKey(const ValueKey<int>(12)), findsOneWidget);
        expect(find.text('Meditations'), findsWidgets);

        // Trigger empty state and restore via Reset Filters
        await tester.enterText(searchField, 'zzzz_no_matching_book');
        await _pumpCatalogSettled(tester);
        expect(find.text(enStrings['catalog_empty_title']!), findsOneWidget);

        await tester.tap(find.text(enStrings['catalog_reset_filters']!));
        await _pumpCatalogSettled(tester);
        expect(find.text('15 books'), findsOneWidget);
        expect(tester.widget<TextField>(searchField).controller?.text, isEmpty);

        // 3. Toggle favorite heart on Book #2 -> verify synchronization in Favorites tab
        final book2CatalogCard = find.byKey(const ValueKey<int>(2));
        final book2CatalogHeart = find.descendant(
          of: book2CatalogCard,
          matching: find.byTooltip(enStrings['favorites_toggle_tooltip']!),
        );
        expect(
          find.descendant(
            of: book2CatalogCard,
            matching: find.byIcon(PhosphorIconsRegular.heart),
          ),
          findsOneWidget,
        );
        await tester.tap(book2CatalogHeart);
        await tester.pump(const Duration(milliseconds: 250));
        expect(harness.favoritesCubit.isFavorite(2), isTrue);
        expect(
          find.descendant(
            of: book2CatalogCard,
            matching: find.byIcon(PhosphorIconsFill.heart),
          ),
          findsOneWidget,
        );

        // Switch to Favorites tab
        await tester.tap(find.text(enStrings['nav_favorites']!));
        await _pumpCatalogSettled(tester);
        expect(find.byType(FavoritesScreen), findsOneWidget);
        expect(find.text('3 books'), findsOneWidget);

        final favoritesScrollable = find.descendant(
          of: find.byType(GridView),
          matching: find.byType(Scrollable),
        );
        await _scrollToHitTestable(
          tester,
          favoriteCardBody(2),
          scrollable: favoritesScrollable,
          delta: 140,
        );
        expect(favoriteCardBody(2), findsOneWidget);

        // 4. Tap Book #2 -> BookDetailsScreen opens via Hero transition
        await tester.tap(favoriteCardBody(2));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.byType(BookDetailsScreen), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (widget) => widget is Hero && widget.tag == 'book-cover-2',
          ),
          findsOneWidget,
        );
        expect(
          find.text('Clean Code: A Handbook of Agile Software Craftsmanship'),
          findsWidgets,
        );
        expect(find.text('By Robert C. Martin'), findsOneWidget);

        // Scroll down to reveal Key Metrics Strip & Description on 360x690
        final detailsScrollable = find.descendant(
          of: find.byType(BookDetailsScreen),
          matching: find.byType(Scrollable),
        );
        await _scrollToHitTestable(
          tester,
          find.text(enStrings['book_details_available_label']!),
          scrollable: detailsScrollable,
          delta: 160,
        );
        expect(
          find.text(enStrings['book_details_price_label']!),
          findsWidgets,
        );
        expect(find.text('8.5 ل.س'), findsWidgets);
        expect(
          find.text(enStrings['book_details_available_label']!),
          findsOneWidget,
        );
        expect(find.text('4'), findsOneWidget);
        expect(
          find.text(enStrings['book_details_category_label']!),
          findsOneWidget,
        );
        expect(find.text('Programming & Tech'), findsWidgets);

        await _scrollToHitTestable(
          tester,
          find.text(enStrings['book_details_about_heading']!),
          scrollable: detailsScrollable,
          delta: 200,
        );
        expect(
          find.text(enStrings['book_details_about_heading']!),
          findsOneWidget,
        );
        expect(
          find.textContaining('readable, maintainable, and testable code'),
          findsOneWidget,
        );

        await tester.tap(find.text(enStrings['book_details_request_borrow']!));
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          find.text(enStrings['book_details_added_toast']!),
          findsOneWidget,
        );
        expect(
          find.text(enStrings['book_details_added_to_basket']!),
          findsOneWidget,
        );
        // Let the floating SnackBar entrance + 4s timer + exit dismiss cleanly.
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 4100));
        await tester.pump(const Duration(milliseconds: 350));

        // 5. Toggle heart in BookDetailsScreen app bar -> navigate back -> verify sync
        await tester.tap(
          find.byTooltip(enStrings['favorites_toggle_tooltip']!),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(harness.favoritesCubit.isFavorite(2), isFalse);

        await tester.tap(find.byType(BackButtonIcon));
        await _pumpCatalogSettled(tester);

        expect(find.byType(FavoritesScreen), findsOneWidget);
        expect(find.text('2 books'), findsOneWidget);
        expect(find.byKey(const ValueKey('favorite_book_2')), findsNothing);

        // Verify Catalog also stays synchronized
        await tester.tap(find.text(enStrings['nav_library']!));
        await _pumpCatalogSettled(tester);
        expect(
          find.descendant(
            of: find.byKey(const ValueKey<int>(2)),
            matching: find.byIcon(PhosphorIconsRegular.heart),
          ),
          findsOneWidget,
        );

        // 6. Remove all favorites -> empty Favorites state -> Explore Library returns to Library
        await tester.tap(find.text(enStrings['nav_favorites']!));
        await _pumpCatalogSettled(tester);

        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey('favorite_book_1')),
            matching: find.byTooltip(enStrings['favorites_toggle_tooltip']!),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('1 books'), findsOneWidget);

        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey('favorite_book_4')),
            matching: find.byTooltip(enStrings['favorites_toggle_tooltip']!),
          ),
        );
        await _pumpCatalogSettled(tester);

        expect(find.text(enStrings['favorites_empty_title']!), findsOneWidget);
        expect(
          find.text(enStrings['favorites_explore_library']!),
          findsOneWidget,
        );

        await tester.tap(find.text(enStrings['favorites_explore_library']!));
        await _pumpCatalogSettled(tester);
        expect(find.byType(BooksCatalogScreen), findsOneWidget);

        // 7. Toggle AR/EN from Profile settings (no LanguageToggleButton on main Catalog)
        expect(find.byType(LanguageToggleButton), findsNothing);
        await tester.tap(find.text(enStrings['nav_profile']!));
        await _pumpCatalogSettled(tester);
        final borrowerLangToggle = find.byType(LanguageToggleButton).first;
        await tester.ensureVisible(borrowerLangToggle);
        await tester.tap(borrowerLangToggle);
        await _pumpCatalogSettled(tester);
        await tester.tap(find.text(arStrings['nav_library']!));
        await _pumpCatalogSettled(tester);

        expect(
          Directionality.of(tester.element(find.byType(Scaffold).first)),
          equals(TextDirection.rtl),
        );
        expect(find.text('أهلاً، أحمد'), findsOneWidget);
        expect(
          find.text(arStrings['catalog_borrower_subtitle']!),
          findsOneWidget,
        );
        expect(find.text(arStrings['catalog_search_hint']!), findsOneWidget);
        expect(find.text(arStrings['catalog_all_categories']!), findsOneWidget);
        expect(find.text('الأدب'), findsWidgets);
        expect(find.text(arStrings['nav_library']!), findsOneWidget);
        expect(find.text('15 كتاب'), findsOneWidget);

        // Verify BookDetailsScreen in Arabic RTL has zero overflows
        await tester.tap(catalogCardBody(1));
        await _pumpCatalogSettled(tester);
        expect(
          Directionality.of(tester.element(find.byType(BookDetailsScreen))),
          equals(TextDirection.rtl),
        );
        expect(
          find.text(arStrings['book_details_request_borrow']!),
          findsOneWidget,
        );
        await tester.tap(find.byType(BackButtonIcon));
        await _pumpCatalogSettled(tester);

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Owner Flow: Catalog shows owner subtitle, + Add Book FAB, hides hearts, and BookDetails shows Step 5 notice',
      (tester) async {
        final harness = await _mountKitabiApp(tester);

        await _signInWithQuickFill(
          tester,
          quickFillLabel: enStrings['auth_fill_owner']!,
        );
        expect(harness.authCubit.state, isA<Authenticated>());
        expect(find.byType(BooksCatalogScreen), findsOneWidget);

        expect(find.text('Hello, Kitabi'), findsOneWidget);
        expect(
          find.text(enStrings['catalog_owner_subtitle']!),
          findsOneWidget,
        );
        expect(find.text(enStrings['catalog_add_book']!), findsOneWidget);

        // Owner catalog hides favorite hearts on all BookCards
        expect(
          find.byTooltip(enStrings['favorites_toggle_tooltip']!),
          findsNothing,
        );
        expect(find.byIcon(PhosphorIconsRegular.heart), findsNothing);
        expect(find.byIcon(PhosphorIconsFill.heart), findsNothing);

        // Tap + Add Book FAB -> opens AddEditBookScreen, then return cleanly
        await tester.tap(find.text(enStrings['catalog_add_book']!));
        await _pumpCatalogSettled(tester);
        expect(find.text(enStrings['book_form_add_title']!), findsOneWidget);
        await tester.tap(find.byType(BackButtonIcon));
        await _pumpCatalogSettled(tester);

        // Open BookDetailsScreen -> hides heart and shows Edit Book + Quick Stock actions
        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey<int>(1)),
            matching: find.byType(KitabiCard),
          ),
        );
        await _pumpCatalogSettled(tester);

        expect(find.byType(BookDetailsScreen), findsOneWidget);
        expect(
          find.byTooltip(enStrings['favorites_toggle_tooltip']!),
          findsNothing,
        );
        expect(
          find.text(enStrings['book_details_edit_btn']!),
          findsOneWidget,
        );
        expect(
          find.text(enStrings['book_details_quick_stock_btn']!),
          findsNothing,
        );
        expect(
          find.text(enStrings['book_details_request_borrow']!),
          findsNothing,
        );

        // Navigate back and verify Arabic RTL Owner state without overflows
        await tester.tap(find.byType(BackButtonIcon));
        await _pumpCatalogSettled(tester);

        expect(find.byType(LanguageToggleButton), findsNothing);
        await tester.tap(find.text(enStrings['nav_profile']!));
        await _pumpCatalogSettled(tester);
        final ownerLangToggle = find.byType(LanguageToggleButton).first;
        await tester.ensureVisible(ownerLangToggle);
        await tester.tap(ownerLangToggle);
        await _pumpCatalogSettled(tester);
        await tester.tap(find.text(arStrings['nav_inventory']!));
        await _pumpCatalogSettled(tester);
        expect(
          Directionality.of(tester.element(find.byType(Scaffold).first)),
          equals(TextDirection.rtl),
        );
        expect(
          find.text(arStrings['catalog_owner_subtitle']!),
          findsOneWidget,
        );
        expect(find.text(arStrings['catalog_add_book']!), findsOneWidget);

        expect(tester.takeException(), isNull);
      },
    );
  });
}
