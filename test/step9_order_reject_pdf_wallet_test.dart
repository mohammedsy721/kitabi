import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kitabi/core/localization/app_localizations.dart';
import 'package:kitabi/core/localization/ar_strings.dart';
import 'package:kitabi/core/localization/locale_cubit.dart';
import 'package:kitabi/core/network/api_endpoints.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/core/routing/app_router.dart';
import 'package:kitabi/core/theme/app_theme.dart';
import 'package:kitabi/features/auth/data/models/user_model.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:kitabi/features/books/presentation/cubit/books_cubit.dart';
import 'package:kitabi/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:kitabi/features/notifications/presentation/cubit/notifications_cubit.dart';
import 'package:kitabi/features/orders/data/models/order_enums.dart';
import 'package:kitabi/features/orders/data/repositories/remote_orders_repository.dart';
import 'package:kitabi/features/orders/presentation/cubit/borrow_cart_cubit.dart';
import 'package:kitabi/features/orders/presentation/cubit/borrower_orders_cubit.dart';
import 'package:kitabi/features/orders/presentation/cubit/owner_orders_cubit.dart';
import 'package:kitabi/features/orders/presentation/screens/order_details_screen.dart';
import 'package:kitabi/features/orders/presentation/widgets/return_countdown_widget.dart';
import 'package:kitabi/features/reports/data/models/report_models.dart';
import 'package:kitabi/features/reports/data/services/report_pdf_service.dart';
import 'package:kitabi/features/reports/presentation/cubit/reports_cubit.dart';
import 'package:kitabi/features/reports/presentation/screens/reports_screen.dart';
import 'package:kitabi/features/wallet/presentation/screens/wallet_screen.dart';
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
  }) async => _store[key];

  @override
  Future<void> delete({
    required String key,
    IOSOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => _store.remove(key);
}

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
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

  group('Relative Time Formatting, Order Rejection API & PDF Generation', () {
    test('AppLocalizations.formatRelativeTime produces natural Arabic & English durations', () {
      final now = DateTime(2026, 12, 29, 12, 0, 0);
      final ar = AppLocalizations(const Locale('ar'));
      final en = AppLocalizations(const Locale('en'));

      expect(
        ar.formatRelativeTime(now.subtract(const Duration(seconds: 25)), now: now),
        equals('الآن'),
      );
      expect(
        ar.formatRelativeTime(now.subtract(const Duration(minutes: 1)), now: now),
        equals('منذ 1 دقيقة'),
      );
      expect(
        ar.formatRelativeTime(now.subtract(const Duration(minutes: 2)), now: now),
        equals('منذ دقيقتين'),
      );
      expect(
        ar.formatRelativeTime(now.subtract(const Duration(minutes: 5)), now: now),
        equals('منذ 5 دقائق'),
      );
      expect(
        ar.formatRelativeTime(now.subtract(const Duration(hours: 1)), now: now),
        equals('منذ 1 ساعة'),
      );
      expect(
        ar.formatRelativeTime(now.subtract(const Duration(hours: 2)), now: now),
        equals('منذ ساعتين'),
      );
      expect(
        ar.formatRelativeTime(now.subtract(const Duration(hours: 4)), now: now),
        equals('منذ 4 ساعات'),
      );
      expect(
        ar.formatRelativeTime(now.subtract(const Duration(days: 1)), now: now),
        equals('منذ 1 يوم'),
      );
      expect(
        ar.formatRelativeTime(now.subtract(const Duration(days: 2)), now: now),
        equals('منذ يومين'),
      );
      expect(
        ar.formatRelativeTime(now.subtract(const Duration(days: 3)), now: now),
        equals('منذ 3 أيام'),
      );

      expect(
        en.formatRelativeTime(now.subtract(const Duration(seconds: 15)), now: now),
        equals('Just now'),
      );
      expect(
        en.formatRelativeTime(now.subtract(const Duration(minutes: 5)), now: now),
        equals('5m ago'),
      );
      expect(
        en.formatRelativeTime(now.subtract(const Duration(hours: 1)), now: now),
        equals('1h ago'),
      );
    });

    test('RemoteOrdersRepository.rejectOrder posts to /owner/orders/{id}/reject with optional reason', () async {
      final adapter = _RecordingAdapter((options) {
        final data = options.data is Map ? options.data as Map : const {};
        return _jsonResponse(<String, dynamic>{
          'data': <String, dynamic>{
            'id': 7,
            'order_number': 'KTB-1007',
            'borrower_id': 1,
            'borrower_name': 'أحمد القارئ',
            'borrower_phone': '0911111111',
            'location': 'دمشق',
            'payment_info': 'الدفع عند الاستلام',
            'status': 'rejected',
            'rejection_reason': data['reason'],
            'payment_status': 'unpaid',
            'stock_deducted': false,
            'total_price': '15000.00',
            'created_at': '2026-12-29T10:00:00Z',
            'items': const <dynamic>[],
          },
        });
      });

      final dioClient = DioClient(
        secureStorage: _FakeSecureStorage(),
        localeProvider: () => 'ar',
        dio: Dio(BaseOptions(baseUrl: 'http://localhost:8000/api'))
          ..httpClientAdapter = adapter,
      );
      addTearDown(dioClient.dispose);

      final repo = RemoteOrdersRepository(dioClient: dioClient);

      final withReason = await repo.rejectOrder(
        7,
        reason: 'النسخة محجوزة حالياً',
      );
      expect(withReason.status, equals(OrderStatus.rejected));
      expect(withReason.isRejected, isTrue);
      expect(withReason.rejectionReason, equals('النسخة محجوزة حالياً'));
      expect(adapter.requests.last.method, equals('POST'));
      expect(
        adapter.requests.last.path,
        equals(ApiEndpoints.ownerRejectOrder(7)),
      );
      expect(
        adapter.requests.last.data,
        equals(<String, dynamic>{'reason': 'النسخة محجوزة حالياً'}),
      );

      final withoutReason = await repo.rejectOrder(7);
      expect(withoutReason.status, equals(OrderStatus.rejected));
      expect(withoutReason.rejectionReason, isNull);
      expect(adapter.requests.last.data, equals(<String, dynamic>{}));
    });

    test('ReportPdfService generates valid Arabic RTL and English LTR PDF documents offline', () async {
      final summary = LibraryReportSummary(
        fromDate: DateTime(2026, 12, 1),
        toDate: DateTime(2026, 12, 29),
        totalOrdersCount: 12,
        totalBorrowedBooksCount: 19,
        totalValue: 145000,
        paidOrdersCount: 9,
        unpaidOrdersCount: 3,
        timeSeries: const [
          TimeSeriesPoint(
            label: 'Dec 20',
            ordersCount: 4,
            borrowedBooksCount: 6,
          ),
          TimeSeriesPoint(
            label: 'Dec 28',
            ordersCount: 8,
            borrowedBooksCount: 13,
          ),
        ],
        statusBreakdown: const StatusBreakdown(
          preparing: 2,
          sent: 3,
          received: 6,
          rejected: 1,
        ),
        categoryStats: const [
          CategoryBorrowStat(
            categoryId: 1,
            nameAr: 'الأدب والرواية',
            nameEn: 'Literature & Fiction',
            borrowedBooksCount: 11,
            ordersCount: 7,
          ),
        ],
      );

      const pdfService = ReportPdfService();
      final arBytes = await pdfService.buildReportPdf(
        summary: summary,
        l10n: AppLocalizations(const Locale('ar')),
        locale: const Locale('ar'),
        libraryName: 'مكتبة كتابي',
        generatedAt: DateTime(2026, 12, 29, 12, 30),
      );
      expect(arBytes.length, greaterThan(500));
      expect(utf8.decode(arBytes.sublist(0, 5)), equals('%PDF-'));

      final enBytes = await pdfService.buildReportPdf(
        summary: summary,
        l10n: AppLocalizations(const Locale('en')),
        locale: const Locale('en'),
        libraryName: 'Kitabi Library',
        generatedAt: DateTime(2026, 12, 29, 12, 30),
      );
      expect(enBytes.length, greaterThan(500));
      expect(utf8.decode(enBytes.sublist(0, 5)), equals('%PDF-'));
    });
  });

  group('End-to-End Arabic RTL Verification for All 5 Features (360x690)', () {
    testWidgets(
      'Owner rejects order with reason, sees elapsed time, zero stock-deduction notice -> Customer sees rejected order & top-bar-only wallet',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 690));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final storage = _FakeSecureStorage();
        final localeCubit = LocaleCubit();
        await localeCubit.loadSavedLocale();
        await localeCubit.setLocale(const Locale('ar'));

        final authRepo = MockAuthRepository(
          secureStorage: storage,
          localeProvider: () => 'ar',
          simulatedDelay: Duration.zero,
        );
        final booksRepo = MockBooksRepository(
          localeProvider: () => 'ar',
          simulatedDelay: Duration.zero,
        );
        final favoritesRepo = MockFavoritesRepository(
          localeProvider: () => 'ar',
          simulatedDelay: Duration.zero,
        );
        final ordersRepo = MockOrdersRepository(
          localeProvider: () => 'ar',
          simulatedDelay: Duration.zero,
        );
        final notificationsRepo = MockNotificationsRepository(
          localeProvider: () => 'ar',
          simulatedDelay: Duration.zero,
        );
        final reportsRepo = MockReportsRepository(
          localeProvider: () => 'ar',
          simulatedDelay: Duration.zero,
        );
        final walletRepo = MockWalletRepository(
          localeProvider: () => 'ar',
          simulatedDelay: Duration.zero,
        );

        final authCubit = AuthCubit(
          authRepository: authRepo,
          localeProvider: () => 'ar',
        );
        final booksCubit = BooksCubit(
          booksRepository: booksRepo,
          localeProvider: () => 'ar',
        );
        final favoritesCubit = FavoritesCubit(
          favoritesRepository: favoritesRepo,
          localeProvider: () => 'ar',
        );
        final borrowCartCubit = BorrowCartCubit(
          ordersRepository: ordersRepo,
          localeProvider: () => 'ar',
        );
        final borrowerOrdersCubit = BorrowerOrdersCubit(
          ordersRepository: ordersRepo,
          localeProvider: () => 'ar',
        );
        final ownerOrdersCubit = OwnerOrdersCubit(
          ordersRepository: ordersRepo,
          localeProvider: () => 'ar',
        );

        final refreshStream = GoRouterRefreshStream(authCubit.stream);
        final router = AppRouter.createRouter(
          authCubit: authCubit,
          refreshListenable: refreshStream,
          initialLocation: AppRoutes.login,
        );

        addTearDown(() async {
          refreshStream.dispose();
          router.dispose();
          await ownerOrdersCubit.close();
          await borrowerOrdersCubit.close();
          await borrowCartCubit.close();
          await favoritesCubit.close();
          await booksCubit.close();
          await authCubit.close();
          await localeCubit.close();
        });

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
            reportsRepository: reportsRepo,
            walletRepository: walletRepo,
            router: router,
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        // 1. Owner signs in and opens Orders tab
        unawaited(
          authCubit.login(phone: '0922222222', password: 'password123'),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        await tester.tap(find.text(arStrings['nav_orders']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // Elapsed relative time is shown on Owner order cards (Req #4)
        expect(find.byKey(const ValueKey('owner-order-elapsed-4')), findsOneWidget);

        // Open quick status sheet on Order #4 -> NO stock-deduction notice (Req #3)
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, -180),
        );
        await tester.pump(const Duration(milliseconds: 250));
        final quickStatusBtn = find.byKey(
          const ValueKey('owner-order-quick-status-4'),
        );
        await tester.tap(quickStatusBtn);
        await tester.pump(const Duration(milliseconds: 350));
        expect(
          find.byKey(const ValueKey('quick-status-option-sent')),
          findsOneWidget,
        );
        expect(
          find.text(arStrings['order_details_sent_stock_notice']!),
          findsNothing,
        );
        expect(find.textContaining('يخصم الكميات'), findsNothing);
        // Close sheet cleanly via barrier tap
        await tester.tapAt(const Offset(180, 40));
        await tester.pump(const Duration(milliseconds: 350));

        // Open Order #1 details as Owner -> NO stock-deduction notice + Reject button exists
        router.push(AppRoutes.orderDetailPath(1));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(OrderDetailsScreen), findsOneWidget);
        expect(
          find.text(arStrings['order_details_sent_stock_notice']!),
          findsNothing,
        );
        expect(find.textContaining('يخصم الكميات'), findsNothing);
        final detailsRejectBtn = find.byKey(
          const ValueKey('order-details-reject-btn'),
        );
        await tester.ensureVisible(detailsRejectBtn);
        await tester.pump();
        expect(detailsRejectBtn, findsOneWidget);

        // Reject Order #1 with optional reason (Req #1)
        await tester.tap(detailsRejectBtn);
        await tester.pump(const Duration(milliseconds: 350));
        await tester.enterText(
          find.byKey(const ValueKey('owner-order-reject-reason-field')),
          'العنوان خارج نطاق التوصيل حالياً',
        );
        await tester.tap(
          find.byKey(const ValueKey('owner-order-reject-confirm')),
        );
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        expect(
          find.byKey(const ValueKey('order-status-rejected-banner')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('order-details-rejection-reason')),
          findsOneWidget,
        );
        expect(
          find.textContaining('العنوان خارج نطاق التوصيل حالياً'),
          findsOneWidget,
        );

        // Pop back & check Owner Reports screen has PDF export button (Req #2)
        router.pop();
        await tester.pump(const Duration(milliseconds: 400));
        ScaffoldMessenger.of(
          tester.element(find.byType(Scaffold).first),
        ).clearSnackBars();
        await tester.pump(const Duration(milliseconds: 200));

        await tester.tap(find.text(arStrings['nav_reports']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(
          find.byKey(const ValueKey('reports-export-pdf-btn')),
          findsOneWidget,
        );

        // 2. Customer signs in -> verifies rejected order + top-bar-only wallet (Req #1 & #5)
        unawaited(authCubit.logout());
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 300));
        unawaited(
          authCubit.login(phone: '0911111111', password: 'password123'),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        // Top-bar wallet icon present on Catalog
        expect(find.byKey(const ValueKey('catalog-wallet-btn')), findsOneWidget);

        // My Orders tab: top-bar wallet icon + Order #1 shows Rejected + reason
        await tester.tap(find.text(arStrings['nav_orders']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(
          find.byKey(const ValueKey('borrower-orders-wallet-btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('order-card-rejection-reason-1')),
          findsOneWidget,
        );
        expect(
          find.textContaining('العنوان خارج نطاق التوصيل حالياً'),
          findsOneWidget,
        );

        // Open rejected Order #1 details as Customer -> Rejected banner + reason, NO countdown, NO cancel
        router.push(AppRoutes.orderDetailPath(1));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(
          find.byKey(const ValueKey('order-status-rejected-banner')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('order-details-rejection-reason')),
          findsOneWidget,
        );
        expect(find.byType(ReturnCountdownWidget), findsNothing);
        expect(
          find.byKey(const ValueKey('order-details-cancel-btn')),
          findsNothing,
        );
        router.pop();
        await tester.pump(const Duration(milliseconds: 400));

        // Favorites tab: top-bar wallet icon present
        await tester.tap(find.text(arStrings['nav_favorites']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(
          find.byKey(const ValueKey('favorites-wallet-btn')),
          findsOneWidget,
        );

        // Profile tab: NO wallet card in body, ONLY top-bar wallet icon (Req #5)
        await tester.tap(find.text(arStrings['nav_profile']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(
          find.byKey(const ValueKey('profile-wallet-card')),
          findsNothing,
        );
        expect(
          find.text(arStrings['wallet_profile_card_title']!),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('profile-wallet-btn')), findsOneWidget);

        // Tapping top-bar wallet icon opens WalletScreen
        await tester.tap(find.byKey(const ValueKey('profile-wallet-btn')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(WalletScreen), findsOneWidget);

        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Owner ReportsScreen triggers PDF export callback on tap; Borrower ReportsScreen hides PDF button',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 690));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final authRepo = MockAuthRepository(
          secureStorage: _FakeSecureStorage(),
          localeProvider: () => 'ar',
          simulatedDelay: Duration.zero,
        );
        final reportsRepo = MockReportsRepository(
          localeProvider: () => 'ar',
          simulatedDelay: Duration.zero,
        );
        final notificationsRepo = MockNotificationsRepository(
          localeProvider: () => 'ar',
          simulatedDelay: Duration.zero,
        );

        final authCubit = AuthCubit(
          authRepository: authRepo,
          localeProvider: () => 'ar',
        );
        final reportsCubit = ReportsCubit(
          reportsRepository: reportsRepo,
          localeProvider: () => 'ar',
        );
        final notificationsCubit = NotificationsCubit(
          notificationsRepository: notificationsRepo,
          localeProvider: () => 'ar',
        );
        addTearDown(() async {
          await notificationsCubit.close();
          await reportsCubit.close();
          await authCubit.close();
        });

        LibraryReportSummary? exportedSummary;

        // Owner session
        unawaited(
          authCubit.login(phone: '0922222222', password: 'password123'),
        );
        await tester.pump(const Duration(milliseconds: 50));
        unawaited(reportsCubit.loadReport(role: UserRole.owner));
        await tester.pump(const Duration(milliseconds: 50));

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<AuthCubit>.value(value: authCubit),
              BlocProvider<ReportsCubit>.value(value: reportsCubit),
              BlocProvider<NotificationsCubit>.value(value: notificationsCubit),
            ],
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: KitabiTheme.light(const Locale('ar')),
              home: Scaffold(
                body: ReportsScreen(
                  onExportPdfOverride: (summary) async {
                    exportedSummary = summary;
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));

        final exportBtn = find.byKey(const ValueKey('reports-export-pdf-btn'));
        expect(exportBtn, findsOneWidget);
        await tester.tap(exportBtn);
        await tester.pump(const Duration(milliseconds: 300));
        expect(exportedSummary, isNotNull);
        expect(exportedSummary!.totalOrdersCount, greaterThan(0));

        // Switch to Borrower -> PDF export button must be hidden
        unawaited(authCubit.logout());
        await tester.pump(const Duration(milliseconds: 50));
        unawaited(
          authCubit.login(phone: '0911111111', password: 'password123'),
        );
        await tester.pump(const Duration(milliseconds: 50));
        unawaited(
          reportsCubit.loadReport(role: UserRole.borrower, userId: 1),
        );
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byKey(const ValueKey('reports-export-pdf-btn')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
