import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kitabi/core/localization/ar_strings.dart';
import 'package:kitabi/core/localization/en_strings.dart';
import 'package:kitabi/core/localization/locale_cubit.dart';
import 'package:kitabi/core/network/api_endpoints.dart';
import 'package:kitabi/core/network/api_exception.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/core/routing/app_router.dart';
import 'package:kitabi/core/widgets/kitabi_widgets.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:kitabi/features/books/data/models/book_model.dart';
import 'package:kitabi/features/books/presentation/cubit/books_cubit.dart';
import 'package:kitabi/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:kitabi/features/orders/data/models/order_enums.dart';
import 'package:kitabi/features/orders/data/models/order_item_model.dart';
import 'package:kitabi/features/orders/data/models/order_model.dart';
import 'package:kitabi/features/orders/data/repositories/remote_orders_repository.dart';
import 'package:kitabi/features/orders/presentation/cubit/borrow_cart_cubit.dart';
import 'package:kitabi/features/orders/presentation/cubit/borrower_orders_cubit.dart';
import 'package:kitabi/features/orders/presentation/cubit/borrower_orders_state.dart';
import 'package:kitabi/features/orders/presentation/screens/borrower_orders_screen.dart';
import 'package:kitabi/features/orders/presentation/screens/order_details_screen.dart';
import 'package:kitabi/features/orders/presentation/widgets/order_status_stepper.dart';
import 'package:kitabi/features/orders/presentation/widgets/return_countdown_widget.dart';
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
    required this.router,
    required this.refreshStream,
  });

  final LocaleCubit localeCubit;
  final AuthCubit authCubit;
  final BooksCubit booksCubit;
  final FavoritesCubit favoritesCubit;
  final BorrowCartCubit borrowCartCubit;
  final BorrowerOrdersCubit borrowerOrdersCubit;
  final GoRouter router;
  final GoRouterRefreshStream refreshStream;

  Future<void> dispose() async {
    refreshStream.dispose();
    router.dispose();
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
      router: router,
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
  return harness;
}

Future<void> _signInBorrower(
  WidgetTester tester, {
  Map<String, String> strings = enStrings,
}) async {
  final phoneField = find
      .widgetWithText(KitabiTextField, strings['auth_phone_label']!)
      .first;
  await tester.ensureVisible(phoneField);
  await tester.enterText(phoneField, '0911111111');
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

Future<void> _drainTimers(WidgetTester tester) async {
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

  group('Order Enums & Domain Models', () {
    test('OrderStatus & PaymentStatus map API values and progression steps', () {
      expect(OrderStatus.fromValue('preparing'), equals(OrderStatus.preparing));
      expect(OrderStatus.fromValue('sent'), equals(OrderStatus.sent));
      expect(OrderStatus.fromValue('received'), equals(OrderStatus.received));
      expect(OrderStatus.fromValue('unknown'), equals(OrderStatus.preparing));

      expect(OrderStatus.preparing.stepIndex, equals(0));
      expect(OrderStatus.sent.stepIndex, equals(1));
      expect(OrderStatus.received.stepIndex, equals(2));

      expect(PaymentStatus.fromValue('paid'), equals(PaymentStatus.paid));
      expect(PaymentStatus.fromValue('unpaid'), equals(PaymentStatus.unpaid));
      expect(PaymentStatus.fromValue(null), equals(PaymentStatus.unpaid));
    });

    test('OrderItemModel & OrderModel parse snake_case/nested JSON and compute totals', () {
      final json = <String, dynamic>{
        'id': 42,
        'order_number': 'KTB-1042',
        'location': 'Damascus - Malki',
        'payment_info': 'Cash on Delivery',
        'status': 'sent',
        'payment_status': 'paid',
        'stock_deducted': true,
        'created_at': '2026-11-28T10:00:00.000Z',
        'borrower': <String, dynamic>{
          'id': 1,
          'name': 'Ahmad Reader',
          'phone': '0911111111',
        },
        'items': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 7,
            'quantity': 2,
            'unit_price': 5.5,
            'return_date': '2026-12-10',
            'book': <String, dynamic>{
              'id': 1,
              'title': 'Clean Code',
              'author': 'Robert C. Martin',
              'cover_url': null,
            },
          },
          <String, dynamic>{
            'id': 8,
            'book_id': 4,
            'book_title': 'Atomic Habits',
            'book_author': 'James Clear',
            'quantity': 1,
            'unit_price': 4.0,
            'return_date': '2026-12-04',
          },
        ],
      };

      final order = OrderModel.fromJson(json);
      expect(order.id, equals(42));
      expect(order.orderNumber, equals('KTB-1042'));
      expect(order.borrowerId, equals(1));
      expect(order.borrowerName, equals('Ahmad Reader'));
      expect(order.status, equals(OrderStatus.sent));
      expect(order.paymentStatus, equals(PaymentStatus.paid));
      expect(order.stockDeducted, isTrue);
      expect(order.isActive, isTrue);
      expect(order.isArchived, isFalse);
      expect(order.totalBooksCount, equals(3));
      expect(order.totalPrice, equals(15.0));
      expect(order.nearestReturnDate, equals(DateTime(2026, 12, 4)));
      expect(order.items.first.formattedReturnDateApi, equals('2026-12-10'));
      expect(
        order.items.first.toCreatePayload(),
        equals(<String, dynamic>{
          'book_id': 1,
          'quantity': 2,
          'return_date': '2026-12-10',
        }),
      );

      final archived = order.copyWith(status: OrderStatus.received);
      expect(archived.isArchived, isTrue);
      expect(archived.isActive, isFalse);
    });
  });

  group('OrdersRepository (Mock & Remote Laravel Sanctum)', () {
    test('MockOrdersRepository enforces single stock deduction on Sent and atomic 422 checks', () async {
      final db = MockDatabase.instance..ensureSeeded();
      final booksRepo = MockBooksRepository(
        database: db,
        simulatedDelay: Duration.zero,
      );
      final ordersRepo = MockOrdersRepository(
        database: db,
        simulatedDelay: Duration.zero,
      );

      final initialBook1 = await booksRepo.getBookById(1);
      final initialBook4 = await booksRepo.getBookById(4);
      final qtyBefore1 = initialBook1.availableQuantity;
      final qtyBefore4 = initialBook4.availableQuantity;

      final created = await ordersRepo.createOrder(
        borrowerId: 1,
        location: 'Damascus - Mazzeh',
        paymentInfo: 'ShamCash',
        items: <OrderItemModel>[
          OrderItemModel(
            bookId: 1,
            bookTitle: initialBook1.title,
            bookAuthor: initialBook1.author,
            quantity: 2,
            unitPrice: initialBook1.price,
            returnDate: DateTime(2026, 12, 12),
          ),
          OrderItemModel(
            bookId: 4,
            bookTitle: initialBook4.title,
            bookAuthor: initialBook4.author,
            quantity: 1,
            unitPrice: initialBook4.price,
            returnDate: DateTime(2026, 12, 18),
          ),
        ],
      );

      // Creating an order must NOT deduct stock yet.
      expect(created.status, equals(OrderStatus.preparing));
      expect(created.paymentStatus, equals(PaymentStatus.unpaid));
      expect(created.stockDeducted, isFalse);
      expect((await booksRepo.getBookById(1)).availableQuantity, equals(qtyBefore1));
      expect((await booksRepo.getBookById(4)).availableQuantity, equals(qtyBefore4));

      // Transitioning Preparing -> Sent deducts requested quantities once.
      final sentOrder = await ordersRepo.updateOrderStatus(
        orderId: created.id,
        status: OrderStatus.sent,
      );
      expect(sentOrder.status, equals(OrderStatus.sent));
      expect(sentOrder.stockDeducted, isTrue);
      expect(
        (await booksRepo.getBookById(1)).availableQuantity,
        equals(qtyBefore1 - 2),
      );
      expect(
        (await booksRepo.getBookById(4)).availableQuantity,
        equals(qtyBefore4 - 1),
      );

      // Idempotency: toggling Sent -> Preparing -> Sent MUST NOT double-deduct!
      await ordersRepo.updateOrderStatus(
        orderId: created.id,
        status: OrderStatus.preparing,
      );
      final reSentOrder = await ordersRepo.updateOrderStatus(
        orderId: created.id,
        status: OrderStatus.sent,
      );
      expect(reSentOrder.stockDeducted, isTrue);
      expect(
        (await booksRepo.getBookById(1)).availableQuantity,
        equals(qtyBefore1 - 2),
      );
      expect(
        (await booksRepo.getBookById(4)).availableQuantity,
        equals(qtyBefore4 - 1),
      );

      // Atomic stock failure check on another order when remaining stock is too low.
      final remainingBook1 = (await booksRepo.getBookById(1)).availableQuantity;
      final edgeOrder = await ordersRepo.createOrder(
        borrowerId: 1,
        location: 'Mazzeh',
        paymentInfo: 'Cash',
        items: <OrderItemModel>[
          OrderItemModel(
            bookId: 1,
            bookTitle: initialBook1.title,
            bookAuthor: initialBook1.author,
            quantity: remainingBook1,
            unitPrice: initialBook1.price,
            returnDate: DateTime(2026, 12, 15),
          ),
        ],
      );

      // Simulate another order consuming 1 copy of book 1 before edgeOrder is sent.
      final updatedBooks = db.books.value.map((b) {
        final copy = Map<String, dynamic>.from(b);
        if (copy['id'] == 1) {
          copy['available_quantity'] = (remainingBook1 - 1).clamp(0, 999);
        }
        return copy;
      }).toList();
      db.books.value = updatedBooks;

      await expectLater(
        ordersRepo.updateOrderStatus(
          orderId: edgeOrder.id,
          status: OrderStatus.sent,
        ),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 422),
        ),
      );
    });

    test('RemoteOrdersRepository sends Sanctum payloads to Laravel endpoints', () async {
      final adapter = _RecordingHttpAdapter((options) {
        if (options.method == 'POST' && options.path == ApiEndpoints.createOrder) {
          return _jsonResponse(<String, dynamic>{
            'data': <String, dynamic>{
              'id': 99,
              'order_number': 'KTB-1099',
              'borrower_id': 1,
              'location': 'Damascus',
              'payment_info': 'Cash',
              'status': 'preparing',
              'payment_status': 'unpaid',
              'stock_deducted': false,
              'total_price': 10.0,
              'created_at': '2026-11-28T12:00:00Z',
              'items': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 1,
                  'book_id': 1,
                  'book_title': 'Clean Code',
                  'book_author': 'Robert C. Martin',
                  'quantity': 2,
                  'unit_price': 5.0,
                  'return_date': '2026-12-05',
                },
              ],
            },
          });
        }
        if (options.method == 'GET' && options.path == ApiEndpoints.orders) {
          return _jsonResponse(<String, dynamic>{'data': <dynamic>[]});
        }
        if (options.method == 'GET' && options.path == ApiEndpoints.orderDetail(99)) {
          return _jsonResponse(<String, dynamic>{
            'data': <String, dynamic>{
              'id': 99,
              'order_number': 'KTB-1099',
              'borrower_id': 1,
              'location': 'Damascus',
              'payment_info': 'Cash',
              'status': 'preparing',
              'payment_status': 'unpaid',
              'items': <dynamic>[],
            },
          });
        }
        if (options.method == 'PATCH' &&
            options.path == ApiEndpoints.updateOrderStatus(99)) {
          return _jsonResponse(<String, dynamic>{
            'data': <String, dynamic>{
              'id': 99,
              'order_number': 'KTB-1099',
              'borrower_id': 1,
              'location': 'Damascus',
              'payment_info': 'Cash',
              'status': 'sent',
              'payment_status': 'unpaid',
              'stock_deducted': true,
              'items': <dynamic>[],
            },
          });
        }
        return _jsonResponse(<String, dynamic>{'message': 'Unexpected'}, statusCode: 500);
      });

      final customDio = Dio()..httpClientAdapter = adapter;
      final dioClient = DioClient(
        localeProvider: () => 'en',
        secureStorage: _FakeSecureStorage(),
        dio: customDio,
      );

      final repo = RemoteOrdersRepository(dioClient: dioClient);
      final created = await repo.createOrder(
        location: 'Damascus',
        paymentInfo: 'Cash',
        items: <OrderItemModel>[
          OrderItemModel(
            bookId: 1,
            bookTitle: 'Clean Code',
            bookAuthor: 'Robert C. Martin',
            quantity: 2,
            unitPrice: 5.0,
            returnDate: DateTime(2026, 12, 5),
          ),
        ],
      );
      expect(created.orderNumber, equals('KTB-1099'));
      expect(adapter.requests.last.data['payment_info'], equals('Cash'));
      expect(
        (adapter.requests.last.data['items'] as List).first['return_date'],
        equals('2026-12-05'),
      );

      final orders = await repo.getBorrowerOrders();
      expect(orders, isEmpty);

      final fetched = await repo.getOrderById(99);
      expect(fetched.id, equals(99));

      final patched = await repo.updateOrderStatus(
        orderId: 99,
        status: OrderStatus.sent,
      );
      expect(patched.status, equals(OrderStatus.sent));
      expect(patched.stockDeducted, isTrue);
      expect(adapter.requests.last.data, equals(<String, dynamic>{'status': 'sent'}));
    });
  });

  group('BorrowCartCubit & BorrowerOrdersCubit', () {
    test('BorrowCartCubit manages default +7d return date, bounds stock, and submits', () async {
      final ordersRepo = MockOrdersRepository(simulatedDelay: Duration.zero);
      final fixedNow = DateTime(2026, 11, 28, 14, 30);
      final cartCubit = BorrowCartCubit(
        ordersRepository: ordersRepo,
        nowProvider: () => fixedNow,
      );
      addTearDown(cartCubit.close);

      final outOfStockBook = BookModel.fromJson(<String, dynamic>{
        'id': 5,
        'title': 'Out of Stock Book',
        'author': 'Author',
        'category_id': 1,
        'available_quantity': 0,
        'price': 5.0,
        'description': 'Desc',
      });
      expect(cartCubit.addBook(outOfStockBook), isFalse);
      expect(cartCubit.state.errorMessage, isNotNull);

      final availableBook = await MockBooksRepository(
        simulatedDelay: Duration.zero,
      ).getBookById(1);
      expect(cartCubit.addBook(availableBook), isTrue);
      expect(cartCubit.totalCount, equals(1));
      expect(cartCubit.state.items.first.returnDate, equals(DateTime(2026, 12, 5)));

      cartCubit.updateReturnDate(availableBook.id, DateTime(2026, 12, 14));
      expect(cartCubit.state.items.first.returnDate, equals(DateTime(2026, 12, 14)));

      // Respect stock cap
      cartCubit.updateQuantity(availableBook.id, 99, 2);
      expect(cartCubit.state.items.first.quantity, equals(1));
      cartCubit.updateQuantity(availableBook.id, 1, 2);
      expect(cartCubit.state.items.first.quantity, equals(2));
      cartCubit.updateQuantity(availableBook.id, 1, 2);
      expect(cartCubit.state.items.first.quantity, equals(2));
      expect(cartCubit.state.errorMessage, equals(enStrings['cart_max_stock_reached']));

      final submitted = await cartCubit.submitOrder(
        location: 'Damascus - Mazzeh',
        paymentInfo: 'Cash on Delivery',
      );
      expect(submitted, isNotNull);
      expect(cartCubit.state.isEmpty, isTrue);
      expect(cartCubit.state.lastCreatedOrder?.orderNumber, equals(submitted!.orderNumber));
    });

    test('BorrowerOrdersCubit filters All/Active/Archive and refreshes stock callback on Sent', () async {
      final db = MockDatabase.instance..ensureSeeded();
      final ordersRepo = MockOrdersRepository(
        database: db,
        simulatedDelay: Duration.zero,
      );
      var stockCallbackCalls = 0;
      final ordersCubit = BorrowerOrdersCubit(
        ordersRepository: ordersRepo,
        onStockChanged: () async {
          stockCallbackCalls++;
        },
      );
      addTearDown(ordersCubit.close);

      await ordersCubit.loadOrders(borrowerId: 1);
      expect(ordersCubit.state, isA<BorrowerOrdersLoaded>());
      final loaded = ordersCubit.state as BorrowerOrdersLoaded;
      expect(loaded.allOrders.length, equals(4));
      expect(loaded.activeCount, equals(2));
      expect(loaded.archiveCount, equals(2));

      ordersCubit.setFilter(OrdersFilter.archive);
      final archiveState = ordersCubit.state as BorrowerOrdersLoaded;
      expect(archiveState.filteredOrders.length, equals(2));
      expect(
        archiveState.filteredOrders.every((o) => o.status == OrderStatus.received),
        isTrue,
      );

      ordersCubit.setFilter(OrdersFilter.active);
      final activeState = ordersCubit.state as BorrowerOrdersLoaded;
      expect(activeState.filteredOrders.length, equals(2));
      expect(activeState.filteredOrders.every((o) => o.isActive), isTrue);

      // Transition KTB-1001 (id: 1, preparing) to Sent
      final ok = await ordersCubit.changeOrderStatus(1, OrderStatus.sent);
      expect(ok, isTrue);
      expect(stockCallbackCalls, equals(1));
      final updated = (ordersCubit.state as BorrowerOrdersLoaded).findOrderById(1)!;
      expect(updated.status, equals(OrderStatus.sent));
      expect(updated.stockDeducted, isTrue);
    });
  });

  group('End-to-End Responsive Flow (360x690 EN LTR & AR RTL)', () {
    testWidgets(
      'Borrower adds multi-book cart with custom return dates, checks out, filters Archive, and syncs live stock on Sent',
      (tester) async {
        final harness = await _mountKitabiApp(tester);
        await _signInBorrower(tester);

        final book1Before = harness.booksCubit.findCachedBookById(1)!;
        final initialQty1 = book1Before.availableQuantity;

        // 1. Open Book Details for Book #1 -> Request to Borrow
        final book1Title = find.text(book1Before.title);
        expect(book1Title, findsOneWidget);
        await tester.tap(book1Title);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        final borrowBtn = find.byKey(const ValueKey('book-details-borrow-cta'));
        expect(borrowBtn, findsOneWidget);
        await tester.tap(borrowBtn);
        await tester.pump(const Duration(milliseconds: 150));

        expect(find.text(enStrings['book_details_added_to_basket']!), findsOneWidget);
        await _drainTimers(tester);

        // Return to catalog -> verify Basket badge = 1
        await tester.tap(find.byType(BackButtonIcon));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byKey(const ValueKey('catalog-basket-badge')), findsOneWidget);
        expect(find.text('1'), findsOneWidget);

        // 2. Add second book -> Book #4 (Atomic Habits)
        final catalogScrollable = find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        );
        final book4Title = find.text('Atomic Habits');
        await tester.scrollUntilVisible(
          book4Title.hitTestable(),
          140,
          scrollable: catalogScrollable,
        );
        await tester.pump();
        await tester.tap(book4Title);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        await tester.tap(find.byKey(const ValueKey('book-details-borrow-cta')));
        await tester.pump(const Duration(milliseconds: 150));
        await _drainTimers(tester);

        // Tap morphed "Added to Basket — View Basket" CTA to enter BorrowCartScreen
        await tester.tap(find.byKey(const ValueKey('book-details-borrow-cta')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.text(enStrings['cart_title']!), findsOneWidget);
        expect(find.text(book1Before.title), findsOneWidget);
        expect(find.text('Atomic Habits'), findsOneWidget);

        // Increment quantity of Book #1 from 1 -> 2
        await tester.tap(find.byKey(const ValueKey('cart-inc-1')));
        await tester.pump(const Duration(milliseconds: 150));
        expect(
          tester.widget<Text>(find.byKey(const ValueKey('cart-qty-1'))).data,
          equals('2'),
        );

        // Edit individual return date of Book #1 via Material DatePicker
        await tester.tap(find.byKey(const ValueKey('cart-date-1')));
        await tester.pump(const Duration(milliseconds: 350));

        final currentItemDate = harness.borrowCartCubit.state.items
            .firstWhere((item) => item.bookId == 1)
            .returnDate;
        final alternateDay =
            currentItemDate.day < 15 ? currentItemDate.day + 2 : currentItemDate.day - 2;
        await tester.tap(find.text('$alternateDay').last);
        await tester.pump(const Duration(milliseconds: 150));
        await tester.tap(find.text('OK'));
        await tester.pump(const Duration(milliseconds: 350));

        final updatedItemDate = harness.borrowCartCubit.state.items
            .firstWhere((item) => item.bookId == 1)
            .returnDate;
        expect(updatedItemDate, isNot(equals(currentItemDate)));

        // Customer enters delivery address directly inside the borrowing order
        final cartLocationField = find.byKey(
          const ValueKey('cart-location-field'),
        );
        await tester.ensureVisible(cartLocationField);
        await tester.pump();
        await tester.enterText(cartLocationField, 'Damascus - Mazzeh');
        await tester.pump();

        // Submit multi-book borrowing order
        await tester.tap(find.byKey(const ValueKey('cart-confirm-order-btn')));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.text(enStrings['cart_success_title']!), findsOneWidget);
        expect(find.textContaining('KTB-1009'), findsOneWidget);

        // Navigate directly to Borrower Orders tab via "Go to My Orders"
        await tester.tap(find.byKey(const ValueKey('cart-success-go-orders')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.byType(BorrowerOrdersScreen), findsOneWidget);
        expect(find.text('KTB-1009'), findsOneWidget);

        // Test Archive & Active segmented filters — ReturnCountdownWidget
        // appears ONLY on orders marked as Received (`KTB-1003`)!
        await tester.tap(find.byKey(const ValueKey('orders-filter-archive')));
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('KTB-1003'), findsOneWidget);
        expect(find.text('KTB-1009'), findsNothing);
        expect(find.byType(ReturnCountdownWidget), findsWidgets);

        await tester.tap(find.byKey(const ValueKey('orders-filter-all')));
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.text('KTB-1009'), findsOneWidget);

        // Verify BorrowerOrdersScreen hides Update Status & stock-deducted badge,
        // and shows Cancel Order ONLY on pending ('preparing') orders.
        expect(find.text(enStrings['orders_update_status_btn']!), findsNothing);
        expect(
          find.text(enStrings['order_details_stock_deducted_badge']!),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('order-cancel-btn-9')),
          findsOneWidget,
        );
        // Order #2 is already 'sent' (owner approved) -> no Cancel button
        expect(find.byKey(const ValueKey('order-cancel-btn-2')), findsNothing);

        // Open KTB-1009 (status: preparing) Order Details Screen as Borrower
        await tester.tap(find.text('KTB-1009'));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(OrderDetailsScreen), findsOneWidget);
        expect(find.byType(OrderStatusStepper), findsOneWidget);

        // Countdown is NOT shown yet while preparing (only after Owner marks Received).
        // Also verify NO Status Switcher, NO Delivery & Payment section, NO Stock Deducted badge.
        expect(
          find.byKey(const ValueKey('order-details-return-countdown')),
          findsNothing,
        );
        expect(
          find.text(enStrings['order_details_stock_deducted_badge']!),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('order-status-sent')), findsNothing);
        expect(
          find.text(enStrings['order_details_status_switcher_heading']!),
          findsNothing,
        );
        expect(
          find.text(enStrings['order_details_summary_heading']!),
          findsNothing,
        );

        // Catalog stock remains unchanged before Owner approves
        expect(
          harness.booksCubit.findCachedBookById(1)!.availableQuantity,
          equals(initialQty1),
        );

        // Borrower cancels pending KTB-1009 before Owner approves it
        final cancelBtn = find.byKey(const ValueKey('order-details-cancel-btn'));
        await tester.ensureVisible(cancelBtn);
        await tester.pump();
        await tester.tap(cancelBtn);
        await tester.pump(const Duration(milliseconds: 250));

        await tester.tap(find.byKey(const ValueKey('order-cancel-confirm-btn')));
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // Returned to BorrowerOrdersScreen and KTB-1009 is removed
        expect(find.byType(BorrowerOrdersScreen), findsOneWidget);
        expect(find.text('KTB-1009'), findsNothing);
        expect(
          find.text(enStrings['orders_cancel_success_toast']!),
          findsWidgets,
        );
        await _drainTimers(tester);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Arabic RTL Cart, Orders, and Order Details render cleanly at 360x690 with zero overflows',
      (tester) async {
        final harness = await _mountKitabiApp(tester, initialLocale: 'ar');
        await _signInBorrower(tester, strings: arStrings);

        // Open basket (initially empty) -> verify Arabic empty cart UI
        await tester.tap(find.byKey(const ValueKey('catalog-basket-btn')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text(arStrings['cart_empty_title']!), findsOneWidget);

        // Go back, add Book #1 to basket, verify populated Arabic Cart UI
        await tester.tap(find.byKey(const ValueKey('cart-empty-browse-btn')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        await tester.tap(find.text('قواعد العشق الأربعون'));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.tap(find.byKey(const ValueKey('book-details-borrow-cta')));
        await tester.pump(const Duration(milliseconds: 150));
        await _drainTimers(tester);

        await tester.tap(find.byKey(const ValueKey('book-details-borrow-cta')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text(arStrings['cart_confirm_button']!), findsOneWidget);

        // Navigate back to shell Orders tab via router and inspect RTL Order Details
        harness.router.go('${AppRoutes.home}?tab=1');
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text(arStrings['orders_title']!), findsOneWidget);

        final ordersScrollable = find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        );
        await tester.scrollUntilVisible(
          find.text('KTB-1001').hitTestable(),
          120,
          scrollable: ordersScrollable,
        );
        await tester.pump();
        await tester.tap(find.text('KTB-1001'));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text(arStrings['order_details_title']!), findsOneWidget);
        expect(find.text(arStrings['order_status_preparing']!), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Electronic Sham Cash is removed from Book & Cart checkout; Customer picks COD or Wallet and enters delivery details inside the order',
      (tester) async {
        final harness = await _mountKitabiApp(tester, initialLocale: 'ar');
        await _signInBorrower(tester, strings: arStrings);

        // 1. Open Book Details -> scroll to Preferred Payment Method
        await tester.tap(find.text('قواعد العشق الأربعون'));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        final detailsScrollable = find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first;
        final bookWalletOption = find.byKey(
          const ValueKey('book-payment-wallet'),
        );
        await tester.scrollUntilVisible(
          bookWalletOption,
          160,
          scrollable: detailsScrollable,
        );
        await tester.pump();

        // Only Cash on Delivery & Wallet exist — Electronic Sham Cash is removed!
        expect(
          find.byKey(const ValueKey('book-payment-cod')),
          findsOneWidget,
        );
        expect(bookWalletOption, findsOneWidget);
        expect(
          find.byKey(const ValueKey('book-payment-shamcash')),
          findsNothing,
        );

        // Selecting Wallet with 0 balance displays insufficient notice + top-up shortcut
        await tester.tap(bookWalletOption);
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          find.text(arStrings['payment_method_wallet_insufficient']!),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('book-wallet-topup-link')),
          findsOneWidget,
        );

        // Switch back to Cash on Delivery and borrow book -> open Cart
        await tester.tap(find.byKey(const ValueKey('book-payment-cod')));
        await tester.pump(const Duration(milliseconds: 200));

        await tester.tap(find.byKey(const ValueKey('book-details-borrow-cta')));
        await tester.pump(const Duration(milliseconds: 150));
        await _drainTimers(tester);

        await tester.tap(find.byKey(const ValueKey('book-details-borrow-cta')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // Cart does NOT show Sham Cash option and starts delivery address empty
        expect(
          find.byKey(const ValueKey('cart-payment-shamcash')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('cart-payment-cod')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('cart-payment-wallet')),
          findsOneWidget,
        );

        // Submitting without delivery address triggers validation inside the order
        await tester.tap(find.byKey(const ValueKey('cart-confirm-order-btn')));
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          find.text(arStrings['auth_error_location_required']!),
          findsOneWidget,
        );

        // Enter delivery address inside order and confirm
        final cartLocationField = find.byKey(
          const ValueKey('cart-location-field'),
        );
        await tester.ensureVisible(cartLocationField);
        await tester.pump();
        await tester.enterText(cartLocationField, 'دمشق - أبو رمانة');
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('cart-confirm-order-btn')));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.text(arStrings['cart_success_title']!), findsOneWidget);

        final createdOrder = harness.borrowerOrdersCubit.state.allOrders
            .firstWhere((o) => o.orderNumber == 'KTB-1009');
        expect(
          createdOrder.paymentMethod,
          equals(OrderPaymentMethod.cashOnDelivery),
        );
        expect(createdOrder.location, equals('دمشق - أبو رمانة'));

        // Go to orders -> open newly created preparing order -> verify cancel btn & no countdown yet
        await tester.tap(find.byKey(const ValueKey('cart-success-go-orders')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        await tester.tap(find.text('KTB-1009'));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        expect(
          find.byKey(const ValueKey('order-details-return-countdown')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('order-details-cancel-btn')),
          findsOneWidget,
        );
        expect(
          find.text(arStrings['order_details_summary_heading']!),
          findsNothing,
        );
        expect(
          find.text(arStrings['order_details_stock_deducted_badge']!),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
