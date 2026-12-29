import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kitabi/core/localization/app_localizations.dart';
import 'package:kitabi/core/localization/ar_strings.dart';
import 'package:kitabi/core/localization/en_strings.dart';
import 'package:kitabi/core/localization/locale_cubit.dart';
import 'package:kitabi/core/network/api_endpoints.dart';
import 'package:kitabi/core/network/api_exception.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/core/routing/app_router.dart';
import 'package:kitabi/core/theme/app_theme.dart';
import 'package:kitabi/core/widgets/kitabi_widgets.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:kitabi/features/books/data/models/book_form_payload.dart';
import 'package:kitabi/features/books/data/models/book_model.dart';
import 'package:kitabi/features/books/data/repositories/books_repository.dart';
import 'package:kitabi/features/books/data/repositories/remote_books_repository.dart';
import 'package:kitabi/features/books/presentation/cubit/book_form_cubit.dart';
import 'package:kitabi/features/books/presentation/cubit/book_form_state.dart';
import 'package:kitabi/features/books/presentation/cubit/books_cubit.dart';
import 'package:kitabi/features/books/presentation/cubit/books_state.dart';
import 'package:kitabi/features/books/presentation/screens/add_edit_book_screen.dart';
import 'package:kitabi/features/books/presentation/screens/book_details_screen.dart';
import 'package:kitabi/features/books/presentation/widgets/live_book_preview_card.dart';
import 'package:kitabi/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:kitabi/features/orders/data/models/order_enums.dart';
import 'package:kitabi/features/orders/data/repositories/remote_orders_repository.dart';
import 'package:kitabi/features/orders/presentation/cubit/borrow_cart_cubit.dart';
import 'package:kitabi/features/orders/presentation/cubit/borrower_orders_cubit.dart';
import 'package:kitabi/features/orders/presentation/cubit/owner_orders_cubit.dart';
import 'package:kitabi/features/orders/presentation/cubit/owner_orders_state.dart';
import 'package:kitabi/features/orders/presentation/screens/order_details_screen.dart';
import 'package:kitabi/features/orders/presentation/screens/owner_orders_screen.dart';
import 'package:kitabi/main.dart';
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

class _RecordingHttpAdapter implements HttpClientAdapter {
  _RecordingHttpAdapter(this.handler);

  final _AdapterHandler handler;
  final List<RequestOptions> requests = <RequestOptions>[];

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
    required this.borrowCartCubit,
    required this.borrowerOrdersCubit,
    required this.ownerOrdersCubit,
    required this.router,
    required this.refreshStream,
  });

  final LocaleCubit localeCubit;
  final AuthCubit authCubit;
  final BooksCubit booksCubit;
  final FavoritesCubit favoritesCubit;
  final BorrowCartCubit borrowCartCubit;
  final BorrowerOrdersCubit borrowerOrdersCubit;
  final OwnerOrdersCubit ownerOrdersCubit;
  final GoRouter router;
  final GoRouterRefreshStream refreshStream;

  Future<void> dispose() async {
    refreshStream.dispose();
    router.dispose();
    await ownerOrdersCubit.close();
    await borrowerOrdersCubit.close();
    await borrowCartCubit.close();
    await favoritesCubit.close();
    await booksCubit.close();
    await authCubit.close();
    await localeCubit.close();
  }
}

Future<_TestAppHarness> _mountKitabiApp(
  WidgetTester tester, {
  String initialLocale = 'en',
}) async {
  await tester.binding.setSurfaceSize(const Size(360, 690));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final storage = _FakeSecureStorage();
  final localeCubit = LocaleCubit();
  await localeCubit.loadSavedLocale();
  if (initialLocale != 'en') {
    await localeCubit.setLocale(Locale(initialLocale));
  }

  final authRepo = MockAuthRepository(
    secureStorage: storage,
    localeProvider: () => localeCubit.state.languageCode,
    simulatedDelay: const Duration(milliseconds: 25),
  );
  final authCubit = AuthCubit(
    authRepository: authRepo,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final booksRepo = MockBooksRepository(
    localeProvider: () => localeCubit.state.languageCode,
    simulatedDelay: const Duration(milliseconds: 25),
  );
  final booksCubit = BooksCubit(
    booksRepository: booksRepo,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final favoritesRepo = MockFavoritesRepository(
    localeProvider: () => localeCubit.state.languageCode,
    simulatedDelay: const Duration(milliseconds: 25),
  );
  final favoritesCubit = FavoritesCubit(
    favoritesRepository: favoritesRepo,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final ordersRepo = MockOrdersRepository(
    localeProvider: () => localeCubit.state.languageCode,
    simulatedDelay: const Duration(milliseconds: 25),
  );
  final borrowCartCubit = BorrowCartCubit(
    ordersRepository: ordersRepo,
    localeProvider: () => localeCubit.state.languageCode,
  );
  final borrowerOrdersCubit = BorrowerOrdersCubit(
    ordersRepository: ordersRepo,
    localeProvider: () => localeCubit.state.languageCode,
    onStockChanged: () => booksCubit.refreshCatalog(),
  );
  final ownerOrdersCubit = OwnerOrdersCubit(
    ordersRepository: ordersRepo,
    localeProvider: () => localeCubit.state.languageCode,
    onStockChanged: () => booksCubit.refreshCatalog(),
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
    borrowCartCubit: borrowCartCubit,
    borrowerOrdersCubit: borrowerOrdersCubit,
    ownerOrdersCubit: ownerOrdersCubit,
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
      ordersRepository: ordersRepo,
      notificationsRepository: MockNotificationsRepository(
        localeProvider: () => localeCubit.state.languageCode,
        simulatedDelay: Duration.zero,
      ),
      reportsRepository: MockReportsRepository(
        localeProvider: () => localeCubit.state.languageCode,
        simulatedDelay: Duration.zero,
      ),
      walletRepository: MockWalletRepository(
        localeProvider: () => localeCubit.state.languageCode,
        simulatedDelay: Duration.zero,
      ),
      borrowCartCubit: borrowCartCubit,
      borrowerOrdersCubit: borrowerOrdersCubit,
      ownerOrdersCubit: ownerOrdersCubit,
      router: router,
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
  return harness;
}

Future<void> _signInOwner(
  WidgetTester tester, {
  Map<String, String> strings = enStrings,
}) async {
  final phoneField = find
      .widgetWithText(KitabiTextField, strings['auth_phone_label']!)
      .first;
  await tester.ensureVisible(phoneField);
  await tester.enterText(phoneField, '0922222222');
  final passField = find
      .widgetWithText(KitabiTextField, strings['auth_password_label']!)
      .first;
  await tester.ensureVisible(passField);
  await tester.enterText(passField, 'password123');
  await tester.pump();

  final signInBtn = find.text(strings['auth_sign_in']!);
  await tester.ensureVisible(signInBtn);
  await tester.pump();
  await tester.tap(signInBtn);
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump(const Duration(milliseconds: 450));
}

Future<void> _drainSnackBars(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 4200));
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    MockDatabase.instance.reset();
  });

  group('BookFormPayload & Owner Books Repositories', () {
    test('BookFormPayload converts BookModel & serializes Laravel payload cleanly', () {
      final book = BookModel.fromJson(<String, dynamic>{
        'id': 1,
        'title': 'Clean Architecture',
        'author': 'Robert C. Martin',
        'category_id': 2,
        'category_name_ar': 'البرمجة والتقنية',
        'category_name_en': 'Programming & Tech',
        'available_quantity': 4,
        'price': 9.0,
        'description': 'Software architecture principles',
        'cover_url': '  ',
      });

      final payload = BookFormPayload.fromBook(book);
      expect(payload.normalizedCoverUrl, isNull);
      expect(
        payload.toJson(),
        equals(<String, dynamic>{
          'title': 'Clean Architecture',
          'author': 'Robert C. Martin',
          'category_id': 2,
          'available_quantity': 4,
          'price': 9.0,
          'description': 'Software architecture principles',
          'cover_url': null,
        }),
      );
    });

    test('MockBooksRepository supports addBook, updateBook, adjustStock, and category count sync', () async {
      final db = MockDatabase.instance..ensureSeeded();
      final repo = MockBooksRepository(
        database: db,
        simulatedDelay: Duration.zero,
      );

      final initialCategories = await repo.getCategories();
      final techCountBefore =
          initialCategories.firstWhere((c) => c.id == 2).booksCount;
      final litCountBefore =
          initialCategories.firstWhere((c) => c.id == 1).booksCount;

      final added = await repo.addBook(
        const BookFormPayload(
          title: 'Clean Architecture',
          author: 'Robert C. Martin',
          categoryId: 2,
          availableQuantity: 5,
          price: 9.25,
          description: 'A guide to software structure.',
          coverUrl: 'https://covers.openlibrary.org/b/isbn/9780134494166-L.jpg',
        ),
      );
      expect(added.id, equals(16));
      expect(added.categoryNameEn, equals('Programming & Tech'));

      final afterAddCategories = await repo.getCategories();
      expect(
        afterAddCategories.firstWhere((c) => c.id == 2).booksCount,
        equals(techCountBefore + 1),
      );

      // Update book category from Tech (2) -> Literature (1)
      final updated = await repo.updateBook(
        added.id,
        const BookFormPayload(
          title: 'Clean Architecture (Updated)',
          author: 'Uncle Bob',
          categoryId: 1,
          availableQuantity: 3,
          price: 10.0,
          description: 'Updated synopsis',
        ),
      );
      expect(updated.title, equals('Clean Architecture (Updated)'));
      expect(updated.categoryId, equals(1));

      final afterUpdateCategories = await repo.getCategories();
      expect(
        afterUpdateCategories.firstWhere((c) => c.id == 2).booksCount,
        equals(techCountBefore),
      );
      expect(
        afterUpdateCategories.firstWhere((c) => c.id == 1).booksCount,
        equals(litCountBefore + 1),
      );

      // Quick stock adjustment clamps >= 0
      final restocked = await repo.adjustStock(added.id, 12);
      expect(restocked.availableQuantity, equals(12));
      final zeroed = await repo.adjustStock(added.id, -3);
      expect(zeroed.availableQuantity, equals(0));
    });

    test('RemoteBooksRepository hits Sanctum owner endpoints for add, edit, and stock', () async {
      final adapter = _RecordingHttpAdapter((options) {
        return _jsonResponse(<String, dynamic>{
          'data': <String, dynamic>{
            'id': 33,
            'title': 'Domain-Driven Design',
            'author': 'Eric Evans',
            'category_id': 2,
            'category_name_ar': 'البرمجة والتقنية',
            'category_name_en': 'Programming & Tech',
            'available_quantity': 6,
            'price': 11.5,
            'description': 'Tackling complexity in the heart of software.',
            'cover_url': null,
          },
        });
      });

      final customDio = Dio()..httpClientAdapter = adapter;
      final dioClient = DioClient(
        localeProvider: () => 'en',
        secureStorage: _FakeSecureStorage(),
        dio: customDio,
      );
      final repo = RemoteBooksRepository(dioClient: dioClient);

      const payload = BookFormPayload(
        title: 'Domain-Driven Design',
        author: 'Eric Evans',
        categoryId: 2,
        availableQuantity: 6,
        price: 11.5,
        description: 'Tackling complexity in the heart of software.',
      );

      final added = await repo.addBook(payload);
      expect(added.id, equals(33));
      expect(adapter.requests.last.method, equals('POST'));
      expect(adapter.requests.last.path, equals(ApiEndpoints.ownerBooks));

      await repo.updateBook(33, payload);
      expect(adapter.requests.last.method, equals('PUT'));
      expect(adapter.requests.last.path, equals(ApiEndpoints.ownerBookDetail(33)));

      await repo.adjustStock(33, 9);
      expect(adapter.requests.last.method, equals('PATCH'));
      expect(adapter.requests.last.path, equals(ApiEndpoints.ownerBookStock(33)));
      expect(
        adapter.requests.last.data,
        equals(<String, dynamic>{'available_quantity': 9}),
      );
    });
  });

  group('Owner Orders Repository & Cubits', () {
    test('MockOrdersRepository seeds 5 diverse orders, filters by status/payment, toggles payment, and deducts stock via MockDatabase', () async {
      final db = MockDatabase.instance..ensureSeeded();
      final booksRepo = MockBooksRepository(
        database: db,
        simulatedDelay: Duration.zero,
      );
      final ordersRepo = MockOrdersRepository(
        database: db,
        simulatedDelay: Duration.zero,
      );

      final all = await ordersRepo.getAllOwnerOrders();
      expect(all.length, equals(8));
      expect(all.map((o) => o.borrowerName).toSet().length, greaterThanOrEqualTo(3));

      final unpaidSent = await ordersRepo.getAllOwnerOrders(
        status: OrderStatus.sent,
        paymentStatus: PaymentStatus.unpaid,
      );
      expect(unpaidSent.length, equals(1));
      expect(unpaidSent.first.orderNumber, equals('KTB-1005'));

      final paidUpdated = await ordersRepo.updatePaymentStatus(
        1,
        PaymentStatus.paid,
      );
      expect(paidUpdated.paymentStatus, equals(PaymentStatus.paid));

      // Deduct stock once when Owner marks KTB-1001 as Sent
      final qty1Before = (await booksRepo.getBookById(1)).availableQuantity;
      final qty4Before = (await booksRepo.getBookById(4)).availableQuantity;

      final sent = await ordersRepo.updateOrderStatus(
        orderId: 1,
        status: OrderStatus.sent,
        asOwner: true,
      );
      expect(sent.stockDeducted, isTrue);
      expect((await booksRepo.getBookById(1)).availableQuantity, equals(qty1Before - 1));
      expect((await booksRepo.getBookById(4)).availableQuantity, equals(qty4Before - 1));

      // Idempotency: toggling back & forth never double-deducts
      await ordersRepo.updateOrderStatus(
        orderId: 1,
        status: OrderStatus.received,
        asOwner: true,
      );
      await ordersRepo.updateOrderStatus(
        orderId: 1,
        status: OrderStatus.sent,
        asOwner: true,
      );
      expect((await booksRepo.getBookById(1)).availableQuantity, equals(qty1Before - 1));

      // Insufficient stock protection on KTB-1004 (book #3)
      final booksSnapshot = db.books.value.map((b) => Map<String, dynamic>.from(b)).toList();
      for (final b in booksSnapshot) {
        if (b['id'] == 3) b['available_quantity'] = 0;
      }
      db.books.value = booksSnapshot;

      await expectLater(
        ordersRepo.updateOrderStatus(
          orderId: 4,
          status: OrderStatus.sent,
          asOwner: true,
        ),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 422),
        ),
      );
    });

    test('RemoteOrdersRepository sends Owner query filters, status PATCH, and payment-status PATCH', () async {
      final adapter = _RecordingHttpAdapter((options) {
        if (options.method == 'GET' && options.path == ApiEndpoints.ownerOrders) {
          return _jsonResponse(<String, dynamic>{'data': <dynamic>[]});
        }
        return _jsonResponse(<String, dynamic>{
          'data': <String, dynamic>{
            'id': 1,
            'order_number': 'KTB-1001',
            'borrower_id': 1,
            'borrower_name': 'Ahmad',
            'borrower_phone': '0911111111',
            'location': 'Mazzeh',
            'payment_info': 'Cash',
            'status': 'sent',
            'payment_status': 'paid',
            'stock_deducted': true,
            'items': <dynamic>[],
          },
        });
      });

      final customDio = Dio()..httpClientAdapter = adapter;
      final dioClient = DioClient(
        localeProvider: () => 'en',
        secureStorage: _FakeSecureStorage(),
        dio: customDio,
      );
      final repo = RemoteOrdersRepository(dioClient: dioClient);

      await repo.getAllOwnerOrders(
        status: OrderStatus.preparing,
        paymentStatus: PaymentStatus.unpaid,
      );
      expect(adapter.requests.last.path, equals(ApiEndpoints.ownerOrders));
      expect(
        adapter.requests.last.queryParameters,
        equals(<String, dynamic>{
          'status': 'preparing',
          'payment_status': 'unpaid',
        }),
      );

      await repo.updateOrderStatus(
        orderId: 1,
        status: OrderStatus.sent,
        asOwner: true,
      );
      expect(adapter.requests.last.path, equals(ApiEndpoints.ownerOrderStatus(1)));
      expect(adapter.requests.last.data, equals(<String, dynamic>{'status': 'sent'}));

      final paid = await repo.updatePaymentStatus(1, PaymentStatus.paid);
      expect(paid.paymentStatus, equals(PaymentStatus.paid));
      expect(
        adapter.requests.last.path,
        equals(ApiEndpoints.ownerOrderPaymentStatus(1)),
      );
      expect(
        adapter.requests.last.data,
        equals(<String, dynamic>{'payment_status': 'paid'}),
      );
    });

    test('BookFormCubit & OwnerOrdersCubit invoke refresh callbacks cleanly', () async {
      final db = MockDatabase.instance..ensureSeeded();
      final booksRepo = MockBooksRepository(
        database: db,
        simulatedDelay: Duration.zero,
      );
      final ordersRepo = MockOrdersRepository(
        database: db,
        simulatedDelay: Duration.zero,
      );

      var catalogRefreshes = 0;
      final formCubit = BookFormCubit(
        booksRepository: booksRepo,
        onCatalogChanged: () async => catalogRefreshes++,
      );
      addTearDown(formCubit.close);

      final created = await formCubit.addBook(
        const BookFormPayload(
          title: 'Refactoring',
          author: 'Martin Fowler',
          categoryId: 2,
          availableQuantity: 4,
          price: 8.5,
          description: 'Improving the design of existing code.',
        ),
      );
      expect(created, isNotNull);
      expect(formCubit.state.status, equals(BookFormStatus.success));
      expect(catalogRefreshes, equals(1));

      final ownerOrdersCubit = OwnerOrdersCubit(
        ordersRepository: ordersRepo,
        onStockChanged: () async => catalogRefreshes++,
      );
      addTearDown(ownerOrdersCubit.close);

      await ownerOrdersCubit.loadOrders();
      expect(ownerOrdersCubit.state, isA<OwnerOrdersLoaded>());
      expect((ownerOrdersCubit.state as OwnerOrdersLoaded).orders.length, equals(8));

      await ownerOrdersCubit.setPaymentFilter(PaymentStatus.unpaid);
      expect((ownerOrdersCubit.state as OwnerOrdersLoaded).orders.length, equals(2));

      await ownerOrdersCubit.resetFilters();
      expect((ownerOrdersCubit.state as OwnerOrdersLoaded).orders.length, equals(8));

      final changed = await ownerOrdersCubit.changeOrderStatus(1, OrderStatus.sent);
      expect(changed, isTrue);
      expect(catalogRefreshes, equals(2));

      final toggledPay = await ownerOrdersCubit.togglePaymentStatus(1, PaymentStatus.paid);
      expect(toggledPay, isTrue);
      expect(
        (ownerOrdersCubit.state as OwnerOrdersLoaded).findOrderById(1)?.paymentStatus,
        equals(PaymentStatus.paid),
      );
    });
  });

  group('End-to-End Library Owner UI Flows (360x690 EN LTR & AR RTL)', () {
    testWidgets(
      'Owner adds book with live preview, adjusts quick stock, edits book, and manages orders + payment + auto stock deduction',
      (tester) async {
        final harness = await _mountKitabiApp(tester);
        await _signInOwner(tester);

        // 1. Add Book Flow with Live Preview
        await tester.tap(find.text(enStrings['catalog_add_book']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.byType(AddEditBookScreen), findsOneWidget);
        expect(find.byType(LiveBookPreviewCard), findsNothing);

        await tester.enterText(
          find.byKey(const ValueKey('book-form-title-field')),
          'Clean Architecture',
        );
        await tester.enterText(
          find.byKey(const ValueKey('book-form-author-field')),
          'Robert C. Martin',
        );
        await tester.pump();

        final descField = find.byKey(
          const ValueKey('book-form-description-field'),
        );
        await tester.ensureVisible(descField);
        await tester.enterText(
          descField,
          'Essential guide to clean software architecture.',
        );

        final techCatChip = find.byKey(const ValueKey('book-form-cat-2'));
        await tester.ensureVisible(techCatChip);
        await tester.tap(techCatChip);
        await tester.pump();

        final priceField = find.byKey(const ValueKey('book-form-price-field'));
        await tester.ensureVisible(priceField);
        await tester.enterText(priceField, '9.50');

        final qtyField = find.byKey(const ValueKey('book-form-qty-field'));
        await tester.ensureVisible(qtyField);
        await tester.enterText(qtyField, '3');

        await tester.tap(find.byKey(const ValueKey('book-form-submit-btn')));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        await _drainSnackBars(tester);

        // Newly added book appears at top of Owner Inventory
        expect(find.text('Clean Architecture'), findsWidgets);

        // 2. Open Book Details -> shows ONLY Edit Book button (no Quick Stock button)
        await tester.tap(find.text('Clean Architecture').last);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(BookDetailsScreen), findsOneWidget);
        expect(
          find.byKey(const ValueKey('book-details-quick-stock-btn')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('book-details-edit-btn')),
          findsOneWidget,
        );

        // Edit Book title & stock via Edit Book screen
        await tester.tap(find.byKey(const ValueKey('book-details-edit-btn')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        await tester.enterText(
          find.byKey(const ValueKey('book-form-title-field')),
          'Clean Architecture 2nd Ed',
        );
        final editQtyField = find.byKey(const ValueKey('book-form-qty-field'));
        await tester.ensureVisible(editQtyField);
        await tester.enterText(editQtyField, '8');
        await tester.tap(find.byKey(const ValueKey('book-form-submit-btn')));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        await _drainSnackBars(tester);

        final updatedBook = harness.booksCubit.findCachedBookById(16)!;
        expect(updatedBook.title, equals('Clean Architecture 2nd Ed'));
        expect(updatedBook.availableQuantity, equals(8));

        // Return to Inventory Shell
        await tester.tap(find.byType(BackButtonIcon));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // 3. Switch to Owner Orders Tab -> Filter, Toggle Payment & Sent Stock Sync
        await tester.tap(find.text(enStrings['nav_orders']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.byType(OwnerOrdersScreen), findsOneWidget);
        expect(find.text('KTB-1004'), findsOneWidget);

        // Filter by Unpaid -> hides KTB-1004 (paid), shows KTB-1001 & KTB-1005
        await tester.tap(find.byKey(const ValueKey('owner-payment-filter-unpaid')));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('KTB-1004'), findsNothing);
        expect(find.text('KTB-1001'), findsOneWidget);

        // Reset Payment filter
        await tester.tap(find.byKey(const ValueKey('owner-payment-filter-all')));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 300));

        // Open KTB-1001 Order Details as Owner
        final ktb1001Finder = find.text('KTB-1001');
        final ordersScrollable = find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          ktb1001Finder.hitTestable(),
          140,
          scrollable: ordersScrollable,
        );
        await tester.pump();
        await tester.tap(ktb1001Finder);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.byType(OrderDetailsScreen), findsOneWidget);
        expect(find.text(enStrings['order_details_borrower_heading']!), findsOneWidget);
        expect(find.text('0911111111'), findsOneWidget);

        // Toggle Payment Status Unpaid -> Paid
        final paidToggle = find.descendant(
          of: find.byKey(const ValueKey('order-details-payment-toggle')),
          matching: find.byKey(const ValueKey('payment-toggle-paid')),
        );
        await tester.ensureVisible(paidToggle);
        await tester.pump();
        await tester.tap(paidToggle);
        await tester.pump(const Duration(milliseconds: 250));
        await _drainSnackBars(tester);

        expect(
          (harness.ownerOrdersCubit.state as OwnerOrdersLoaded)
              .findOrderById(1)!
              .paymentStatus,
          equals(PaymentStatus.paid),
        );

        // Record catalog stock before Sent, then transition KTB-1001 -> Sent
        final book1QtyBefore = harness.booksCubit.findCachedBookById(1)!.availableQuantity;
        final book4QtyBefore = harness.booksCubit.findCachedBookById(4)!.availableQuantity;

        final sentChip = find.byKey(const ValueKey('order-status-sent'));
        await tester.ensureVisible(sentChip);
        await tester.pump();
        await tester.tap(sentChip);
        await tester.pump(const Duration(milliseconds: 250));
        await tester.tap(find.byKey(const ValueKey('order-status-confirm-btn')));
        await tester.pump(const Duration(milliseconds: 300));
        await _drainSnackBars(tester);

        // Both books in KTB-1001 deducted strictly by 1 and reflected in BooksCubit!
        expect(
          harness.booksCubit.findCachedBookById(1)!.availableQuantity,
          equals(book1QtyBefore - 1),
        );
        expect(
          harness.booksCubit.findCachedBookById(4)!.availableQuantity,
          equals(book4QtyBefore - 1),
        );
        // Stock Synced / تم خصم المخزون badge must NEVER be displayed in UI!
        expect(
          find.text(enStrings['order_details_stock_deducted_badge']!),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Arabic RTL Owner Add Book, Owner Orders, and Order Details render cleanly at 360x690 with zero overflows',
      (tester) async {
        await _mountKitabiApp(tester, initialLocale: 'ar');
        await _signInOwner(tester, strings: arStrings);

        // Open Add Book in Arabic RTL
        await tester.tap(find.text(arStrings['catalog_add_book']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text(arStrings['book_form_add_title']!), findsOneWidget);
        expect(find.byType(LiveBookPreviewCard), findsNothing);
        expect(
          find.text(arStrings['book_form_details_heading']!),
          findsOneWidget,
        );

        await tester.tap(find.byType(BackButtonIcon));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // Open Owner Orders tab in Arabic RTL
        await tester.tap(find.text(arStrings['nav_orders']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text(arStrings['owner_orders_title']!), findsOneWidget);

        // Open KTB-1004 Order Details in Arabic RTL
        await tester.tap(find.text('KTB-1004'));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text(arStrings['order_details_borrower_heading']!), findsOneWidget);
        expect(find.text(arStrings['order_details_payment_toggle_heading']!), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Owner types custom category, picks category icon, enters SYP (ل.س) price, and uses optional local cover upload in Arabic RTL at 360x690',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 690));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        MockDatabase.instance.reset();
        final booksRepository = MockBooksRepository(
          simulatedDelay: Duration.zero,
        );
        final booksCubit = BooksCubit(booksRepository: booksRepository);
        addTearDown(booksCubit.close);

        var pickCount = 0;
        BookModel? poppedBook;

        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    key: const ValueKey('open-book-form-test-btn'),
                    onPressed: () async {
                      poppedBook = await context.push<BookModel>('/add-book');
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/add-book',
              builder: (context, state) => AddEditBookScreen(
                coverImagePicker: () async {
                  pickCount++;
                  return '/storage/emulated/0/Pictures/book_cover_sample.jpg';
                },
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: [
              RepositoryProvider<BooksRepository>.value(value: booksRepository),
            ],
            child: MultiBlocProvider(
              providers: [
                BlocProvider<BooksCubit>.value(value: booksCubit),
              ],
              child: MaterialApp.router(
                locale: const Locale('ar'),
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                theme: KitabiTheme.light(const Locale('ar')),
                routerConfig: router,
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.byKey(const ValueKey('open-book-form-test-btn')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.byType(AddEditBookScreen), findsOneWidget);

        // Live preview and cover URL field are both removed
        expect(find.byType(LiveBookPreviewCard), findsNothing);
        expect(
          find.byKey(const ValueKey('book-form-cover-field')),
          findsNothing,
        );

        // Icon tiles display icon shapes only (no text labels inside tiles)
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('book-form-icon-hourglass')),
            matching: find.byType(Text),
          ),
          findsNothing,
        );

        // Syrian Pound (ل.س) currency badge is visible inside the price field
        expect(find.text('ل.س'), findsWidgets);

        // Enter book title, author, and synopsis
        await tester.enterText(
          find.byKey(const ValueKey('book-form-title-field')),
          'دمشق في الذاكرة',
        );
        await tester.enterText(
          find.byKey(const ValueKey('book-form-author-field')),
          'سلمى الحفار',
        );
        final descField = find.byKey(
          const ValueKey('book-form-description-field'),
        );
        await tester.ensureVisible(descField);
        await tester.enterText(
          descField,
          'رحلة أدبية وتاريخية هادئة في أزقة دمشق القديمة ومكتباتها.',
        );

        // Type a brand-new custom category and pick an icon from the grid
        final categoryField = find.byKey(
          const ValueKey('book-form-category-field'),
        );
        await tester.ensureVisible(categoryField);
        await tester.enterText(categoryField, 'روايات تاريخية');
        await tester.pump();

        final hourglassIconTile = find.byKey(
          const ValueKey('book-form-icon-hourglass'),
        );
        await tester.ensureVisible(hourglassIconTile);
        await tester.tap(hourglassIconTile);
        await tester.pump();

        // Default borrowing price starts at 0 (never 5000) and blocks submit until > 0
        final priceField = find.byKey(const ValueKey('book-form-price-field'));
        final initialPriceWidget = tester.widget<KitabiTextField>(priceField);
        expect(initialPriceWidget.controller?.text, equals('0'));

        await tester.tap(find.byKey(const ValueKey('book-form-submit-btn')));
        await tester.pump(const Duration(milliseconds: 250));
        expect(poppedBook, isNull);
        expect(find.text(arStrings['book_form_err_price_invalid']!), findsWidgets);
        ScaffoldMessenger.of(
          tester.element(find.byType(Scaffold).first),
        ).clearSnackBars();
        await tester.pump();

        // Update price in Syrian Pounds (ل.س)
        await tester.ensureVisible(priceField);
        await tester.enterText(priceField, '7500');
        await tester.pump();

        // Test optional cover file upload & removal
        final pickCoverBtn = find.byKey(
          const ValueKey('book-form-pick-cover-btn'),
        );
        await tester.ensureVisible(pickCoverBtn);
        await tester.tap(pickCoverBtn);
        await tester.pump();

        expect(pickCount, equals(1));
        expect(
          find.text(arStrings['book_form_cover_selected_badge']!),
          findsOneWidget,
        );
        expect(find.text('book_cover_sample.jpg'), findsOneWidget);

        // Remove selected cover -> falls back to optional empty upload state
        final removeCoverBtn = find.byKey(
          const ValueKey('book-form-remove-cover-btn'),
        );
        await tester.ensureVisible(removeCoverBtn);
        await tester.tap(removeCoverBtn);
        await tester.pump();
        expect(
          find.text(arStrings['book_form_cover_upload_title']!),
          findsOneWidget,
        );

        // Submit WITHOUT cover image (verifies optional upload works cleanly)
        await tester.tap(find.byKey(const ValueKey('book-form-submit-btn')));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump(const Duration(milliseconds: 450));

        expect(poppedBook, isNotNull);
        expect(poppedBook!.title, equals('دمشق في الذاكرة'));
        expect(poppedBook!.categoryNameAr, equals('روايات تاريخية'));
        expect(poppedBook!.price, equals(7500.0));
        expect(poppedBook!.coverUrl, isNull);

        // Verify the custom category + chosen icon were added to BooksCubit catalog
        final loadedState = booksCubit.state as BooksLoaded;
        final createdCategory = loadedState.categories.firstWhere(
          (cat) => cat.nameAr == 'روايات تاريخية',
        );
        expect(createdCategory.iconKey, equals('hourglass'));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
