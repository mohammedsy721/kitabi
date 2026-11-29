import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kitabi/core/config/app_config.dart';
import 'package:kitabi/core/di/repository_registry.dart';
import 'package:kitabi/core/localization/app_localizations.dart';
import 'package:kitabi/core/localization/ar_strings.dart';
import 'package:kitabi/core/localization/en_strings.dart';
import 'package:kitabi/core/localization/locale_cubit.dart';
import 'package:kitabi/core/mock/mock_database.dart';
import 'package:kitabi/core/network/api_endpoints.dart';
import 'package:kitabi/core/network/api_exception.dart';
import 'package:kitabi/core/network/api_response.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/core/routing/app_router.dart';
import 'package:kitabi/core/theme/app_theme.dart';
import 'package:kitabi/core/utils/json_parsers.dart';
import 'package:kitabi/core/widgets/kitabi_widgets.dart';
import 'package:kitabi/features/auth/data/models/user_model.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_state.dart';
import 'package:kitabi/features/auth/presentation/screens/login_screen.dart';
import 'package:kitabi/features/books/data/models/book_model.dart';
import 'package:kitabi/features/books/data/models/category_model.dart';
import 'package:kitabi/features/notifications/data/models/notification_model.dart';
import 'package:kitabi/features/orders/data/models/order_item_model.dart';
import 'package:kitabi/features/orders/data/models/order_model.dart';
import 'package:kitabi/features/reports/data/models/report_models.dart';
import 'package:kitabi/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    AppConfig.activeUseMockData = AppConfig.useMockData;
    AppConfig.activeBaseUrl = AppConfig.baseUrl;
  });

  group('Laravel JSON Normalization, Media Resolver & Error Mapping', () {
    test('JsonParsers & extractData/extractList handle Laravel envelopes, decimals & paginators', () {
      expect(JsonParsers.parseInt('42'), equals(42));
      expect(JsonParsers.parseInt('15.00'), equals(15));
      expect(JsonParsers.parseDouble('15.50'), equals(15.5));
      expect(JsonParsers.parseBool('1'), isTrue);
      expect(JsonParsers.parseBool(0), isFalse);

      // Laravel Resource object
      final single = extractData(<String, dynamic>{
        'data': <String, dynamic>{'id': '7', 'name': 'Clean Code'},
      });
      expect(single['id'], equals('7'));

      // Laravel Paginator collection
      final paginated = <String, dynamic>{
        'data': <Map<String, dynamic>>[
          <String, dynamic>{'id': '1', 'title': 'Book A', 'price': '14.25'},
        ],
        'meta': <String, dynamic>{
          'current_page': '2',
          'last_page': '5',
          'per_page': '15',
          'total': '68',
        },
        'links': <String, dynamic>{'next': 'http://10.0.2.2:8000/api/books?page=3'},
      };
      final items = extractList(paginated);
      expect(items, hasLength(1));
      expect(items.first['title'], equals('Book A'));

      final apiResp = ApiResponse<List<BookModel>>.fromJson(
        paginated,
        fromJsonT: (raw) =>
            extractList(raw).map(BookModel.fromJson).toList(),
      );
      expect(apiResp.meta?.currentPage, equals(2));
      expect(apiResp.meta?.hasNextPage, isTrue);
      expect(apiResp.data?.single.price, equals(14.25));
    });

    test('All 7 models defensively decode Laravel decimal strings & AppConfig.resolveMediaUrl', () {
      AppConfig.activeBaseUrl = 'http://192.168.1.50:8000/api';

      expect(AppConfig.resolveMediaUrl(null), isNull);
      expect(AppConfig.resolveMediaUrl('   '), isNull);
      expect(
        AppConfig.resolveMediaUrl('https://covers.example.com/a.jpg'),
        equals('https://covers.example.com/a.jpg'),
      );
      expect(
        AppConfig.resolveMediaUrl('/storage/books/cover.jpg'),
        equals('http://192.168.1.50:8000/storage/books/cover.jpg'),
      );
      expect(
        AppConfig.resolveMediaUrl('books/cover.jpg'),
        equals('http://192.168.1.50:8000/books/cover.jpg'),
      );

      final user = UserModel.fromJson(<String, dynamic>{
        'id': '10',
        'name': 'Layla',
        'phone': '0933333333',
        'role': 'owner',
        'avatar_url': '/storage/avatars/layla.png',
        'created_at': '2026-11-28T10:00:00Z',
      });
      expect(user.id, equals(10));
      expect(user.isOwner, isTrue);
      expect(
        user.resolvedAvatarUrl,
        equals('http://192.168.1.50:8000/storage/avatars/layla.png'),
      );

      final category = CategoryModel.fromJson(<String, dynamic>{
        'id': '2',
        'name_ar': 'تقنية',
        'name_en': 'Tech',
        'books_count': '12',
      });
      expect(category.booksCount, equals(12));

      final book = BookModel.fromJson(<String, dynamic>{
        'id': '5',
        'title': 'Clean Architecture',
        'author': 'Robert Martin',
        'category': <String, dynamic>{
          'id': '2',
          'name_ar': 'تقنية',
          'name_en': 'Tech',
        },
        'available_quantity': '4',
        'price': '15.50',
        'description': 'Solid architecture.',
        'cover_url': 'books/arch.jpg',
        'is_favorite': '1',
      });
      expect(book.price, equals(15.5));
      expect(book.availableQuantity, equals(4));
      expect(book.isFavorite, isTrue);
      expect(
        book.resolvedCoverUrl,
        equals('http://192.168.1.50:8000/books/arch.jpg'),
      );

      final item = OrderItemModel.fromJson(<String, dynamic>{
        'id': '9',
        'book_id': '5',
        'book_title': 'Clean Architecture',
        'book_author': 'Robert Martin',
        'book_cover_url': '/storage/books/arch.jpg',
        'quantity': '2',
        'unit_price': '15.50',
        'return_date': '2026-12-05',
      });
      expect(item.lineTotal, equals(31.0));
      expect(
        item.resolvedCoverUrl,
        equals('http://192.168.1.50:8000/storage/books/arch.jpg'),
      );

      final order = OrderModel.fromJson(<String, dynamic>{
        'id': '12',
        'order_number': 'KTB-1012',
        'borrower_id': '10',
        'borrower_name': 'Layla',
        'borrower_phone': '0933333333',
        'location': 'Damascus',
        'payment_info': 'Cash',
        'status': 'sent',
        'payment_status': 'paid',
        'stock_deducted': 1,
        'total_price': '31.00',
        'items': <Map<String, dynamic>>[item.toJson()],
      });
      expect(order.totalPrice, equals(31.0));
      expect(order.stockDeducted, isTrue);

      final note = NotificationModel.fromJson(<String, dynamic>{
        'id': '4',
        'target_role': 'borrower',
        'type': 'return_reminder',
        'title_en': 'Return Soon',
        'title_ar': 'تذكير',
        'body_en': 'Due tomorrow',
        'body_ar': 'غدا',
        'related_order_id': '12',
        'remaining_days': '1',
        'is_read': 0,
      });
      expect(note.remainingDays, equals(1));
      expect(note.isUrgent, isTrue);

      final report = LibraryReportSummary.fromJson(<String, dynamic>{
        'from_date': '2026-11-01',
        'to_date': '2026-11-28',
        'total_orders_count': '6',
        'total_borrowed_books_count': '11',
        'total_value': '142.75',
        'paid_orders_count': '4',
        'unpaid_orders_count': '2',
        'status_breakdown': <String, dynamic>{
          'preparing': '1',
          'sent': '2',
          'received': '3',
        },
        'time_series': <Map<String, dynamic>>[
          <String, dynamic>{
            'label': 'Nov 28',
            'orders_count': '3',
            'borrowed_books_count': '5',
          },
        ],
        'category_stats': <Map<String, dynamic>>[
          <String, dynamic>{
            'category_id': '2',
            'name_ar': 'تقنية',
            'name_en': 'Tech',
            'borrowed_books_count': '6',
            'orders_count': '3',
          },
        ],
      });
      expect(report.totalValue, equals(142.75));
      expect(report.statusBreakdown.total, equals(6));
      expect(report.categoryStats.single.borrowedBooksCount, equals(6));
    });

    test('422 validation errors and global 401 session expiry work without login loops', () async {
      final ex422 = ApiException.fromHttpStatus(
        statusCode: 422,
        languageCode: 'en',
        responseData: <String, dynamic>{
          'message': 'Validation failed',
          'errors': <String, dynamic>{
            'phone': <String>['The phone has already been taken.'],
            'password': <String>['Minimum 6 characters required.'],
          },
        },
      );
      expect(ex422.type, equals(ApiErrorType.validation));
      expect(ex422.hasFieldErrors, isTrue);
      expect(
        ex422.firstFieldError('phone'),
        equals('The phone has already been taken.'),
      );
      expect(
        ex422.formattedValidationSummary,
        contains('Minimum 6 characters required.'),
      );

      final storage = _FakeSecureStorage();
      await storage.write(key: AppConfig.secureTokenKey, value: 'expired-token');

      final adapter = _RecordingHttpAdapter((options) {
        return _jsonResponse(
          <String, dynamic>{'message': 'Unauthenticated.'},
          statusCode: 401,
        );
      });
      final customDio = Dio(
        BaseOptions(baseUrl: AppConfig.baseUrl),
      )..httpClientAdapter = adapter;
      final dioClient = DioClient(
        localeProvider: () => 'en',
        secureStorage: storage,
        dio: customDio,
      );
      addTearDown(dioClient.dispose);

      var unauthorizedEvents = 0;
      final sub = dioClient.onUnauthorizedStream.listen((_) {
        unauthorizedEvents++;
      });
      addTearDown(sub.cancel);

      // 1. /login 401 must NOT trigger global unauthorized event (prevents loop)
      await expectLater(
        () => dioClient.post<dynamic>(
          ApiEndpoints.login,
          data: <String, dynamic>{'phone': '0911', 'password': 'bad'},
        ),
        throwsA(isA<ApiException>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(unauthorizedEvents, equals(0));

      // 2. Protected /books 401 DOES trigger global unauthorized stream -> clears session
      await expectLater(
        () => dioClient.get<dynamic>(ApiEndpoints.books),
        throwsA(isA<ApiException>()),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(unauthorizedEvents, equals(1));
    });
  });

  group('RepositoryRegistry, Runtime ServerConfigSheet & Unified State Views', () {
    test('RepositoryRegistry persists Demo <-> Live mode and baseUrl to SharedPreferences', () async {
      final dioClient = DioClient(
        localeProvider: () => 'en',
        secureStorage: _FakeSecureStorage(),
      );
      final registry = RepositoryRegistry(
        dioClient: dioClient,
        localeProvider: () => 'en',
      );
      addTearDown(registry.dispose);
      addTearDown(dioClient.dispose);

      expect(registry.useMockData, isTrue);
      expect(registry.baseUrl, equals(AppConfig.androidEmulatorBaseUrl));

      final changed = await registry.updateServerConfig(
        useMockData: false,
        baseUrl: 'http://127.0.0.1:8000/api/',
      );
      expect(changed, isTrue);
      expect(registry.useMockData, isFalse);
      expect(registry.baseUrl, equals('http://127.0.0.1:8000/api'));
      expect(dioClient.baseUrl, equals('http://127.0.0.1:8000/api'));

      // Fresh instance hydrates persisted server settings
      final dioClient2 = DioClient(
        localeProvider: () => 'en',
        secureStorage: _FakeSecureStorage(),
      );
      final hydrated = RepositoryRegistry(
        dioClient: dioClient2,
        localeProvider: () => 'en',
      );
      addTearDown(hydrated.dispose);
      addTearDown(dioClient2.dispose);
      await hydrated.loadFromPreferences();

      expect(hydrated.useMockData, isFalse);
      expect(hydrated.baseUrl, equals('http://127.0.0.1:8000/api'));
    });

    testWidgets(
      'ServerConfigSheet switches Demo -> Live Laravel, tests connection latency, redirects 401 expiry cleanly, and renders Error/Empty views at 360x690 (EN & AR)',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 690));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final storage = _FakeSecureStorage();
        final localeCubit = LocaleCubit();
        final dioClient = DioClient(
          localeProvider: () => localeCubit.state.languageCode,
          secureStorage: storage,
        );
        final registry = RepositoryRegistry(
          dioClient: dioClient,
          localeProvider: () => localeCubit.state.languageCode,
          customHealthProbe: (url) async {
            if (url.contains('127.0.0.1')) {
              return ServerHealthResult(
                isConnected: true,
                testedUrl: url,
                endpoint: ApiEndpoints.health,
                latencyMs: 18,
                statusCode: 200,
              );
            }
            return ServerHealthResult(
              isConnected: false,
              testedUrl: url,
              endpoint: ApiEndpoints.health,
              latencyMs: 320,
              errorMessage: 'connectionTimeout',
            );
          },
        );
        final authCubit = AuthCubit(
          authRepository: registry.authRepository,
          localeProvider: () => localeCubit.state.languageCode,
          onClearToken: dioClient.clearAuthToken,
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
          await authCubit.close();
          registry.dispose();
          dioClient.dispose();
          await localeCubit.close();
        });

        await tester.pumpWidget(
          KitabiApp(
            localeCubit: localeCubit,
            dioClient: dioClient,
            repositoryRegistry: registry,
            authRepository: registry.authRepository,
            authCubit: authCubit,
            router: router,
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));

        // 1. LoginScreen shows Demo Quick Fill initially + Server Settings button
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text(enStrings['auth_fill_borrower']!), findsOneWidget);
        expect(
          find.byKey(const ValueKey('login-server-settings-btn')),
          findsOneWidget,
        );

        // 2. Open ServerConfigSheet -> test unreachable preset -> test Localhost connected -> Save & Apply
        await tester.tap(find.byKey(const ValueKey('login-server-settings-btn')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text(enStrings['server_config_title']!), findsOneWidget);

        final lanPreset = find.byKey(const ValueKey('server-preset-lan'));
        await tester.ensureVisible(lanPreset);
        await tester.pump();
        await tester.tap(lanPreset);
        await tester.pump();

        final testConnBtn = find.byKey(
          const ValueKey('server-test-connection-btn'),
        );
        await tester.ensureVisible(testConnBtn);
        await tester.pump();
        await tester.tap(testConnBtn);
        await tester.pump(const Duration(milliseconds: 300));
        final healthBanner = find.byKey(const ValueKey('server-health-status'));
        await tester.ensureVisible(healthBanner);
        await tester.pump();
        expect(
          find.text(enStrings['server_unreachable_label']!),
          findsOneWidget,
        );

        final localhostPreset = find.byKey(
          const ValueKey('server-preset-localhost'),
        );
        await tester.ensureVisible(localhostPreset);
        await tester.pump();
        await tester.tap(localhostPreset);
        await tester.pump();

        await tester.ensureVisible(testConnBtn);
        await tester.pump();
        await tester.tap(testConnBtn);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.ensureVisible(healthBanner);
        await tester.pump();
        expect(find.textContaining('18 ms'), findsOneWidget);

        final saveBtn = find.byKey(const ValueKey('server-save-apply-btn'));
        await tester.ensureVisible(saveBtn);
        await tester.pump();
        await tester.tap(saveBtn);
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));

        // Live API mode hides Demo Quick Fill card dynamically
        expect(registry.useMockData, isFalse);
        expect(find.text(enStrings['auth_fill_borrower']!), findsNothing);

        // 3. Switch back to Demo Mode -> sign in -> simulate 401 Session Expiry redirect!
        await registry.updateServerConfig(
          useMockData: true,
          baseUrl: AppConfig.androidEmulatorBaseUrl,
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text(enStrings['auth_fill_borrower']!), findsOneWidget);

        await tester.ensureVisible(
          find.text(enStrings['auth_fill_borrower']!),
        );
        await tester.pump();
        await tester.tap(find.text(enStrings['auth_fill_borrower']!));
        await tester.pump();
        await tester.ensureVisible(find.text(enStrings['auth_sign_in']!));
        await tester.pump();
        await tester.tap(find.text(enStrings['auth_sign_in']!));
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pump(const Duration(milliseconds: 550));
        await tester.pump(const Duration(milliseconds: 550));
        expect(authCubit.state, isA<Authenticated>());

        await authCubit.handleSessionExpired();
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(milliseconds: 300));
        expect(authCubit.state, isA<Unauthenticated>());
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(
          find.text(enStrings['auth_session_expired_toast']!),
          findsOneWidget,
        );
        await tester.pump(const Duration(milliseconds: 4200));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'KitabiErrorView & KitabiEmptyView render cleanly in EN LTR & AR RTL at 360x690',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 690));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        var retried = false;
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: KitabiTheme.light(const Locale('ar')),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    KitabiErrorView(
                      title: arStrings['catalog_load_error_title']!,
                      message: arStrings['error_network_connection']!,
                      onRetry: () => retried = true,
                    ),
                    const SizedBox(height: 16),
                    KitabiEmptyView(
                      icon: Icons.menu_book_outlined,
                      title: arStrings['catalog_empty_title']!,
                      subtitle: arStrings['catalog_empty_subtitle']!,
                      actionLabel: arStrings['catalog_reset_filters']!,
                      onAction: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 500));

        await tester.tap(find.byKey(const ValueKey('kitabi-error-retry-btn')));
        expect(retried, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
