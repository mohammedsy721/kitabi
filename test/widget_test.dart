import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kitabi/core/config/app_config.dart';
import 'package:kitabi/core/localization/ar_strings.dart';
import 'package:kitabi/core/localization/en_strings.dart';
import 'package:kitabi/core/localization/locale_cubit.dart';
import 'package:kitabi/core/network/api_endpoints.dart';
import 'package:kitabi/core/network/api_exception.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/core/routing/app_router.dart';
import 'package:kitabi/core/theme/app_theme.dart';
import 'package:kitabi/core/widgets/kitabi_widgets.dart';
import 'package:kitabi/core/widgets/library_map_widgets.dart';
import 'package:kitabi/features/auth/data/models/user_model.dart';
import 'package:kitabi/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_state.dart';
import 'package:kitabi/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:kitabi/features/auth/presentation/widgets/otp_success_celebration.dart';
import 'package:kitabi/features/auth/presentation/widgets/paper_page_otp_field.dart';
import 'package:kitabi/features/onboarding/presentation/pages/onboarding_page.dart';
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

class _FakeHttpClientAdapter implements HttpClientAdapter {
  _FakeHttpClientAdapter(this.handler);

  final _AdapterHandler handler;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    MockDatabase.instance.reset();
  });

  group('Localization & LocaleCubit', () {
    test('enStrings and arStrings maintain 100% key parity and non-empty values',
        () {
      expect(
        enStrings.keys.toSet(),
        equals(arStrings.keys.toSet()),
      );
      for (final entry in enStrings.entries) {
        expect(entry.value.trim(), isNotEmpty, reason: 'Empty EN: ${entry.key}');
        expect(
          arStrings[entry.key]!.trim(),
          isNotEmpty,
          reason: 'Empty AR: ${entry.key}',
        );
      }
    });

    test('LocaleCubit persists and restores Arabic/English selection',
        () async {
      final cubit = LocaleCubit();
      await cubit.loadSavedLocale();
      expect(cubit.state.languageCode, equals('en'));
      expect(cubit.state.textDirection, equals(TextDirection.ltr));

      await cubit.toggleLocale();
      expect(cubit.state.languageCode, equals('ar'));
      expect(cubit.state.textDirection, equals(TextDirection.rtl));

      final restored = LocaleCubit();
      await restored.loadSavedLocale();
      expect(restored.state.languageCode, equals('ar'));
      expect(restored.state.isArabic, isTrue);

      await cubit.close();
      await restored.close();
    });

    test(
        'LocaleCubit uses device system language on first launch and prioritizes saved choice',
        () async {
      final arabicDeviceCubit = LocaleCubit(
        deviceLocalesProvider: () => const [Locale('ar', 'SY')],
      );
      expect(arabicDeviceCubit.state.languageCode, equals('ar'));
      await arabicDeviceCubit.loadSavedLocale();
      expect(arabicDeviceCubit.state.languageCode, equals('ar'));
      expect(arabicDeviceCubit.state.textDirection, equals(TextDirection.rtl));

      // Unsupported device locale falls back to default ('en')
      final frenchDeviceCubit = LocaleCubit(
        deviceLocalesProvider: () => const [Locale('fr', 'FR')],
      );
      await frenchDeviceCubit.loadSavedLocale();
      expect(frenchDeviceCubit.state.languageCode, equals('en'));

      // Explicit switch (e.g. from Profile settings) overrides device locale
      await arabicDeviceCubit.setLocale(const Locale('en'));
      final restartedArabicDevice = LocaleCubit(
        deviceLocalesProvider: () => const [Locale('ar', 'SY')],
      );
      await restartedArabicDevice.loadSavedLocale();
      expect(restartedArabicDevice.state.languageCode, equals('en'));

      await arabicDeviceCubit.close();
      await frenchDeviceCubit.close();
      await restartedArabicDevice.close();
    });
  });

  group('DioClient & Laravel ApiException', () {
    test(
        'injects Sanctum Bearer token, JSON headers, and live Accept-Language',
        () async {
      var activeLocale = 'en';
      final storage = _FakeSecureStorage();
      final dio = Dio(BaseOptions(baseUrl: AppConfig.baseUrl));
      final adapter = _FakeHttpClientAdapter(
        (options) => ResponseBody.fromString(
          jsonEncode(<String, dynamic>{'success': true, 'data': <dynamic>[]}),
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          },
        ),
      );
      dio.httpClientAdapter = adapter;

      final client = DioClient(
        localeProvider: () => activeLocale,
        secureStorage: storage,
        dio: dio,
      );

      await client.saveAuthToken('sanctum_test_token_123');
      await client.get<Map<String, dynamic>>(ApiEndpoints.books);

      expect(adapter.lastRequest?.headers['Accept'], equals('application/json'));
      expect(
        adapter.lastRequest?.headers['Accept-Language'],
        equals('en'),
      );
      expect(
        adapter.lastRequest?.headers['Authorization'],
        equals('Bearer sanctum_test_token_123'),
      );

      activeLocale = 'ar';
      await client.get<Map<String, dynamic>>(ApiEndpoints.categories);
      expect(
        adapter.lastRequest?.headers['Accept-Language'],
        equals('ar'),
      );
    });

    test('maps Laravel 422 validation errors and 401 unauthorized cleanly',
        () async {
      var unauthorizedCalled = false;
      final storage = _FakeSecureStorage();
      final dio = Dio(BaseOptions(baseUrl: AppConfig.baseUrl));
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) {
        if (options.path == ApiEndpoints.login) {
          return ResponseBody.fromString(
            jsonEncode(<String, dynamic>{
              'message': 'The given data was invalid.',
              'errors': <String, dynamic>{
                'phone': <String>['The phone field is required.'],
              },
            }),
            422,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>[Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString(
          jsonEncode(<String, dynamic>{}),
          401,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          },
        );
      });

      final client = DioClient(
        localeProvider: () => 'ar',
        secureStorage: storage,
        dio: dio,
        onUnauthorized: () => unauthorizedCalled = true,
      );

      await expectLater(
        () => client.post<dynamic>(ApiEndpoints.login),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.validation)
              .having((e) => e.statusCode, 'statusCode', 422)
              .having(
                (e) => e.firstFieldError('phone'),
                'phone error',
                'The phone field is required.',
              ),
        ),
      );

      await expectLater(
        () => client.get<dynamic>(ApiEndpoints.user),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.unauthorized)
              .having((e) => e.statusCode, 'statusCode', 401)
              .having(
                (e) => e.message,
                'localized AR message',
                arStrings['error_unauthorized'],
              ),
        ),
      );
      expect(unauthorizedCalled, isTrue);
    });
  });

  group('UserModel & Auth Repositories', () {
    test('UserModel serializes/deserializes and derives clean initials', () {
      final json = <String, dynamic>{
        'id': 7,
        'name': 'Ahmad Reader',
        'phone': '0911111111',
        'role': 'owner',
        'location': 'Damascus',
        'payment_info': 'Cash on Delivery',
        'avatar_url': null,
        'created_at': '2026-01-15T00:00:00.000',
      };

      final user = UserModel.fromJson(json);
      expect(user.id, equals(7));
      expect(user.role, equals(UserRole.owner));
      expect(user.isOwner, isTrue);
      expect(user.initials, equals('AR'));
      expect(user.toJson()['payment_info'], equals('Cash on Delivery'));

      final updated = user.copyWith(name: 'ليلى', role: UserRole.borrower);
      expect(updated.isBorrower, isTrue);
      expect(updated.initials, equals('لي'));
    });

    test('MockAuthRepository handles demo login, register, duplicate phone, profile edit & logout',
        () async {
      final storage = _FakeSecureStorage();
      final repo = MockAuthRepository(
        secureStorage: storage,
        localeProvider: () => 'en',
        simulatedDelay: Duration.zero,
      );

      // Demo Borrower login + session restore
      final borrower = await repo.login(
        phone: '0911111111',
        password: 'password123',
      );
      expect(borrower.role, equals(UserRole.borrower));
      final restored = await repo.getCurrentUser();
      expect(restored?.id, equals(borrower.id));

      // Profile edit
      final edited = await repo.updateProfile(
        name: 'Ahmad Updated',
        location: 'Damascus - Abu Rummaneh',
        paymentInfo: 'ShamCash',
      );
      expect(edited.name, equals('Ahmad Updated'));
      expect(edited.location, equals('Damascus - Abu Rummaneh'));
      expect(edited.paymentInfo, equals('ShamCash'));

      // Logout clears token
      await repo.logout();
      expect(await repo.getCurrentUser(), isNull);

      // Register new borrower & prevent duplicate phone
      final registered = await repo.register(
        name: 'Sami Reader',
        phone: '0933333333',
        password: 'password123',
        location: 'Aleppo',
        paymentInfo: 'Cash on Delivery',
      );
      expect(registered.role, equals(UserRole.borrower));

      await expectLater(
        () => repo.register(
          name: 'Duplicate',
          phone: '0933333333',
          password: 'password123',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 422)
              .having(
                (e) => e.message,
                'duplicate error',
                enStrings['error_phone_already_registered'],
              ),
        ),
      );
    });

    test('RemoteAuthRepository connects to Laravel Sanctum endpoints and manages token',
        () async {
      final storage = _FakeSecureStorage();
      final dio = Dio(BaseOptions(baseUrl: AppConfig.baseUrl));
      final pathsCalled = <String>[];

      dio.httpClientAdapter = _FakeHttpClientAdapter((options) {
        pathsCalled.add('${options.method} ${options.path}');
        final userPayload = <String, dynamic>{
          'id': 11,
          'name': 'Remote Reader',
          'phone': '0944444444',
          'role': 'borrower',
          'location': 'Homs',
          'payment_info': 'Cash',
          'created_at': '2026-02-01T00:00:00.000Z',
        };
        if (options.path == ApiEndpoints.login ||
            options.path == ApiEndpoints.register) {
          return ResponseBody.fromString(
            jsonEncode(<String, dynamic>{
              'token': 'laravel_sanctum_token_xyz',
              'user': userPayload,
            }),
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>[Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString(
          jsonEncode(<String, dynamic>{'data': userPayload}),
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          },
        );
      });

      final dioClient = DioClient(
        localeProvider: () => 'en',
        secureStorage: storage,
        dio: dio,
      );
      final remote = RemoteAuthRepository(dioClient: dioClient);

      final loggedIn = await remote.login(
        phone: '0944444444',
        password: 'password123',
      );
      expect(loggedIn.name, equals('Remote Reader'));
      expect(
        await dioClient.readAuthToken(),
        equals('laravel_sanctum_token_xyz'),
      );

      final fetched = await remote.getCurrentUser();
      expect(fetched?.id, equals(11));

      await remote.updateProfile(
        name: 'Remote Reader',
        location: 'Homs',
        paymentInfo: 'Wallet',
      );
      await remote.logout();
      expect(await dioClient.readAuthToken(), isNull);

      expect(
        pathsCalled,
        equals(<String>[
          'POST /login',
          'GET /user',
          'PUT /profile',
          'POST /logout',
        ]),
      );
    });
  });

  group('End-to-End Auth, Profile & Role Shell UI', () {
    testWidgets(
        'Splash -> Login -> Borrower Quick-Fill -> Profile Edit -> AR RTL -> Logout',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 690));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final storage = _FakeSecureStorage();
      final localeCubit = LocaleCubit();
      await localeCubit.loadSavedLocale();
      final authRepo = MockAuthRepository(
        secureStorage: storage,
        localeProvider: () => localeCubit.state.languageCode,
        simulatedDelay: const Duration(milliseconds: 50),
      );
      final authCubit = AuthCubit(
        authRepository: authRepo,
        localeProvider: () => localeCubit.state.languageCode,
      );

      await tester.pumpWidget(
        KitabiApp(
          localeCubit: localeCubit,
          authRepository: authRepo,
          authCubit: authCubit,
          booksRepository: MockBooksRepository(simulatedDelay: Duration.zero),
          favoritesRepository: MockFavoritesRepository(simulatedDelay: Duration.zero),
          ordersRepository: MockOrdersRepository(simulatedDelay: Duration.zero),
          notificationsRepository: MockNotificationsRepository(simulatedDelay: Duration.zero),
          reportsRepository: MockReportsRepository(simulatedDelay: Duration.zero),
        ),
      );
      await tester.pump();

      // Onboarding screen renders Slide 1 without numeric counter (1 / 3 removed)
      expect(find.byType(OnboardingPage), findsOneWidget);
      expect(find.text(enStrings['app_name_dual']!), findsOneWidget);
      expect(find.text(enStrings['onboarding_slide_1_title']!), findsOneWidget);
      expect(find.text('1 / 3'), findsNothing);
      expect(find.byKey(const ValueKey('onboarding-image-0')), findsOneWidget);

      // Step through all 3 onboarding slides with 3D book-page turns -> Get Started -> /login
      await tester.tap(find.byKey(const ValueKey('onboarding-next-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 620));
      expect(find.text(enStrings['onboarding_slide_2_title']!), findsOneWidget);
      expect(find.text('2 / 3'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('onboarding-next-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 620));
      expect(find.text(enStrings['onboarding_slide_3_title']!), findsOneWidget);
      expect(
        find.byKey(const ValueKey('onboarding-register-btn')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('onboarding-start-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 480));

      // Routed to /login after completing onboarding
      expect(find.text(enStrings['auth_login_welcome']!), findsOneWidget);
      expect(find.byType(LanguageToggleButton), findsNothing);

      // Enter credentials into real phone/password fields (no Demo Quick Fill pills)
      expect(find.text(enStrings['auth_fill_borrower']!), findsNothing);
      final phoneField = find
          .widgetWithText(KitabiTextField, enStrings['auth_phone_label']!)
          .first;
      await tester.ensureVisible(phoneField);
      await tester.enterText(phoneField, '0911111111');
      final passField = find
          .widgetWithText(KitabiTextField, enStrings['auth_password_label']!)
          .first;
      await tester.ensureVisible(passField);
      await tester.enterText(passField, 'password123');
      await tester.pump();

      final signInButton = find.text(enStrings['auth_sign_in']!);
      await tester.ensureVisible(signInButton);
      await tester.tap(signInButton);
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 500));

      // Borrower 4-tab shell visible
      expect(authCubit.state, isA<Authenticated>());
      expect(find.text(enStrings['nav_library']!), findsOneWidget);
      expect(find.text(enStrings['nav_orders']!), findsOneWidget);
      expect(find.text(enStrings['nav_favorites']!), findsOneWidget);
      expect(find.text(enStrings['nav_profile']!), findsOneWidget);

      // Switch to Profile tab
      await tester.tap(find.text(enStrings['nav_profile']!));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(find.text(enStrings['profile_title']!), findsOneWidget);
      expect(find.text(enStrings['role_borrower']!), findsOneWidget);
      expect(find.text('0911111111'), findsOneWidget);
      // Customer profile hides Delivery & Payment details (entered inside order)
      expect(find.text(enStrings['profile_section_details']!), findsNothing);
      expect(find.text(enStrings['auth_location_label']!), findsNothing);
      expect(find.text(enStrings['auth_payment_label']!), findsNothing);

      // Open Edit Profile Sheet and verify Customer only edits Name (no location/payment)
      final editBtn = find.text(enStrings['profile_edit_btn']!);
      await tester.ensureVisible(editBtn);
      await tester.pump();
      await tester.tap(editBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(find.text(enStrings['profile_edit_sheet_title']!), findsOneWidget);
      expect(
        find.byKey(const ValueKey('edit-profile-location-field')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('profile-payment-cod')), findsNothing);

      final nameField = find.byKey(const ValueKey('edit-profile-name-field'));
      await tester.enterText(nameField, 'Ahmad Al-Qari');

      final saveBtn = find.text(enStrings['common_save']!);
      await tester.ensureVisible(saveBtn);
      await tester.pump();
      await tester.tap(saveBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump();

      expect(find.text('Ahmad Al-Qari'), findsOneWidget);
      expect(find.text(enStrings['profile_edit_sheet_title']!), findsNothing);

      // Toggle AR/EN live & verify RTL across Profile & Bottom Navigation Bar
      final langToggle = find.byType(LanguageToggleButton).first;
      await tester.ensureVisible(langToggle);
      await tester.pump();
      await tester.tap(langToggle);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text(arStrings['profile_title']!), findsOneWidget);
      expect(find.text(arStrings['nav_library']!), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(Scaffold).first)),
        equals(TextDirection.rtl),
      );

      // Trigger Logout confirmation dialog and sign out
      final logoutBtn = find.text(arStrings['profile_logout_btn']!);
      await tester.ensureVisible(logoutBtn);
      await tester.pump();
      await tester.tap(logoutBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        find.text(arStrings['profile_logout_confirm_title']!),
        findsOneWidget,
      );

      await tester.tap(find.text(arStrings['profile_logout_confirm_action']!));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(authCubit.state, isA<Unauthenticated>());
      expect(find.text(arStrings['auth_login_welcome']!), findsOneWidget);

      await authCubit.close();
      await localeCubit.close();
    });

    testWidgets(
        'Splash restores session to Owner Shell and displays Owner tabs',
        (tester) async {
      final storage = _FakeSecureStorage();
      await storage.write(
        key: AppConfig.secureTokenKey,
        value: 'mock_sanctum_token_2',
      );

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

      await tester.pumpWidget(
        KitabiApp(
          localeCubit: localeCubit,
          authRepository: authRepo,
          authCubit: authCubit,
          booksRepository: MockBooksRepository(simulatedDelay: Duration.zero),
          favoritesRepository: MockFavoritesRepository(simulatedDelay: Duration.zero),
          ordersRepository: MockOrdersRepository(simulatedDelay: Duration.zero),
          notificationsRepository: MockNotificationsRepository(simulatedDelay: Duration.zero),
          reportsRepository: MockReportsRepository(simulatedDelay: Duration.zero),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Onboarding MUST stay on screen and NOT auto-jump away even with a saved token!
      expect(find.byType(OnboardingPage), findsOneWidget);

      // Tapping Skip completes onboarding and restores the saved Owner session into /home
      await tester.tap(find.byKey(const ValueKey('onboarding-skip-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 500));
      // Allow MockBooksRepository (400ms) + BookCard flutter_animate timers to settle.
      await tester.pump(const Duration(milliseconds: 500));

      // Restored straight into /home with Library Owner tabs & BooksCatalogScreen
      expect(find.text(enStrings['nav_inventory']!), findsOneWidget);
      expect(find.text(enStrings['nav_orders']!), findsOneWidget);
      expect(find.text(enStrings['nav_reports']!), findsOneWidget);
      expect(find.text(enStrings['nav_profile']!), findsOneWidget);
      expect(find.text(enStrings['catalog_owner_subtitle']!), findsOneWidget);
      expect(find.text(enStrings['catalog_add_book']!), findsOneWidget);

      // Verify Owner role badge on ProfileScreen
      await tester.tap(find.text(enStrings['nav_profile']!));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.text(enStrings['role_owner']!), findsOneWidget);

      await authCubit.close();
      await localeCubit.close();
    });

    testWidgets('Register screen validates fields and registers new Borrower',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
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

      final refreshStream = GoRouterRefreshStream(authCubit.stream);
      addTearDown(refreshStream.dispose);
      final router = AppRouter.createRouter(
        authCubit: authCubit,
        refreshListenable: refreshStream,
        initialLocation: AppRoutes.login,
      );

      await tester.pumpWidget(
        KitabiApp(
          localeCubit: localeCubit,
          authRepository: authRepo,
          authCubit: authCubit,
          booksRepository: MockBooksRepository(simulatedDelay: Duration.zero),
          favoritesRepository: MockFavoritesRepository(simulatedDelay: Duration.zero),
          ordersRepository: MockOrdersRepository(simulatedDelay: Duration.zero),
          notificationsRepository: MockNotificationsRepository(simulatedDelay: Duration.zero),
          reportsRepository: MockReportsRepository(simulatedDelay: Duration.zero),
          router: router,
        ),
      );
      await tester.pump(const Duration(milliseconds: 750));

      // Navigate to Register screen
      final registerCta = find.text(enStrings['auth_create_borrower_cta']!);
      await tester.ensureVisible(registerCta);
      await tester.pump();
      await tester.tap(registerCta);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 750));

      expect(find.text(enStrings['auth_register_title']!), findsOneWidget);
      expect(find.byType(LanguageToggleButton), findsNothing);
      // Borrower role shows only 4 fields (no location or payment field).
      expect(
        find.widgetWithText(KitabiTextField, enStrings['auth_location_label']!),
        findsNothing,
      );
      expect(
        find.widgetWithText(KitabiTextField, enStrings['auth_payment_label']!),
        findsNothing,
      );

      // Fill borrower registration form (4 fields only) & verify hint matches label
      Future<void> fill(String keyName, String expectedLabel, String text) async {
        final field = find.byKey(ValueKey(keyName));
        final widget = tester.widget<KitabiTextField>(field);
        expect(widget.labelText, equals(expectedLabel));
        expect(widget.hintText, equals(expectedLabel));
        await tester.ensureVisible(field);
        await tester.pump();
        await tester.enterText(field, text);
        await tester.pump();
      }

      await fill(
        'register-name-field',
        enStrings['auth_full_name_label']!,
        'Nour Al-Huda',
      );
      await fill(
        'register-phone-field',
        enStrings['auth_phone_label']!,
        '0955555555',
      );
      await fill(
        'register-password-field',
        enStrings['auth_password_label']!,
        'secret123',
      );
      await fill(
        'register-confirm-password-field',
        enStrings['auth_confirm_password_label']!,
        'secret123',
      );

      final createBtn = find.byKey(const ValueKey('register-send-otp-btn'));
      await tester.ensureVisible(createBtn);
      await tester.pump();
      await tester.tap(createBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      // Step 2: Paper-page OTP verification screen appears — NEVER displays OTP in UI!
      expect(find.text(enStrings['auth_register_otp_title']!), findsOneWidget);
      expect(find.byType(PaperPageOtpField), findsOneWidget);
      expect(find.byKey(const ValueKey('register-demo-otp-hint')), findsNothing);
      expect(find.textContaining(MockAuthRepository.demoOtpCode), findsNothing);

      // Invalid OTP shows localized error
      final registerOtpField = find.byKey(const ValueKey('register-otp-field'));
      await tester.enterText(registerOtpField, '000000');
      await tester.pump();
      final verifyRegisterOtpBtn = find.byKey(
        const ValueKey('register-verify-otp-btn'),
      );
      await tester.ensureVisible(verifyRegisterOtpBtn);
      await tester.tap(verifyRegisterOtpBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text(enStrings['auth_error_otp_invalid']!), findsOneWidget);

      // Valid OTP triggers the book-seal celebration animation, then routes to Login
      await tester.enterText(registerOtpField, MockAuthRepository.demoOtpCode);
      await tester.pump();
      await tester.ensureVisible(verifyRegisterOtpBtn);
      await tester.tap(verifyRegisterOtpBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byType(OtpSuccessCelebration), findsOneWidget);
      expect(find.text(enStrings['auth_otp_verified_title']!), findsOneWidget);

      // Wait for celebration (1100ms + 220ms hold) & book-page pop transition
      await tester.pump(const Duration(milliseconds: 1150));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 500));

      // User lands on LoginScreen (not auto-authenticated) with confirmation banner
      expect(authCubit.state, isNot(isA<Authenticated>()));
      expect(find.text(enStrings['auth_login_welcome']!), findsOneWidget);
      expect(
        find.byKey(const ValueKey('login-register-success-banner')),
        findsOneWidget,
      );
      expect(
        find.text(enStrings['auth_register_otp_success_login']!),
        findsWidgets,
      );

      // Dismiss SnackBar before signing in on 360x640
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
          .removeCurrentSnackBar();
      await tester.pump();

      // Phone is pre-filled; enter password & sign in as the newly verified Borrower
      final loginPassField = find
          .widgetWithText(KitabiTextField, enStrings['auth_password_label']!)
          .first;
      await tester.ensureVisible(loginPassField);
      await tester.enterText(loginPassField, 'secret123');
      final signInBtn = find.widgetWithText(
        KitabiAnimatedButton,
        enStrings['auth_sign_in']!,
      );
      await tester.ensureVisible(signInBtn);
      await tester.tap(signInBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));

      expect(authCubit.state, isA<Authenticated>());
      expect(authCubit.currentUser?.role, equals(UserRole.borrower));
      expect(authCubit.currentUser?.phone, equals('0955555555'));
      expect(find.text(enStrings['nav_library']!), findsOneWidget);

      await authCubit.close();
      await localeCubit.close();
    });

    testWidgets(
        'Register screen is strictly Customer-only (no Owner signup) and the single Library Owner edits plain-text library address without map or Sham Cash upload',
        (tester) async {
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

      final refreshStream = GoRouterRefreshStream(authCubit.stream);
      addTearDown(refreshStream.dispose);
      final router = AppRouter.createRouter(
        authCubit: authCubit,
        refreshListenable: refreshStream,
        initialLocation: AppRoutes.register,
      );

      await tester.pumpWidget(
        KitabiApp(
          localeCubit: localeCubit,
          authRepository: authRepo,
          authCubit: authCubit,
          booksRepository: MockBooksRepository(simulatedDelay: Duration.zero),
          favoritesRepository: MockFavoritesRepository(simulatedDelay: Duration.zero),
          ordersRepository: MockOrdersRepository(simulatedDelay: Duration.zero),
          notificationsRepository: MockNotificationsRepository(simulatedDelay: Duration.zero),
          reportsRepository: MockReportsRepository(simulatedDelay: Duration.zero),
          walletRepository: MockWalletRepository(simulatedDelay: Duration.zero),
          router: router,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Registration is Customer-only: no role selector and no Owner library fields.
      expect(find.byKey(const ValueKey('register-role-owner')), findsNothing);
      expect(find.byKey(const ValueKey('register-role-borrower')), findsNothing);
      expect(
        find.widgetWithText(
          KitabiTextField,
          enStrings['auth_library_name_label']!,
        ),
        findsNothing,
      );
      expect(
        find.widgetWithText(
          KitabiTextField,
          enStrings['auth_library_address_optional_label']!,
        ),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('register-pick-map-btn')), findsNothing);
      expect(find.byType(LibraryMapPreviewCard), findsNothing);

      // Single Library Owner signs in and sees Wallet Requests icon beside Notifications.
      authCubit.login(phone: '0922222222', password: 'password123');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));

      expect(authCubit.state, isA<Authenticated>());
      expect(authCubit.currentUser?.role, equals(UserRole.owner));
      expect(find.text(enStrings['nav_inventory']!), findsOneWidget);
      expect(
        find.byKey(const ValueKey('owner-catalog-wallet-btn')),
        findsOneWidget,
      );

      // Open Owner Profile -> NO map picker, NO map preview, NO Sham Cash upload!
      await tester.tap(find.text(enStrings['nav_profile']!));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));

      expect(
        find.byKey(const ValueKey('owner-profile-wallet-btn')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('profile-owner-wallet-card')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('profile-pick-map-btn')), findsNothing);
      expect(find.byType(LibraryMapPreviewCard), findsNothing);
      expect(
        find.byKey(const ValueKey('profile-pick-shamcash-btn')),
        findsNothing,
      );

      // Owner edits library address cleanly as plain text in EditProfileSheet
      final editBtn = find.text(enStrings['profile_edit_btn']!);
      await tester.ensureVisible(editBtn);
      await tester.pump();
      await tester.tap(editBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(
        find.byKey(const ValueKey('edit-profile-pick-shamcash-btn')),
        findsNothing,
      );
      expect(find.byType(LibraryMapPreviewCard), findsNothing);

      final locationField = find.byKey(
        const ValueKey('edit-profile-location-field'),
      );
      expect(locationField, findsOneWidget);
      await tester.enterText(locationField, 'Aleppo - Al-Jamiliyah');

      final saveBtn = find.text(enStrings['common_save']!);
      await tester.ensureVisible(saveBtn);
      await tester.pump();
      await tester.tap(saveBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 450));

      expect(authCubit.currentUser?.location, equals('Aleppo - Al-Jamiliyah'));
      expect(find.text('Aleppo - Al-Jamiliyah'), findsOneWidget);

      await authCubit.close();
      await localeCubit.close();
    });

    testWidgets(
      'Arabic RTL Onboarding renders all 3 illustrated slides cleanly at 360x690 and Skip opens Login',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 690));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final storage = _FakeSecureStorage();
        final localeCubit = LocaleCubit();
        await localeCubit.setLocale(const Locale('ar'));
        final authRepo = MockAuthRepository(
          secureStorage: storage,
          localeProvider: () => localeCubit.state.languageCode,
          simulatedDelay: Duration.zero,
        );
        final authCubit = AuthCubit(
          authRepository: authRepo,
          localeProvider: () => localeCubit.state.languageCode,
        );
        addTearDown(() async {
          await authCubit.close();
          await localeCubit.close();
        });

        await tester.pumpWidget(
          KitabiApp(
            localeCubit: localeCubit,
            authRepository: authRepo,
            authCubit: authCubit,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(OnboardingPage), findsOneWidget);
        expect(find.text(arStrings['onboarding_slide_1_title']!), findsOneWidget);
        expect(find.byKey(const ValueKey('onboarding-skip-btn')), findsOneWidget);

        // Tap Skip -> navigates straight to Arabic Login screen
        await tester.tap(find.byKey(const ValueKey('onboarding-skip-btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(find.text(arStrings['auth_login_welcome']!), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'RemoteAuthRepository hits Laravel /forgot-password, /verify-otp, and /reset-password endpoints with expected JSON payloads',
      () async {
        final storage = _FakeSecureStorage();
        final dio = Dio(BaseOptions(baseUrl: AppConfig.baseUrl));
        final calls = <Map<String, dynamic>>[];

        dio.httpClientAdapter = _FakeHttpClientAdapter((options) {
          calls.add(<String, dynamic>{
            'method': options.method,
            'path': options.path,
            'data': options.data,
          });
          if (options.path == ApiEndpoints.forgotPassword) {
            return ResponseBody.fromString(
              jsonEncode(<String, dynamic>{
                'message': 'OTP sent',
                'data': <String, dynamic>{
                  'expires_in': 300,
                  'resend_after': 60,
                },
              }),
              200,
              headers: <String, List<String>>{
                Headers.contentTypeHeader: <String>[Headers.jsonContentType],
              },
            );
          }
          if (options.path == ApiEndpoints.verifyOtp) {
            return ResponseBody.fromString(
              jsonEncode(<String, dynamic>{
                'message': 'OTP verified',
                'data': <String, dynamic>{'reset_token': 'laravel_reset_tok_99'},
              }),
              200,
              headers: <String, List<String>>{
                Headers.contentTypeHeader: <String>[Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode(<String, dynamic>{'message': 'Password reset ok'}),
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>[Headers.jsonContentType],
            },
          );
        });

        final dioClient = DioClient(
          localeProvider: () => 'ar',
          secureStorage: storage,
          dio: dio,
        );
        final remote = RemoteAuthRepository(dioClient: dioClient);

        final otpReq = await remote.requestPasswordResetOtp(
          phone: '0911111111',
        );
        expect(otpReq.expiresInSeconds, equals(300));
        expect(otpReq.resendAfterSeconds, equals(60));
        expect(calls.last['path'], equals(ApiEndpoints.forgotPassword));
        expect(calls.last['data'], equals(<String, dynamic>{'phone': '0911111111'}));

        final otpVerify = await remote.verifyPasswordResetOtp(
          phone: '0911111111',
          otp: '654321',
        );
        expect(otpVerify.resetToken, equals('laravel_reset_tok_99'));
        expect(calls.last['path'], equals(ApiEndpoints.verifyOtp));
        expect(
          calls.last['data'],
          equals(<String, dynamic>{'phone': '0911111111', 'otp': '654321'}),
        );

        await remote.resetPassword(
          phone: '0911111111',
          otp: '654321',
          newPassword: 'newStrongPassword',
          resetToken: otpVerify.resetToken,
        );
        expect(calls.last['path'], equals(ApiEndpoints.resetPassword));
        expect(
          calls.last['data'],
          equals(<String, dynamic>{
            'phone': '0911111111',
            'otp': '654321',
            'reset_token': 'laravel_reset_tok_99',
            'password': 'newStrongPassword',
            'password_confirmation': 'newStrongPassword',
          }),
        );
      },
    );

    testWidgets(
      'Arabic RTL Forgot Password -> 6-digit OTP verification -> Reset Password -> Login works cleanly at 360x690',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 690));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final storage = _FakeSecureStorage();
        final localeCubit = LocaleCubit();
        await localeCubit.setLocale(const Locale('ar'));
        final authRepo = MockAuthRepository(
          secureStorage: storage,
          localeProvider: () => localeCubit.state.languageCode,
          simulatedDelay: Duration.zero,
        );
        final authCubit = AuthCubit(
          authRepository: authRepo,
          localeProvider: () => localeCubit.state.languageCode,
        );
        addTearDown(() async {
          await authCubit.close();
          await localeCubit.close();
        });

        await tester.pumpWidget(
          KitabiApp(
            localeCubit: localeCubit,
            authRepository: authRepo,
            authCubit: authCubit,
            booksRepository: MockBooksRepository(simulatedDelay: Duration.zero),
            favoritesRepository: MockFavoritesRepository(simulatedDelay: Duration.zero),
            ordersRepository: MockOrdersRepository(simulatedDelay: Duration.zero),
            notificationsRepository: MockNotificationsRepository(simulatedDelay: Duration.zero),
            reportsRepository: MockReportsRepository(simulatedDelay: Duration.zero),
            initialLocation: AppRoutes.login,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Tap "نسيت كلمة المرور؟" on LoginScreen
        final forgotBtn = find.byKey(const ValueKey('login-forgot-password-btn'));
        await tester.ensureVisible(forgotBtn);
        await tester.tap(forgotBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(ForgotPasswordScreen), findsOneWidget);
        expect(find.text(arStrings['auth_forgot_title']!), findsOneWidget);

        // Step 1: Unregistered phone surfaces localized 422 error
        final phoneField = find.byKey(const ValueKey('forgot-phone-field'));
        await tester.enterText(phoneField, '0999888777');
        await tester.tap(find.byKey(const ValueKey('forgot-send-otp-btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text(arStrings['auth_error_phone_not_found']!), findsOneWidget);

        // Step 1: Registered phone advances to Step 2 (OTP verification)
        await tester.enterText(phoneField, '0911111111');
        await tester.tap(find.byKey(const ValueKey('forgot-send-otp-btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text(arStrings['auth_otp_title']!), findsOneWidget);
        expect(find.byType(PaperPageOtpField), findsOneWidget);
        expect(find.byKey(const ValueKey('forgot-demo-otp-hint')), findsNothing);
        expect(find.textContaining(MockAuthRepository.demoOtpCode), findsNothing);

        // Step 2: Invalid OTP surfaces localized error
        final otpField = find.byKey(const ValueKey('forgot-otp-field'));
        await tester.enterText(otpField, '000000');
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('forgot-verify-otp-btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(arStrings['auth_error_otp_invalid']!), findsOneWidget);

        // Step 2: Valid OTP (123456) plays celebration animation then advances to Step 3
        await tester.enterText(otpField, MockAuthRepository.demoOtpCode);
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('forgot-verify-otp-btn')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.byType(OtpSuccessCelebration), findsOneWidget);
        expect(find.text(arStrings['auth_otp_verified_title']!), findsOneWidget);

        // Wait for celebration (1100ms + 220ms hold) & step switch animation
        await tester.pump(const Duration(milliseconds: 1150));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pump(const Duration(milliseconds: 350));

        expect(find.text(arStrings['auth_reset_title']!), findsOneWidget);

        // Step 3: Set matching new password & save -> returns to Login with phone pre-filled
        final newPassField = find.byKey(
          const ValueKey('forgot-new-password-field'),
        );
        final confirmPassField = find.byKey(
          const ValueKey('forgot-confirm-password-field'),
        );
        await tester.enterText(newPassField, 'newSecret123');
        await tester.enterText(confirmPassField, 'newSecret123');
        await tester.pump();

        final submitResetBtn = find.byKey(
          const ValueKey('forgot-reset-submit-btn'),
        );
        await tester.ensureVisible(submitResetBtn);
        await tester.tap(submitResetBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.text(arStrings['auth_login_welcome']!), findsOneWidget);
        expect(find.text(arStrings['auth_reset_success_toast']!), findsWidgets);

        // Dismiss success SnackBar before tapping Sign In on 360x690
        ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
            .removeCurrentSnackBar();
        await tester.pump();

        // Sign in immediately with the brand-new password!
        final loginPasswordField = find
            .widgetWithText(KitabiTextField, arStrings['auth_password_label']!)
            .first;
        await tester.ensureVisible(loginPasswordField);
        await tester.enterText(loginPasswordField, 'newSecret123');
        final signInBtn = find.widgetWithText(
          KitabiAnimatedButton,
          arStrings['auth_sign_in']!,
        );
        await tester.ensureVisible(signInBtn);
        await tester.tap(signInBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(authCubit.state, isA<Authenticated>());
        expect(authCubit.currentUser?.phone, equals('0911111111'));
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'RemoteAuthRepository hits Laravel /register/send-otp and /register/verify-otp without auto-saving token',
      () async {
        final storage = _FakeSecureStorage();
        final dio = Dio(BaseOptions(baseUrl: AppConfig.baseUrl));
        final calls = <Map<String, dynamic>>[];

        dio.httpClientAdapter = _FakeHttpClientAdapter((options) {
          calls.add(<String, dynamic>{
            'method': options.method,
            'path': options.path,
            'data': options.data,
          });
          if (options.path == ApiEndpoints.registerSendOtp) {
            return ResponseBody.fromString(
              jsonEncode(<String, dynamic>{
                'message': 'Registration OTP sent',
                'data': <String, dynamic>{
                  'expires_in': 300,
                  'resend_after': 60,
                },
              }),
              200,
              headers: <String, List<String>>{
                Headers.contentTypeHeader: <String>[Headers.jsonContentType],
              },
            );
          }
          return ResponseBody.fromString(
            jsonEncode(<String, dynamic>{
              'message': 'Account created and verified',
              'data': <String, dynamic>{
                'user': <String, dynamic>{
                  'id': 42,
                  'name': 'Salma Hasan',
                  'phone': '0988776655',
                  'role': 'borrower',
                  'created_at': '2026-12-23T00:00:00Z',
                },
              },
            }),
            201,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>[Headers.jsonContentType],
            },
          );
        });

        final dioClient = DioClient(
          localeProvider: () => 'ar',
          secureStorage: storage,
          dio: dio,
        );
        final remote = RemoteAuthRepository(dioClient: dioClient);

        final sendResult = await remote.requestRegistrationOtp(
          name: 'Salma Hasan',
          phone: '0988776655',
          password: 'password123',
        );
        expect(sendResult.expiresInSeconds, equals(300));
        expect(calls.last['path'], equals(ApiEndpoints.registerSendOtp));
        expect(
          calls.last['data'],
          equals(<String, dynamic>{
            'name': 'Salma Hasan',
            'phone': '0988776655',
            'password': 'password123',
            'password_confirmation': 'password123',
            'role': 'borrower',
          }),
        );

        final createdUser = await remote.verifyRegistrationOtp(
          name: 'Salma Hasan',
          phone: '0988776655',
          password: 'password123',
          otp: '123456',
        );
        expect(createdUser.id, equals(42));
        expect(createdUser.role, equals(UserRole.borrower));
        expect(calls.last['path'], equals(ApiEndpoints.registerVerifyOtp));
        expect(
          calls.last['data'],
          equals(<String, dynamic>{
            'name': 'Salma Hasan',
            'phone': '0988776655',
            'password': 'password123',
            'password_confirmation': 'password123',
            'role': 'borrower',
            'otp': '123456',
          }),
        );
        // Must NOT auto-save auth token so the user proceeds to LoginScreen
        expect(await dioClient.readAuthToken(), isNull);
      },
    );

    testWidgets(
      'PaperPageOtpField renders folded paper pages cleanly in RTL and LTR across states',
      (tester) async {
        final controller = TextEditingController(text: '123');
        final focusNode = FocusNode();
        addTearDown(() {
          controller.dispose();
          focusNode.dispose();
        });

        for (final direction in <TextDirection>[
          TextDirection.rtl,
          TextDirection.ltr,
        ]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: KitabiTheme.light(
                direction == TextDirection.rtl
                    ? const Locale('ar')
                    : const Locale('en'),
              ),
              home: Directionality(
                textDirection: direction,
                child: Scaffold(
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: PaperPageOtpField(
                        fieldKey: const ValueKey('test-paper-otp'),
                        controller: controller,
                        focusNode: focusNode,
                        enabled: true,
                        hasError: false,
                        isVerified: direction == TextDirection.ltr,
                        onChanged: (_) {},
                        onSubmitted: (_) {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 350));

          expect(find.byType(PaperPageOtpField), findsOneWidget);
          expect(find.text('1'), findsOneWidget);
          expect(find.text('2'), findsOneWidget);
          expect(find.text('3'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );

    test('All AR & EN field hints match field names with zero example prefixes', () {
      expect(arStrings['auth_library_address_hint'], equals('عنوان المكتبة'));
      expect(enStrings['auth_library_address_hint'], equals('Library Address'));

      for (final entry in arStrings.entries) {
        if (entry.key.endsWith('_hint')) {
          expect(
            entry.value.contains('مثال'),
            isFalse,
            reason: 'AR hint ${entry.key} must not contain مثال: ${entry.value}',
          );
        }
      }
      for (final entry in enStrings.entries) {
        if (entry.key.endsWith('_hint')) {
          expect(
            entry.value.toLowerCase().contains('e.g.'),
            isFalse,
            reason: 'EN hint ${entry.key} must not contain e.g.: ${entry.value}',
          );
        }
      }
    });

    test('Hardened OTP security: HTTP 429 maps to tooManyRequests and OTP lockout + mandatory reset_token are enforced', () async {
      final storage = _FakeSecureStorage();
      final dio = Dio(BaseOptions(baseUrl: AppConfig.baseUrl));
      dio.httpClientAdapter = _FakeHttpClientAdapter((options) {
        return ResponseBody.fromString(
          jsonEncode(<String, dynamic>{
            'message': 'تم تعليق التحقق مؤقتاً بعد عدة محاولات خاطئة.',
          }),
          429,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          },
        );
      });

      final dioClient = DioClient(
        localeProvider: () => 'ar',
        secureStorage: storage,
        dio: dio,
      );
      addTearDown(dioClient.dispose);

      final remote = RemoteAuthRepository(dioClient: dioClient);
      await expectLater(
        () => remote.requestPasswordResetOtp(phone: '0911111111'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 429)
              .having((e) => e.type, 'type', ApiErrorType.tooManyRequests)
              .having(
                (e) => e.message,
                'server Arabic message',
                'تم تعليق التحقق مؤقتاً بعد عدة محاولات خاطئة.',
              ),
        ),
      );

      // Default localized fallback when 429 has no message body
      final fallback429 = ApiException.fromHttpStatus(
        statusCode: 429,
        languageCode: 'ar',
      );
      expect(fallback429.type, equals(ApiErrorType.tooManyRequests));
      expect(fallback429.message, equals(arStrings['error_too_many_requests']));

      // Brute-force lockout after 5 wrong OTP attempts & mandatory reset_token
      final mockRepo = MockAuthRepository(
        secureStorage: _FakeSecureStorage(),
        localeProvider: () => 'ar',
        simulatedDelay: Duration.zero,
      );
      await mockRepo.requestPasswordResetOtp(phone: '0911111111');

      // Trying resetPassword without resetToken MUST fail
      await expectLater(
        () => mockRepo.resetPassword(
          phone: '0911111111',
          otp: MockAuthRepository.demoOtpCode,
          newPassword: 'newPassword123',
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 422)),
      );

      // 4 invalid tries return 422, 5th invalid try locks with 429
      for (var attempt = 1; attempt <= 4; attempt++) {
        await expectLater(
          () => mockRepo.verifyPasswordResetOtp(
            phone: '0911111111',
            otp: '000000',
          ),
          throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 422)),
        );
      }
      await expectLater(
        () => mockRepo.verifyPasswordResetOtp(
          phone: '0911111111',
          otp: '000000',
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 429)
              .having((e) => e.type, 'type', ApiErrorType.tooManyRequests),
        ),
      );
      // Even the correct code is rejected once locked
      await expectLater(
        () => mockRepo.verifyPasswordResetOtp(
          phone: '0911111111',
          otp: MockAuthRepository.demoOtpCode,
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 429)),
      );
    });
  });
}
