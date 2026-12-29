import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fl_chart/fl_chart.dart';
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
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/core/routing/app_router.dart';
import 'package:kitabi/core/widgets/kitabi_widgets.dart';
import 'package:kitabi/features/auth/data/models/user_model.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:kitabi/features/books/presentation/cubit/books_cubit.dart';
import 'package:kitabi/features/books/presentation/screens/book_details_screen.dart';
import 'package:kitabi/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:kitabi/features/notifications/data/models/notification_model.dart';
import 'package:kitabi/features/notifications/data/repositories/remote_notifications_repository.dart';
import 'package:kitabi/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:kitabi/features/notifications/presentation/cubit/notifications_state.dart';
import 'package:kitabi/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:kitabi/features/orders/data/models/order_item_model.dart';
import 'package:kitabi/features/orders/presentation/cubit/borrow_cart_cubit.dart';
import 'package:kitabi/features/orders/presentation/cubit/borrower_orders_cubit.dart';
import 'package:kitabi/features/orders/presentation/cubit/owner_orders_cubit.dart';
import 'package:kitabi/features/orders/presentation/screens/borrow_cart_screen.dart';
import 'package:kitabi/features/orders/presentation/screens/order_details_screen.dart';
import 'package:kitabi/features/reports/data/models/report_models.dart';
import 'package:kitabi/features/reports/data/repositories/remote_reports_repository.dart';
import 'package:kitabi/features/reports/presentation/cubit/reports_cubit.dart';
import 'package:kitabi/features/reports/presentation/cubit/reports_state.dart';
import 'package:kitabi/features/reports/presentation/screens/reports_screen.dart';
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
    required this.notificationsCubit,
    required this.reportsCubit,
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
  final NotificationsCubit notificationsCubit;
  final ReportsCubit reportsCubit;
  final GoRouter router;
  final GoRouterRefreshStream refreshStream;

  Future<void> dispose() async {
    refreshStream.dispose();
    router.dispose();
    await reportsCubit.close();
    await notificationsCubit.close();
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

  final notificationsRepo = MockNotificationsRepository(
    localeProvider: () => localeCubit.state.languageCode,
    simulatedDelay: const Duration(milliseconds: 25),
  );
  final notificationsCubit = NotificationsCubit(
    notificationsRepository: notificationsRepo,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final reportsRepo = MockReportsRepository(
    localeProvider: () => localeCubit.state.languageCode,
    simulatedDelay: const Duration(milliseconds: 25),
  );
  final reportsCubit = ReportsCubit(
    reportsRepository: reportsRepo,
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
    borrowCartCubit: borrowCartCubit,
    borrowerOrdersCubit: borrowerOrdersCubit,
    ownerOrdersCubit: ownerOrdersCubit,
    notificationsCubit: notificationsCubit,
    reportsCubit: reportsCubit,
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
      borrowCartCubit: borrowCartCubit,
      borrowerOrdersCubit: borrowerOrdersCubit,
      ownerOrdersCubit: ownerOrdersCubit,
      notificationsRepository: notificationsRepo,
      notificationsCubit: notificationsCubit,
      reportsRepository: reportsRepo,
      reportsCubit: reportsCubit,
      walletRepository: MockWalletRepository(
        localeProvider: () => localeCubit.state.languageCode,
        simulatedDelay: Duration.zero,
      ),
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

  group('Notifications Models, Repositories & Cubit', () {
    test(
      'NotificationModel JSON round-trip, localization & urgency helpers work cleanly',
      () {
        final raw = <String, dynamic>{
          'id': 42,
          'target_role': 'borrower',
          'type': 'return_reminder',
          'title_ar': 'تذكير موعد الإرجاع',
          'title_en': 'Return Deadline Reminder',
          'body_ar': 'يتبقى يومان لإرجاع الكتاب',
          'body_en': '2 days left to return Clean Code',
          'related_order_id': 1,
          'remaining_days': 2,
          'is_read': false,
          'created_at': '2026-11-28T10:00:00.000Z',
        };

        final note = NotificationModel.fromJson(raw);
        expect(note.id, equals('42'));
        final uuidNote = NotificationModel.fromJson(<String, dynamic>{
          ...raw,
          'id': '9d3c1a2e-7b4f-4a61-8f2c-123456789abc',
        });
        expect(uuidNote.id, equals('9d3c1a2e-7b4f-4a61-8f2c-123456789abc'));
        expect(note.targetRole, equals(UserRole.borrower));
        expect(note.type, equals(NotificationType.returnReminder));
        expect(note.isUrgent, isTrue);
        expect(note.isOverdue, isFalse);
        expect(note.localizedTitle(const Locale('ar')), equals('تذكير موعد الإرجاع'));
        expect(note.localizedTitle(const Locale('en')), equals('Return Deadline Reminder'));

        final overdue = note.copyWith(remainingDays: -1);
        expect(overdue.isUrgent, isTrue);
        expect(overdue.isOverdue, isTrue);
        expect(note.toJson()['target_role'], equals('borrower'));
      },
    );

    test(
      'MockNotificationsRepository syncs borrower reminders, triggers owner newOrder on createOrder, and marks read',
      () async {
        final notificationsRepo = MockNotificationsRepository(
          simulatedDelay: Duration.zero,
        );
        final ordersRepo = MockOrdersRepository(
          simulatedDelay: Duration.zero,
        );

        // Borrower receives return_reminder entries synced from active orders
        final borrowerNotes = await notificationsRepo.getNotifications(
          role: UserRole.borrower,
          userId: 1,
        );
        expect(
          borrowerNotes.any((n) => n.type == NotificationType.returnReminder),
          isTrue,
        );
        final reminder = borrowerNotes.firstWhere(
          (n) => n.type == NotificationType.returnReminder,
        );
        expect(reminder.remainingDays, isNotNull);

        // Mark single notification read
        final readNote = await notificationsRepo.markAsRead(reminder.id);
        expect(readNote.isRead, isTrue);

        // Mark all read for owner then place a brand new order -> triggers newOrder alert!
        await notificationsRepo.markAllAsRead(role: UserRole.owner);
        final ownerBefore = await notificationsRepo.getNotifications(
          role: UserRole.owner,
        );
        expect(ownerBefore.where((n) => !n.isRead), isEmpty);

        final createdOrder = await ordersRepo.createOrder(
          borrowerId: 1,
          borrowerName: 'Sara Al-Masri',
          borrowerPhone: '0911111111',
          location: 'Damascus - Mezzeh',
          paymentInfo: 'Cash on Delivery',
          items: <OrderItemModel>[
            OrderItemModel(
              bookId: 1,
              bookTitle: 'The Republic',
              bookAuthor: 'Plato',
              unitPrice: 8.5,
              returnDate: DateTime.now().add(const Duration(days: 5)),
            ),
          ],
        );

        final ownerAfter = await notificationsRepo.getNotifications(
          role: UserRole.owner,
        );
        final unreadOwner = ownerAfter.where((n) => !n.isRead).toList();
        expect(unreadOwner.length, equals(1));
        expect(unreadOwner.first.type, equals(NotificationType.newOrder));
        expect(unreadOwner.first.relatedOrderId, equals(createdOrder.id));
        expect(
          unreadOwner.first.titleEn.contains(createdOrder.orderNumber),
          isTrue,
        );
      },
    );

    test(
      'RemoteNotificationsRepository sends Laravel endpoints & NotificationsCubit filters + surfaces banners',
      () async {
        final adapter = _RecordingHttpAdapter((options) {
          if (options.method == 'GET' &&
              options.path == ApiEndpoints.notifications) {
            return _jsonResponse(<String, dynamic>{
              'data': <Map<String, dynamic>>[
                <String, dynamic>{
                  'id': 99,
                  'target_role': 'owner',
                  'type': 'new_order',
                  'title_ar': 'طلب جديد #KTB-9999',
                  'title_en': 'New Borrowing Order #KTB-9999',
                  'body_ar': 'طلب استعارة جديد',
                  'body_en': 'Sara requested 2 books',
                  'related_order_id': 9,
                  'is_read': false,
                  'created_at': '2026-11-28T11:00:00.000Z',
                },
              ],
            });
          }
          if (options.method == 'PATCH' &&
              options.path == ApiEndpoints.markNotificationRead('99')) {
            return _jsonResponse(<String, dynamic>{
              'data': <String, dynamic>{
                'id': 99,
                'target_role': 'owner',
                'type': 'new_order',
                'title_ar': 'طلب جديد #KTB-9999',
                'title_en': 'New Borrowing Order #KTB-9999',
                'body_ar': 'طلب استعارة جديد',
                'body_en': 'Sara requested 2 books',
                'related_order_id': 9,
                'is_read': true,
                'created_at': '2026-11-28T11:00:00.000Z',
              },
            });
          }
          if (options.method == 'PATCH' &&
              options.path == ApiEndpoints.markAllNotificationsRead) {
            return _jsonResponse(<String, dynamic>{'message': 'ok'});
          }
          return _jsonResponse(<String, dynamic>{}, statusCode: 404);
        });

        final dioClient = DioClient(
          localeProvider: () => 'en',
          secureStorage: _FakeSecureStorage(),
          dio: Dio()..httpClientAdapter = adapter,
        );
        final remoteRepo = RemoteNotificationsRepository(dioClient: dioClient);
        final notes = await remoteRepo.getNotifications(role: UserRole.owner);
        expect(notes, hasLength(1));
        final marked = await remoteRepo.markAsRead('99');
        expect(marked.isRead, isTrue);
        await remoteRepo.markAllAsRead(role: UserRole.owner);

        expect(
          adapter.requests.map((r) => '${r.method} ${r.path}').toList(),
          equals(<String>[
            'GET ${ApiEndpoints.notifications}',
            'PATCH ${ApiEndpoints.markNotificationRead('99')}',
            'PATCH ${ApiEndpoints.markAllNotificationsRead}',
          ]),
        );

        // Cubit filter + banner check + clearSession
        final mockRepo = MockNotificationsRepository(
          simulatedDelay: Duration.zero,
        );
        final cubit = NotificationsCubit(notificationsRepository: mockRepo);
        addTearDown(cubit.close);

        await cubit.loadNotifications(role: UserRole.borrower, userId: 1);
        expect(cubit.state, isA<NotificationsLoaded>());
        expect(cubit.unreadCount, greaterThan(0));

        await cubit.checkDeadlines(role: UserRole.borrower, userId: 1);
        expect(cubit.state.bannerNotification, isNotNull);
        cubit.dismissBanner();
        expect(cubit.state.bannerNotification, isNull);

        cubit.setFilter(NotificationsFilter.unread);
        final loaded = cubit.state as NotificationsLoaded;
        expect(loaded.filteredNotifications.every((n) => !n.isRead), isTrue);

        cubit.clearSession();
        expect(cubit.state, isA<NotificationsInitial>());
      },
    );
  });

  group('Reports Models, Repositories & Cubit', () {
    test(
      'MockReportsRepository filters accurately by DateRange & Role and RemoteReportsRepository calls /reports/summary',
      () async {
        final mockReports = MockReportsRepository(
          simulatedDelay: Duration.zero,
        );

        final range7d = ReportDateRange.fromPreset(ReportDatePreset.last7Days);
        final range3m = ReportDateRange.fromPreset(
          ReportDatePreset.last3Months,
        );

        final owner7d = await mockReports.getReportSummary(
          range: range7d,
          role: UserRole.owner,
        );
        final owner3m = await mockReports.getReportSummary(
          range: range3m,
          role: UserRole.owner,
        );

        expect(owner3m.totalOrdersCount, equals(8));
        expect(
          owner3m.totalOrdersCount,
          greaterThan(owner7d.totalOrdersCount),
        );
        expect(
          owner3m.statusBreakdown.total,
          equals(owner3m.totalOrdersCount),
        );
        expect(owner3m.timeSeries, isNotEmpty);
        expect(owner3m.categoryStats, isNotEmpty);

        // Borrower scope only counts Borrower #1's orders (4 out of 8 total)
        final borrower3m = await mockReports.getReportSummary(
          range: range3m,
          role: UserRole.borrower,
          userId: 1,
        );
        expect(borrower3m.totalOrdersCount, equals(4));
        expect(
          borrower3m.totalOrdersCount,
          lessThan(owner3m.totalOrdersCount),
        );

        // RemoteReportsRepository verification
        final adapter = _RecordingHttpAdapter((options) {
          return _jsonResponse(<String, dynamic>{
            'data': <String, dynamic>{
              'from_date': owner7d.fromDate.toIso8601String(),
              'to_date': owner7d.toDate.toIso8601String(),
              'total_orders_count': owner7d.totalOrdersCount,
              'total_borrowed_books_count': owner7d.totalBorrowedBooksCount,
              'total_value': owner7d.totalValue,
              'paid_orders_count': owner7d.paidOrdersCount,
              'unpaid_orders_count': owner7d.unpaidOrdersCount,
              'time_series': owner7d.timeSeries.map((e) => e.toJson()).toList(),
              'status_breakdown': owner7d.statusBreakdown.toJson(),
              'category_stats':
                  owner7d.categoryStats.map((e) => e.toJson()).toList(),
            },
          });
        });
        final remoteReports = RemoteReportsRepository(
          dioClient: DioClient(
            localeProvider: () => 'en',
            secureStorage: _FakeSecureStorage(),
            dio: Dio()..httpClientAdapter = adapter,
          ),
        );
        final parsed = await remoteReports.getReportSummary(
          range: range7d,
          role: UserRole.owner,
        );
        expect(parsed.totalOrdersCount, equals(owner7d.totalOrdersCount));
        expect(adapter.requests.single.path, equals(ApiEndpoints.reportsSummary));
        expect(
          adapter.requests.single.queryParameters,
          equals(<String, dynamic>{
            'from': range7d.formattedApiFrom,
            'to': range7d.formattedApiTo,
          }),
        );

        // ReportsCubit preset switching
        final cubit = ReportsCubit(reportsRepository: mockReports);
        addTearDown(cubit.close);
        await cubit.loadReport(role: UserRole.owner);
        final loaded30d = (cubit.state as ReportsLoaded).summary;
        await cubit.selectPreset(
          ReportDatePreset.last7Days,
          role: UserRole.owner,
        );
        final loaded7d = (cubit.state as ReportsLoaded).summary;
        expect(
          loaded30d.totalOrdersCount,
          greaterThan(loaded7d.totalOrdersCount),
        );
      },
    );
  });

  group('End-to-End Notifications & Reports UI (360x690 EN & AR)', () {
    testWidgets(
      'Borrower reads return reminders, triggers deadline banner, submits order -> Owner receives new_order alert & views interactive fl_chart Reports',
      (tester) async {
        final harness = await _mountKitabiApp(tester, initialLocale: 'en');
        await _signInBorrower(tester);

        // 1. Catalog shows unread notification badge for Borrower
        expect(find.byKey(const ValueKey('notification-bell-btn')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('notification-bell-badge')),
          findsOneWidget,
        );
        final initialBorrowerUnread = harness.notificationsCubit.unreadCount;
        expect(initialBorrowerUnread, greaterThan(0));

        // 2. Open NotificationsScreen -> check return reminders + deadline banner
        await tester.tap(find.byKey(const ValueKey('notification-bell-btn')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(NotificationsScreen), findsOneWidget);
        expect(find.text(enStrings['notifications_title']!), findsOneWidget);

        // Check deadlines surfaces InAppNotificationBanner
        await tester.tap(
          find.byKey(const ValueKey('notifications-check-deadlines-btn')),
        );
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          find.byKey(const ValueKey('in-app-notification-banner')),
          findsOneWidget,
        );
        // Drain banner auto-dismiss cleanly
        await tester.pump(const Duration(milliseconds: 4300));

        // Tap first return reminder tile -> opens OrderDetailsScreen and marks read
        final firstReturnReminder = harness.notificationsCubit.state.notifications
            .firstWhere((n) => n.type == NotificationType.returnReminder);
        await tester.tap(
          find.byKey(ValueKey('notification-tile-${firstReturnReminder.id}')),
        );
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(OrderDetailsScreen), findsOneWidget);
        expect(
          harness.notificationsCubit.unreadCount,
          equals(initialBorrowerUnread - 1),
        );

        // Navigate back to Catalog
        await tester.tap(find.byType(BackButtonIcon).last);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.tap(find.byType(BackButtonIcon).last);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // 3. Submit a brand-new Borrowing Order from Book #1 -> Cart -> Confirm
        await tester.tap(find.byKey(const ValueKey<int>(1)));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(BookDetailsScreen), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('book-details-borrow-cta')));
        await tester.pump(const Duration(milliseconds: 300));
        await _drainSnackBars(tester);

        // Same CTA becomes View Borrowing Basket -> opens BorrowCartScreen
        await tester.tap(find.byKey(const ValueKey('book-details-borrow-cta')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(BorrowCartScreen), findsOneWidget);

        final cartLocationField = find.byKey(
          const ValueKey('cart-location-field'),
        );
        await tester.ensureVisible(cartLocationField);
        await tester.pump();
        await tester.enterText(cartLocationField, 'Damascus - Mazzeh');
        await tester.pump();

        final submitOrderBtn = find.byKey(
          const ValueKey('cart-confirm-order-btn'),
        );
        await tester.ensureVisible(submitOrderBtn);
        await tester.pump();
        await tester.tap(submitOrderBtn);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // Dismiss order success dialog -> returns to catalog shell
        await tester.tap(find.byKey(const ValueKey('cart-success-browse')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        await _drainSnackBars(tester);

        // Back from Book Details to Shell if still on stack
        while (find.byType(BackButtonIcon).evaluate().isNotEmpty) {
          await tester.tap(find.byType(BackButtonIcon).last);
          await tester.pump(const Duration(milliseconds: 450));
          await tester.pump(const Duration(milliseconds: 450));
        }

        // 4. Open Borrower Reports from ProfileScreen
        await tester.tap(find.text(enStrings['nav_profile']!));
        await tester.pump(const Duration(milliseconds: 550));
        await tester.pump(const Duration(milliseconds: 550));
        final profileReportCard = find.byKey(
          const ValueKey('profile-my-reports-card'),
        );
        await tester.ensureVisible(profileReportCard);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(profileReportCard);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(ReportsScreen), findsOneWidget);
        expect(find.text(enStrings['reports_borrower_title']!), findsOneWidget);

        final borrowerReportsScroll = find
            .descendant(
              of: find.byType(ReportsScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.byType(BarChart),
          140,
          scrollable: borrowerReportsScroll,
        );
        expect(find.byType(BarChart), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byType(PieChart),
          140,
          scrollable: borrowerReportsScroll,
        );
        expect(find.byType(PieChart), findsOneWidget);

        // Return to Profile -> Logout
        await tester.tap(find.byType(BackButtonIcon).last);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        final logoutBtn = find.text(enStrings['profile_logout_btn']!);
        await tester.ensureVisible(logoutBtn);
        await tester.pump();
        await tester.tap(logoutBtn);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text(enStrings['profile_logout_confirm_action']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // 5. Sign in as Library Owner -> verify live newOrder alert & Tab #3 Reports
        await _signInOwner(tester);

        expect(
          find.byKey(const ValueKey('notification-bell-badge')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('notification-bell-btn')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.textContaining('KTB-1009'), findsWidgets);

        await tester.tap(find.byType(BackButtonIcon).last);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // Switch to Owner Tab #3 Reports
        await tester.tap(find.text(enStrings['nav_reports']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byKey(const ValueKey('owner_reports')), findsOneWidget);

        final ownerReportsScroll = find
            .descendant(
              of: find.byType(ReportsScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.byType(BarChart),
          140,
          scrollable: ownerReportsScroll,
        );
        expect(find.byType(BarChart), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byType(PieChart),
          140,
          scrollable: ownerReportsScroll,
        );
        expect(find.byType(PieChart), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('reports-top-categories-card')),
          140,
          scrollable: ownerReportsScroll,
        );
        expect(
          find.byKey(const ValueKey('reports-top-categories-card')),
          findsOneWidget,
        );

        // Scroll back to DateRangeSelectorBar and switch 7 Days vs 3 Months presets
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('reports-preset-7d')),
          -180,
          scrollable: ownerReportsScroll,
        );
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('reports-preset-7d')));
        await tester.pump(const Duration(milliseconds: 350));
        final count7d = (harness.reportsCubit.state as ReportsLoaded)
            .summary
            .totalOrdersCount;

        await tester.tap(find.byKey(const ValueKey('reports-preset-3m')));
        await tester.pump(const Duration(milliseconds: 350));
        final count3m = (harness.reportsCubit.state as ReportsLoaded)
            .summary
            .totalOrdersCount;

        expect(count3m, greaterThan(count7d));
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Arabic RTL Owner Notifications & Reports render cleanly at 360x690 with zero overflows',
      (tester) async {
        await _mountKitabiApp(tester, initialLocale: 'ar');
        await _signInOwner(tester, strings: arStrings);

        // Open NotificationsScreen in Arabic RTL
        await tester.tap(find.byKey(const ValueKey('notification-bell-btn')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text(arStrings['notifications_title']!), findsOneWidget);

        await tester.tap(find.byType(BackButtonIcon).last);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // Open Owner Tab #3 Reports in Arabic RTL
        await tester.tap(find.text(arStrings['nav_reports']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.text(arStrings['reports_title']!), findsOneWidget);
        final rtlReportsScroll = find
            .descendant(
              of: find.byType(ReportsScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.byType(BarChart),
          140,
          scrollable: rtlReportsScroll,
        );
        expect(find.byType(BarChart), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byType(PieChart),
          140,
          scrollable: rtlReportsScroll,
        );
        expect(find.byType(PieChart), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 600));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
