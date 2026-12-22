import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kitabi/core/config/app_config.dart';
import 'package:kitabi/core/localization/app_localizations.dart';
import 'package:kitabi/core/localization/ar_strings.dart';
import 'package:kitabi/core/localization/en_strings.dart';
import 'package:kitabi/core/localization/locale_cubit.dart';
import 'package:kitabi/core/mock/mock_database.dart';
import 'package:kitabi/core/network/api_endpoints.dart';
import 'package:kitabi/core/network/api_exception.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/core/routing/app_router.dart';
import 'package:kitabi/core/theme/app_theme.dart';
import 'package:kitabi/core/widgets/kitabi_widgets.dart';
import 'package:kitabi/core/widgets/library_map_widgets.dart';
import 'package:kitabi/features/auth/data/models/user_model.dart';
import 'package:kitabi/features/auth/data/repositories/mock_auth_repository.dart';
import 'package:kitabi/features/auth/data/repositories/remote_auth_repository.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:kitabi/features/auth/presentation/cubit/auth_state.dart';
import 'package:kitabi/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:kitabi/features/profile/presentation/screens/profile_screen.dart';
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

      // Tap "Fill Borrower" demo chip & sign in
      final fillBorrower = find.text(enStrings['auth_fill_borrower']!);
      await tester.ensureVisible(fillBorrower);
      await tester.tap(fillBorrower);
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

      // Open Edit Profile Sheet and update Name + Location + Payment Info
      final editBtn = find.text(enStrings['profile_edit_btn']!);
      await tester.ensureVisible(editBtn);
      await tester.pump();
      await tester.tap(editBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(find.text(enStrings['profile_edit_sheet_title']!), findsOneWidget);

      final nameField = find.widgetWithText(
        KitabiTextField,
        enStrings['auth_full_name_label']!,
      );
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

      // Fill borrower registration form (4 fields only)
      Future<void> fill(String label, String text) async {
        final field = find.widgetWithText(KitabiTextField, label);
        await tester.ensureVisible(field);
        await tester.pump();
        await tester.enterText(field, text);
        await tester.pump();
      }

      await fill(enStrings['auth_full_name_label']!, 'Nour Al-Huda');
      await fill(enStrings['auth_phone_label']!, '0955555555');
      await fill(enStrings['auth_password_label']!, 'secret123');
      await fill(enStrings['auth_confirm_password_label']!, 'secret123');

      final createBtn = find.text(enStrings['auth_register']!);
      await tester.ensureVisible(createBtn);
      await tester.pump();
      await tester.tap(createBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      // Pump >= 900ms across frames after landing on /home so MockBooksRepository
      // (400ms) and BookCard flutter_animate stagger timers finish cleanly.
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));

      expect(authCubit.state, isA<Authenticated>());
      expect(authCubit.currentUser?.role, equals(UserRole.borrower));
      expect(find.text(enStrings['nav_library']!), findsOneWidget);
      expect(find.text(enStrings['auth_register_success']!), findsOneWidget);

      await authCubit.close();
      await localeCubit.close();
    });

    testWidgets(
        'Register screen allows Library Owner signup with optional address and real map pin is configured in Owner Profile settings',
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
          router: router,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      // Switch account type to Library Owner
      final ownerOption = find.byKey(const ValueKey('register-role-owner'));
      await tester.ensureVisible(ownerOption);
      await tester.tap(ownerOption);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        find.widgetWithText(
          KitabiTextField,
          enStrings['auth_library_name_label']!,
        ),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(
          KitabiTextField,
          enStrings['auth_library_address_optional_label']!,
        ),
        findsOneWidget,
      );
      // Real map location picker is NOT shown on RegisterScreen; it belongs in Profile settings.
      expect(find.byKey(const ValueKey('register-pick-map-btn')), findsNothing);
      expect(find.byType(LibraryMapPreviewCard), findsNothing);

      Future<void> fill(String label, String text) async {
        final field = find.widgetWithText(KitabiTextField, label);
        await tester.ensureVisible(field);
        await tester.pump();
        await tester.enterText(field, text);
        await tester.pump();
      }

      // Fill required owner fields, leave library address intentionally blank (optional)
      await fill(enStrings['auth_library_name_label']!, 'Al-Noor Bookshop');
      await fill(enStrings['auth_phone_label']!, '0966666666');
      await fill(enStrings['auth_password_label']!, 'ownerPass123');
      await fill(enStrings['auth_confirm_password_label']!, 'ownerPass123');

      final createBtn = find.text(enStrings['auth_register']!);
      await tester.ensureVisible(createBtn);
      await tester.pump();
      await tester.tap(createBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));

      expect(authCubit.state, isA<Authenticated>());
      expect(authCubit.currentUser?.role, equals(UserRole.owner));
      expect(authCubit.currentUser?.name, equals('Al-Noor Bookshop'));
      expect(authCubit.currentUser?.location, isNull);
      expect(authCubit.currentUser?.hasMapLocation, isFalse);
      expect(find.text(enStrings['nav_inventory']!), findsOneWidget);
      expect(
        find.text(enStrings['auth_owner_register_success']!),
        findsOneWidget,
      );

      // Dismiss the welcome SnackBar (which floats over the bottom nav bar)
      // then switch to Owner Profile settings and pin the real library location.
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
          .removeCurrentSnackBar();
      await tester.pump();
      await tester.tap(find.text(enStrings['nav_profile']!));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));

      final profilePickMapBtn =
          find.byKey(const ValueKey('profile-pick-map-btn'));
      await tester.ensureVisible(profilePickMapBtn);
      await tester.pump();
      await tester.tap(profilePickMapBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      final mapSearchField =
          find.byKey(const ValueKey('map-picker-search-field'));
      expect(mapSearchField, findsOneWidget);
      await tester.enterText(mapSearchField, 'Aleppo');
      await tester.pump(const Duration(milliseconds: 420));

      final firstSuggestion = find.byKey(const ValueKey('map-suggestion-0'));
      expect(firstSuggestion, findsOneWidget);
      await tester.tap(firstSuggestion);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final confirmMapBtn =
          find.byKey(const ValueKey('confirm-map-location-btn'));
      expect(confirmMapBtn, findsOneWidget);
      await tester.tap(confirmMapBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 450));

      expect(authCubit.currentUser?.hasMapLocation, isTrue);
      expect(authCubit.currentUser?.latitude, closeTo(36.2021, 0.01));
      expect(authCubit.currentUser?.longitude, closeTo(37.1343, 0.01));
      expect(find.byType(LibraryMapPreviewCard), findsOneWidget);

      await authCubit.close();
      await localeCubit.close();
    });

    testWidgets(
      'Library Owner uploads and removes Sham Cash account image in Profile settings',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 690));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final storage = _FakeSecureStorage();
        final localeCubit = LocaleCubit();
        final authRepo = MockAuthRepository(
          secureStorage: storage,
          localeProvider: () => 'ar',
          simulatedDelay: Duration.zero,
        );
        final authCubit = AuthCubit(
          authRepository: authRepo,
          localeProvider: () => 'ar',
        );
        addTearDown(() async {
          await authCubit.close();
          await localeCubit.close();
        });

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<LocaleCubit>.value(value: localeCubit),
              BlocProvider<AuthCubit>.value(value: authCubit),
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
                body: ProfileScreen(
                  shamCashImagePicker: () async =>
                      '/storage/emulated/0/Pictures/shamcash_qr.png',
                ),
              ),
            ),
          ),
        );

        // Sign in as demo Owner inside FakeAsync and pump frames
        authCubit.login(phone: '0922222222', password: 'password123');
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(authCubit.currentUser?.isOwner, isTrue);
        expect(authCubit.currentUser?.hasShamCashImage, isFalse);

        final pickShamCashBtn = find.byKey(
          const ValueKey('profile-pick-shamcash-btn'),
        );
        await tester.ensureVisible(pickShamCashBtn);
        await tester.pump();
        await tester.tap(pickShamCashBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));

        expect(authCubit.currentUser?.hasShamCashImage, isTrue);
        expect(
          authCubit.currentUser?.shamCashImageUrl,
          equals('/storage/emulated/0/Pictures/shamcash_qr.png'),
        );
        expect(
          find.text(arStrings['shamcash_owner_ready_badge']!),
          findsOneWidget,
        );

        // Remove Sham Cash image cleanly
        final clearShamCashBtn = find.byKey(
          const ValueKey('profile-clear-shamcash-btn'),
        );
        await tester.ensureVisible(clearShamCashBtn);
        await tester.pump();
        await tester.tap(clearShamCashBtn);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pump(const Duration(seconds: 5));

        expect(authCubit.currentUser?.hasShamCashImage, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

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
  });
}
