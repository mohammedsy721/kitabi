import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kitabi/core/localization/ar_strings.dart';
import 'package:kitabi/core/localization/locale_cubit.dart';
import 'package:kitabi/core/network/api_endpoints.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/core/routing/app_router.dart';
import 'package:kitabi/features/auth/data/models/user_model.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:kitabi/features/books/presentation/cubit/books_cubit.dart';
import 'package:kitabi/features/favorites/presentation/cubit/favorites_cubit.dart';
import 'package:kitabi/features/notifications/data/repositories/remote_notifications_repository.dart';
import 'package:kitabi/features/orders/data/models/order_enums.dart';
import 'package:kitabi/features/orders/presentation/cubit/borrow_cart_cubit.dart';
import 'package:kitabi/features/orders/presentation/cubit/borrower_orders_cubit.dart';
import 'package:kitabi/features/orders/presentation/cubit/owner_orders_cubit.dart';
import 'package:kitabi/features/orders/presentation/screens/order_details_screen.dart';
import 'package:kitabi/features/orders/presentation/widgets/return_countdown_widget.dart';
import 'package:kitabi/features/wallet/data/models/wallet_models.dart';
import 'package:kitabi/features/wallet/data/repositories/remote_wallet_repository.dart';
import 'package:kitabi/features/wallet/presentation/cubit/owner_wallet_cubit.dart';
import 'package:kitabi/features/wallet/presentation/cubit/wallet_cubit.dart';
import 'package:kitabi/features/wallet/presentation/screens/owner_wallet_requests_screen.dart';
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

  group('RemoteWalletRepository & Return Deadline Endpoint Contracts', () {
    test('RemoteWalletRepository hits exact Laravel Sanctum wallet endpoints', () async {
      final adapter = _RecordingAdapter((options) {
        if (options.path == ApiEndpoints.wallet && options.method == 'GET') {
          return _jsonResponse(<String, dynamic>{
            'data': <String, dynamic>{
              'balance': '35000.00',
              'owner_name': 'مكتبة النور',
              'owner_phone': '0999999999',
              'topup_requests': <Map<String, dynamic>>[],
              'transactions': <Map<String, dynamic>>[],
            },
          });
        }
        if (options.path == ApiEndpoints.walletTopupRequests &&
            options.method == 'POST') {
          return _jsonResponse(<String, dynamic>{
            'data': <String, dynamic>{
              'id': 11,
              'user_id': 2,
              'customer_name': 'نور',
              'customer_phone': '0955112233',
              'amount': '30000.00',
              'transfer_reference': 'TR-551122',
              'status': 'pending',
              'created_at': '2026-12-28T10:00:00Z',
            },
          }, statusCode: 201);
        }
        if (options.path == ApiEndpoints.ownerWalletTopupRequests &&
            options.method == 'GET') {
          return _jsonResponse(<String, dynamic>{
            'data': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 11,
                'user_id': 2,
                'customer_name': 'نور',
                'customer_phone': '0955112233',
                'amount': '30000.00',
                'transfer_reference': 'TR-551122',
                'status': 'pending',
                'created_at': '2026-12-28T10:00:00Z',
              },
            ],
            'meta': <String, dynamic>{
              'pending_count': 1,
              'approved_count': 0,
              'rejected_count': 0,
            },
          });
        }
        if (options.path == ApiEndpoints.ownerApproveWalletTopup(11) &&
            options.method == 'POST') {
          return _jsonResponse(<String, dynamic>{
            'data': <String, dynamic>{
              'id': 11,
              'user_id': 2,
              'customer_name': 'نور',
              'customer_phone': '0955112233',
              'amount': '30000.00',
              'transfer_reference': 'TR-551122',
              'status': 'approved',
              'created_at': '2026-12-28T10:00:00Z',
            },
          });
        }
        if (options.path == ApiEndpoints.ownerRejectWalletTopup(12) &&
            options.method == 'POST') {
          return _jsonResponse(<String, dynamic>{
            'data': <String, dynamic>{
              'id': 12,
              'user_id': 2,
              'customer_name': 'نور',
              'customer_phone': '0955112233',
              'amount': '10000.00',
              'transfer_reference': 'TR-BAD',
              'status': 'rejected',
              'rejection_reason': 'رقم الحوالة غير مطابق',
              'created_at': '2026-12-28T10:00:00Z',
            },
          });
        }
        return _jsonResponse(<String, dynamic>{'data': <String, dynamic>{}});
      });

      final dioClient = DioClient(
        secureStorage: _FakeSecureStorage(),
        localeProvider: () => 'ar',
        dio: Dio(BaseOptions(baseUrl: 'http://localhost:8000/api'))
          ..httpClientAdapter = adapter,
      );
      addTearDown(dioClient.dispose);

      final repo = RemoteWalletRepository(dioClient: dioClient);
      final summary = await repo.getWalletSummary();
      expect(summary.balance, equals(35000.0));
      expect(summary.ownerName, equals('مكتبة النور'));

      final submitted = await repo.submitTopupRequest(
        amount: 30000,
        transferReference: 'TR-551122',
      );
      expect(submitted.status, equals(WalletTopupStatus.pending));
      expect(submitted.transferReference, equals('TR-551122'));

      final ownerList = await repo.getOwnerTopupRequests(
        status: WalletTopupStatus.pending,
      );
      expect(ownerList.pendingCount, equals(1));
      expect(ownerList.requests.first.id, equals(11));

      final approved = await repo.approveTopupRequest(11);
      expect(approved.status, equals(WalletTopupStatus.approved));

      final rejected = await repo.rejectTopupRequest(
        12,
        reason: 'رقم الحوالة غير مطابق',
      );
      expect(rejected.status, equals(WalletTopupStatus.rejected));
      expect(rejected.rejectionReason, equals('رقم الحوالة غير مطابق'));

      expect(
        adapter.requests.map((r) => '${r.method} ${r.path}').toList(),
        equals(<String>[
          'GET /wallet',
          'POST /wallet/topup-requests',
          'GET /owner/wallet/topup-requests',
          'POST /owner/wallet/topup-requests/11/approve',
          'POST /owner/wallet/topup-requests/12/reject',
        ]),
      );
    });

    test('RemoteNotificationsRepository.checkDeadlineReminders posts to /notifications/check-deadlines', () async {
      final adapter = _RecordingAdapter((options) {
        return _jsonResponse(<String, dynamic>{
          'data': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'uuid-rem-1',
              'target_role': 'borrower',
              'type': 'return_reminder',
              'title_ar': 'تذكير بإرجاع كتاب غداً',
              'title_en': 'Return Reminder: Due Tomorrow',
              'body_ar': 'تبقّى يوم واحد فقط على موعد إرجاع الكتاب.',
              'body_en': 'Only 1 day left to return your book.',
              'related_order_id': 3,
              'remaining_days': 1,
              'is_read': false,
              'created_at': '2026-12-28T10:00:00Z',
            },
          ],
        });
      });

      final dioClient = DioClient(
        secureStorage: _FakeSecureStorage(),
        localeProvider: () => 'ar',
        dio: Dio(BaseOptions(baseUrl: 'http://localhost:8000/api'))
          ..httpClientAdapter = adapter,
      );
      addTearDown(dioClient.dispose);

      final repo = RemoteNotificationsRepository(dioClient: dioClient);
      final reminders = await repo.checkDeadlineReminders(
        role: UserRole.borrower,
        userId: 1,
      );

      expect(reminders, hasLength(1));
      expect(reminders.first.remainingDays, equals(1));
      expect(adapter.requests.single.method, equals('POST'));
      expect(
        adapter.requests.single.path,
        equals(ApiEndpoints.checkNotificationDeadlines),
      );
    });
  });

  group('End-to-End Arabic RTL Wallet, Return Countdown & Hidden Stock Badge (360x690)', () {
    testWidgets(
      'Customer tops up wallet -> Owner rejects with optional reason & approves -> Customer sees balance, reason & Received-only countdown',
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
        final walletCubit = WalletCubit(
          walletRepository: walletRepo,
          localeProvider: () => 'ar',
        );
        final ownerWalletCubit = OwnerWalletCubit(
          walletRepository: walletRepo,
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
          await ownerWalletCubit.close();
          await walletCubit.close();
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
            walletCubit: walletCubit,
            ownerWalletCubit: ownerWalletCubit,
            router: router,
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        // 1. Customer signs in & opens Wallet from catalog header
        unawaited(authCubit.login(phone: '0911111111', password: 'password123'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        await tester.tap(find.byKey(const ValueKey('catalog-wallet-btn')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(WalletScreen), findsOneWidget);

        // Submit top-up #1: verify fixed Owner Sham Cash image is shown in top-up sheet!
        await tester.tap(find.byKey(const ValueKey('wallet-open-topup-btn')));
        await tester.pump(const Duration(milliseconds: 400));
        expect(
          find.byKey(const ValueKey('wallet-owner-shamcash-image')),
          findsOneWidget,
        );
        await tester.enterText(
          find.byKey(const ValueKey('wallet-amount-field')),
          '30000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('wallet-ref-field')),
          'TR-778899',
        );
        final submitBtn = find.byKey(const ValueKey('wallet-submit-topup-btn'));
        await tester.ensureVisible(submitBtn);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(submitBtn);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.textContaining('TR-778899'), findsOneWidget);

        // Submit top-up #2: 15,000 SYP with transfer reference TR-REJECT-01
        await tester.tap(find.byKey(const ValueKey('wallet-open-topup-btn')));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.enterText(
          find.byKey(const ValueKey('wallet-amount-field')),
          '15000',
        );
        await tester.enterText(
          find.byKey(const ValueKey('wallet-ref-field')),
          'TR-REJECT-01',
        );
        await tester.ensureVisible(submitBtn);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.tap(submitBtn);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.textContaining('TR-REJECT-01'), findsOneWidget);

        // Clear queued toast snackbars before switching session/tapping bottom nav
        ScaffoldMessenger.of(
          tester.element(find.byType(Scaffold).first),
        ).clearSnackBars();
        await tester.pump(const Duration(milliseconds: 400));

        // 2. Owner signs in & opens Wallet Top-Up Requests
        unawaited(authCubit.logout());
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 300));
        unawaited(authCubit.login(phone: '0922222222', password: 'password123'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        // Owner immediately sees Wallet Top-Up Requests icon beside Notifications on Inventory tab!
        expect(
          find.byKey(const ValueKey('owner-catalog-wallet-btn')),
          findsOneWidget,
        );

        // Navigate to Owner Orders tab and verify NO stock-deducted badge on OwnerOrderCard
        await tester.tap(find.text(arStrings['nav_orders']!));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(
          find.text(arStrings['order_details_stock_deducted_badge']!),
          findsNothing,
        );

        // Open Owner Wallet Top-Up Requests via header button
        await tester.tap(find.byKey(const ValueKey('owner-orders-wallet-btn')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(OwnerWalletRequestsScreen), findsOneWidget);
        expect(find.text('TR-778899'), findsOneWidget);
        expect(find.text('TR-REJECT-01'), findsOneWidget);

        // Reject request #2 (TR-REJECT-01) WITH optional reason
        final rejectBtn = find.byKey(const ValueKey('owner-wallet-reject-2'));
        await tester.ensureVisible(rejectBtn);
        await tester.pump();
        await tester.tap(rejectBtn);
        await tester.pump(const Duration(milliseconds: 300));

        await tester.enterText(
          find.byKey(const ValueKey('owner-wallet-reject-reason-field')),
          'رقم الحوالة غير موجود في الكشف',
        );
        await tester.tap(
          find.byKey(const ValueKey('owner-wallet-reject-confirm')),
        );
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // Approve request #1 (TR-778899)
        final approveBtn = find.byKey(const ValueKey('owner-wallet-approve-1'));
        await tester.ensureVisible(approveBtn);
        await tester.pump();
        await tester.tap(approveBtn);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(
          find.byKey(const ValueKey('owner-wallet-approve-confirm')),
        );
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // Owner marks Order #2 (status: sent -> received) so Customer countdown activates!
        unawaited(
          ordersRepo.updateOrderStatus(
            orderId: 2,
            status: OrderStatus.received,
            asOwner: true,
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        // 3. Customer signs back in -> opens Wallet -> verifies balance, rejection reason & ledger!
        unawaited(authCubit.logout());
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 300));
        unawaited(authCubit.login(phone: '0911111111', password: 'password123'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        router.push(AppRoutes.wallet);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.textContaining('30,000'), findsWidgets);
        expect(
          find.textContaining('رقم الحوالة غير موجود في الكشف'),
          findsOneWidget,
        );

        // Switch to Transactions tab -> sees credited top-up movement
        await tester.tap(find.byKey(const ValueKey('wallet-tab-transactions')));
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.textContaining('TR-778899'), findsOneWidget);

        // 4. Open Order #2 (now marked 'received' by Owner) -> live countdown IS visible
        //    and 'تم خصم المخزون' is strictly hidden!
        router.push(AppRoutes.orderDetailPath(2));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        expect(find.byType(OrderDetailsScreen), findsOneWidget);
        expect(
          find.byKey(const ValueKey('order-details-return-countdown')),
          findsOneWidget,
        );
        expect(find.byType(ReturnCountdownWidget), findsOneWidget);
        expect(
          find.text(arStrings['order_details_stock_deducted_badge']!),
          findsNothing,
        );

        await tester.pump(const Duration(milliseconds: 4200));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
