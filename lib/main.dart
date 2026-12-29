import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/app_config.dart';
import 'core/di/repository_registry.dart';
import 'core/localization/app_localizations.dart';
import 'core/localization/locale_cubit.dart';
import 'core/network/api_exception.dart';
import 'core/network/dio_client.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/repositories/auth_repository.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/cubit/auth_state.dart';
import 'features/books/data/repositories/books_repository.dart';
import 'features/books/presentation/cubit/books_cubit.dart';
import 'features/books/presentation/cubit/books_state.dart';
import 'features/favorites/data/repositories/favorites_repository.dart';
import 'features/favorites/presentation/cubit/favorites_cubit.dart';
import 'features/favorites/presentation/cubit/favorites_state.dart';
import 'features/notifications/data/repositories/notifications_repository.dart';
import 'features/notifications/presentation/cubit/notifications_cubit.dart';
import 'features/notifications/presentation/cubit/notifications_state.dart';
import 'features/orders/data/repositories/orders_repository.dart';
import 'features/orders/presentation/cubit/borrow_cart_cubit.dart';
import 'features/orders/presentation/cubit/borrow_cart_state.dart';
import 'features/orders/presentation/cubit/borrower_orders_cubit.dart';
import 'features/orders/presentation/cubit/borrower_orders_state.dart';
import 'features/orders/presentation/cubit/owner_orders_cubit.dart';
import 'features/orders/presentation/cubit/owner_orders_state.dart';
import 'features/reports/data/repositories/reports_repository.dart';
import 'features/reports/presentation/cubit/reports_cubit.dart';
import 'features/reports/presentation/cubit/reports_state.dart';
import 'features/wallet/data/repositories/wallet_repository.dart';
import 'features/wallet/presentation/cubit/owner_wallet_cubit.dart';
import 'features/wallet/presentation/cubit/owner_wallet_state.dart';
import 'features/wallet/presentation/cubit/wallet_cubit.dart';
import 'features/wallet/presentation/cubit/wallet_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: KitabiColors.parchmentCream,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  if (kReleaseMode) {
    ErrorWidget.builder = (details) => Material(
      color: KitabiColors.parchmentCream,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            details.exceptionAsString(),
            textAlign: TextAlign.center,
            style: const TextStyle(color: KitabiColors.espressoBrown),
          ),
        ),
      ),
    );
  }

  final localeCubit = LocaleCubit();
  await localeCubit.loadSavedLocale();

  final dioClient = DioClient(
    localeProvider: () => localeCubit.state.languageCode,
  );

  final repositoryRegistry = RepositoryRegistry(
    dioClient: dioClient,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final authCubit = AuthCubit(
    authRepository: repositoryRegistry.authRepository,
    localeProvider: () => localeCubit.state.languageCode,
    onClearToken: dioClient.clearAuthToken,
  );

  final booksCubit = BooksCubit(
    booksRepository: repositoryRegistry.booksRepository,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final favoritesCubit = FavoritesCubit(
    favoritesRepository: repositoryRegistry.favoritesRepository,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final borrowCartCubit = BorrowCartCubit(
    ordersRepository: repositoryRegistry.ordersRepository,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final borrowerOrdersCubit = BorrowerOrdersCubit(
    ordersRepository: repositoryRegistry.ordersRepository,
    localeProvider: () => localeCubit.state.languageCode,
    onStockChanged: () => booksCubit.refreshCatalog(),
  );

  final ownerOrdersCubit = OwnerOrdersCubit(
    ordersRepository: repositoryRegistry.ordersRepository,
    localeProvider: () => localeCubit.state.languageCode,
    onStockChanged: () => booksCubit.refreshCatalog(),
  );

  final notificationsCubit = NotificationsCubit(
    notificationsRepository: repositoryRegistry.notificationsRepository,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final reportsCubit = ReportsCubit(
    reportsRepository: repositoryRegistry.reportsRepository,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final walletCubit = WalletCubit(
    walletRepository: repositoryRegistry.walletRepository,
    localeProvider: () => localeCubit.state.languageCode,
  );

  final ownerWalletCubit = OwnerWalletCubit(
    walletRepository: repositoryRegistry.walletRepository,
    localeProvider: () => localeCubit.state.languageCode,
  );

  // Resolve initial route before runApp so:
  // 1) First-time / unseen onboarding ALWAYS stays on OnboardingPage without jumping away.
  // 2) Returning users who already completed onboarding go straight to Home or Login with zero flash.
  final prefs = await SharedPreferences.getInstance();
  final onboardingCompleted =
      prefs.getBool(AppConfig.onboardingCompletedStorageKey) ?? false;
  await authCubit.checkAuthStatus();
  final String initialRoute;
  if (!onboardingCompleted) {
    initialRoute = AppRoutes.onboarding;
  } else if (authCubit.isAuthenticated) {
    initialRoute = AppRoutes.home;
  } else {
    initialRoute = AppRoutes.login;
  }

  runApp(
    KitabiApp(
      localeCubit: localeCubit,
      dioClient: dioClient,
      repositoryRegistry: repositoryRegistry,
      authRepository: repositoryRegistry.authRepository,
      authCubit: authCubit,
      booksRepository: repositoryRegistry.booksRepository,
      booksCubit: booksCubit,
      favoritesRepository: repositoryRegistry.favoritesRepository,
      favoritesCubit: favoritesCubit,
      ordersRepository: repositoryRegistry.ordersRepository,
      borrowCartCubit: borrowCartCubit,
      borrowerOrdersCubit: borrowerOrdersCubit,
      ownerOrdersCubit: ownerOrdersCubit,
      notificationsRepository: repositoryRegistry.notificationsRepository,
      notificationsCubit: notificationsCubit,
      reportsRepository: repositoryRegistry.reportsRepository,
      reportsCubit: reportsCubit,
      walletRepository: repositoryRegistry.walletRepository,
      walletCubit: walletCubit,
      ownerWalletCubit: ownerWalletCubit,
      initialLocation: initialRoute,
    ),
  );
}

/// Root widget for **Kitabi (كتابي)** configuring bilingual localization,
/// RTL/LTR layout directionality, Warm Paper theming, centralized repository
/// switching, global `401` expiry handling, and GoRouter.
class KitabiApp extends StatefulWidget {
  const KitabiApp({
    super.key,
    this.localeCubit,
    this.dioClient,
    this.repositoryRegistry,
    this.authRepository,
    this.authCubit,
    this.booksRepository,
    this.booksCubit,
    this.favoritesRepository,
    this.favoritesCubit,
    this.ordersRepository,
    this.borrowCartCubit,
    this.borrowerOrdersCubit,
    this.ownerOrdersCubit,
    this.notificationsRepository,
    this.notificationsCubit,
    this.reportsRepository,
    this.reportsCubit,
    this.walletRepository,
    this.walletCubit,
    this.ownerWalletCubit,
    this.router,
    this.initialLocation = AppRoutes.onboarding,
  });

  final LocaleCubit? localeCubit;
  final DioClient? dioClient;
  final RepositoryRegistry? repositoryRegistry;
  final AuthRepository? authRepository;
  final AuthCubit? authCubit;
  final BooksRepository? booksRepository;
  final BooksCubit? booksCubit;
  final FavoritesRepository? favoritesRepository;
  final FavoritesCubit? favoritesCubit;
  final OrdersRepository? ordersRepository;
  final BorrowCartCubit? borrowCartCubit;
  final BorrowerOrdersCubit? borrowerOrdersCubit;
  final OwnerOrdersCubit? ownerOrdersCubit;
  final NotificationsRepository? notificationsRepository;
  final NotificationsCubit? notificationsCubit;
  final ReportsRepository? reportsRepository;
  final ReportsCubit? reportsCubit;
  final WalletRepository? walletRepository;
  final WalletCubit? walletCubit;
  final OwnerWalletCubit? ownerWalletCubit;
  final GoRouter? router;
  final String initialLocation;

  @override
  State<KitabiApp> createState() => _KitabiAppState();
}

class _KitabiAppState extends State<KitabiApp> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  late final LocaleCubit _localeCubit;
  late final bool _ownsLocaleCubit;
  late final DioClient _dioClient;
  late final bool _ownsDioClient;
  late final RepositoryRegistry _repositoryRegistry;
  late final bool _ownsRepositoryRegistry;
  late final AuthRepository _authRepository;
  late final AuthCubit _authCubit;
  late final bool _ownsAuthCubit;
  late final BooksRepository _booksRepository;
  late final BooksCubit _booksCubit;
  late final bool _ownsBooksCubit;
  late final FavoritesRepository _favoritesRepository;
  late final FavoritesCubit _favoritesCubit;
  late final bool _ownsFavoritesCubit;
  late final OrdersRepository _ordersRepository;
  late final BorrowCartCubit _borrowCartCubit;
  late final bool _ownsBorrowCartCubit;
  late final BorrowerOrdersCubit _borrowerOrdersCubit;
  late final bool _ownsBorrowerOrdersCubit;
  late final OwnerOrdersCubit _ownerOrdersCubit;
  late final bool _ownsOwnerOrdersCubit;
  late final NotificationsRepository _notificationsRepository;
  late final NotificationsCubit _notificationsCubit;
  late final bool _ownsNotificationsCubit;
  late final ReportsRepository _reportsRepository;
  late final ReportsCubit _reportsCubit;
  late final bool _ownsReportsCubit;
  late final WalletRepository _walletRepository;
  late final WalletCubit _walletCubit;
  late final bool _ownsWalletCubit;
  late final OwnerWalletCubit _ownerWalletCubit;
  late final bool _ownsOwnerWalletCubit;
  late final GoRouterRefreshStream _routerRefreshStream;
  late final GoRouter _router;
  StreamSubscription<ApiException>? _unauthorizedSubscription;

  @override
  void initState() {
    super.initState();
    _ownsLocaleCubit = widget.localeCubit == null;
    _localeCubit = widget.localeCubit ?? LocaleCubit();
    _ownsDioClient = widget.dioClient == null;
    _dioClient =
        widget.dioClient ??
        DioClient(localeProvider: () => _localeCubit.state.languageCode);

    _ownsRepositoryRegistry = widget.repositoryRegistry == null;
    _repositoryRegistry =
        widget.repositoryRegistry ??
        RepositoryRegistry(
          dioClient: _dioClient,
          localeProvider: () => _localeCubit.state.languageCode,
          authOverride: widget.authRepository,
          booksOverride: widget.booksRepository,
          favoritesOverride: widget.favoritesRepository,
          ordersOverride: widget.ordersRepository,
          notificationsOverride: widget.notificationsRepository,
          reportsOverride: widget.reportsRepository,
          walletOverride: widget.walletRepository,
        );

    _authRepository =
        widget.authRepository ?? _repositoryRegistry.authRepository;

    _ownsAuthCubit = widget.authCubit == null;
    _authCubit =
        widget.authCubit ??
        AuthCubit(
          authRepository: _authRepository,
          localeProvider: () => _localeCubit.state.languageCode,
          onClearToken: _dioClient.clearAuthToken,
        );

    _unauthorizedSubscription = _dioClient.onUnauthorizedStream.listen(
      (exception) => _authCubit.handleSessionExpired(exception.message),
    );

    _booksRepository =
        widget.booksRepository ?? _repositoryRegistry.booksRepository;

    _ownsBooksCubit = widget.booksCubit == null;
    _booksCubit =
        widget.booksCubit ??
        BooksCubit(
          booksRepository: _booksRepository,
          localeProvider: () => _localeCubit.state.languageCode,
        );

    _favoritesRepository =
        widget.favoritesRepository ?? _repositoryRegistry.favoritesRepository;

    _ownsFavoritesCubit = widget.favoritesCubit == null;
    _favoritesCubit =
        widget.favoritesCubit ??
        FavoritesCubit(
          favoritesRepository: _favoritesRepository,
          localeProvider: () => _localeCubit.state.languageCode,
        );

    _ordersRepository =
        widget.ordersRepository ?? _repositoryRegistry.ordersRepository;

    _ownsBorrowCartCubit = widget.borrowCartCubit == null;
    _borrowCartCubit =
        widget.borrowCartCubit ??
        BorrowCartCubit(
          ordersRepository: _ordersRepository,
          localeProvider: () => _localeCubit.state.languageCode,
        );

    _ownsBorrowerOrdersCubit = widget.borrowerOrdersCubit == null;
    _borrowerOrdersCubit =
        widget.borrowerOrdersCubit ??
        BorrowerOrdersCubit(
          ordersRepository: _ordersRepository,
          localeProvider: () => _localeCubit.state.languageCode,
          onStockChanged: () => _booksCubit.refreshCatalog(),
        );

    _ownsOwnerOrdersCubit = widget.ownerOrdersCubit == null;
    _ownerOrdersCubit =
        widget.ownerOrdersCubit ??
        OwnerOrdersCubit(
          ordersRepository: _ordersRepository,
          localeProvider: () => _localeCubit.state.languageCode,
          onStockChanged: () => _booksCubit.refreshCatalog(),
        );

    _notificationsRepository =
        widget.notificationsRepository ??
        _repositoryRegistry.notificationsRepository;

    _ownsNotificationsCubit = widget.notificationsCubit == null;
    _notificationsCubit =
        widget.notificationsCubit ??
        NotificationsCubit(
          notificationsRepository: _notificationsRepository,
          localeProvider: () => _localeCubit.state.languageCode,
        );

    _reportsRepository =
        widget.reportsRepository ?? _repositoryRegistry.reportsRepository;

    _ownsReportsCubit = widget.reportsCubit == null;
    _reportsCubit =
        widget.reportsCubit ??
        ReportsCubit(
          reportsRepository: _reportsRepository,
          localeProvider: () => _localeCubit.state.languageCode,
        );

    _walletRepository =
        widget.walletRepository ?? _repositoryRegistry.walletRepository;

    _ownsWalletCubit = widget.walletCubit == null;
    _walletCubit =
        widget.walletCubit ??
        WalletCubit(
          walletRepository: _walletRepository,
          localeProvider: () => _localeCubit.state.languageCode,
        );

    _ownsOwnerWalletCubit = widget.ownerWalletCubit == null;
    _ownerWalletCubit =
        widget.ownerWalletCubit ??
        OwnerWalletCubit(
          walletRepository: _walletRepository,
          localeProvider: () => _localeCubit.state.languageCode,
        );

    _routerRefreshStream = GoRouterRefreshStream(_authCubit.stream);
    _router =
        widget.router ??
        AppRouter.createRouter(
          authCubit: _authCubit,
          refreshListenable: _routerRefreshStream,
          initialLocation: widget.initialLocation,
        );
  }

  @override
  void dispose() {
    _unauthorizedSubscription?.cancel();
    _routerRefreshStream.dispose();
    if (_ownsOwnerWalletCubit) {
      _ownerWalletCubit.close();
    }
    if (_ownsWalletCubit) {
      _walletCubit.close();
    }
    if (_ownsReportsCubit) {
      _reportsCubit.close();
    }
    if (_ownsNotificationsCubit) {
      _notificationsCubit.close();
    }
    if (_ownsOwnerOrdersCubit) {
      _ownerOrdersCubit.close();
    }
    if (_ownsBorrowerOrdersCubit) {
      _borrowerOrdersCubit.close();
    }
    if (_ownsBorrowCartCubit) {
      _borrowCartCubit.close();
    }
    if (_ownsFavoritesCubit) {
      _favoritesCubit.close();
    }
    if (_ownsBooksCubit) {
      _booksCubit.close();
    }
    if (_ownsAuthCubit) {
      _authCubit.close();
    }
    if (_ownsRepositoryRegistry) {
      _repositoryRegistry.dispose();
    }
    if (_ownsDioClient) {
      _dioClient.dispose();
    }
    if (_ownsLocaleCubit) {
      _localeCubit.close();
    }
    super.dispose();
  }

  bool _isSessionTransition(AuthState previous, AuthState current) {
    if (current is Unauthenticated) {
      return previous is! Unauthenticated;
    }
    if (current is Authenticated) {
      final previousUser = switch (previous) {
        Authenticated(:final user) => user,
        AuthLoading(:final previousUser) => previousUser,
        AuthError(:final previousUser) => previousUser,
        _ => null,
      };
      if (previousUser == null) return true;
      if (previousUser.id != current.user.id ||
          previousUser.role != current.user.role) {
        return true;
      }
      if (current.user.isBorrower) {
        return _favoritesCubit.state is FavoritesInitial ||
            _borrowerOrdersCubit.state is BorrowerOrdersInitial ||
            _notificationsCubit.state is NotificationsInitial ||
            _walletCubit.state is WalletInitial;
      }
      if (current.user.isOwner) {
        return _ownerOrdersCubit.state is OwnerOrdersInitial ||
            _notificationsCubit.state is NotificationsInitial ||
            _reportsCubit.state is ReportsInitial ||
            _ownerWalletCubit.state is OwnerWalletInitial;
      }
    }
    return false;
  }

  void _syncSessionState(AuthState authState) {
    switch (authState) {
      case Authenticated(:final user):
        if (_booksCubit.state is BooksInitial) {
          _booksCubit.loadCatalog();
        }
        _notificationsCubit.loadNotifications(
          role: user.role,
          userId: user.id,
        );
        _reportsCubit.loadReport(role: user.role, userId: user.id);
        if (user.isBorrower) {
          _favoritesCubit.loadFavorites();
          _borrowerOrdersCubit.loadOrders(borrowerId: user.id);
          _walletCubit.loadWallet();
          _ownerOrdersCubit.clearSession();
          _ownerWalletCubit.clearSession();
        } else {
          _favoritesCubit.clearSession();
          _borrowerOrdersCubit.clearSession();
          _borrowCartCubit.clearCart();
          _walletCubit.clearSession();
          _ownerOrdersCubit.loadOrders();
          _ownerWalletCubit.loadRequests();
        }
      case Unauthenticated():
        _favoritesCubit.clearSession();
        _borrowerOrdersCubit.clearSession();
        _ownerOrdersCubit.clearSession();
        _borrowCartCubit.clearCart();
        _notificationsCubit.clearSession();
        _reportsCubit.clearSession();
        _walletCubit.clearSession();
        _ownerWalletCubit.clearSession();
      case AuthInitial() || AuthLoading() || AuthError():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<DioClient>.value(value: _dioClient),
        RepositoryProvider<RepositoryRegistry>.value(
          value: _repositoryRegistry,
        ),
        RepositoryProvider<AuthRepository>.value(value: _authRepository),
        RepositoryProvider<BooksRepository>.value(value: _booksRepository),
        RepositoryProvider<FavoritesRepository>.value(
          value: _favoritesRepository,
        ),
        RepositoryProvider<OrdersRepository>.value(value: _ordersRepository),
        RepositoryProvider<NotificationsRepository>.value(
          value: _notificationsRepository,
        ),
        RepositoryProvider<ReportsRepository>.value(value: _reportsRepository),
        RepositoryProvider<WalletRepository>.value(value: _walletRepository),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<LocaleCubit>.value(value: _localeCubit),
          BlocProvider<AuthCubit>.value(value: _authCubit),
          BlocProvider<BooksCubit>.value(value: _booksCubit),
          BlocProvider<FavoritesCubit>.value(value: _favoritesCubit),
          BlocProvider<BorrowCartCubit>.value(value: _borrowCartCubit),
          BlocProvider<BorrowerOrdersCubit>.value(
            value: _borrowerOrdersCubit,
          ),
          BlocProvider<OwnerOrdersCubit>.value(value: _ownerOrdersCubit),
          BlocProvider<NotificationsCubit>.value(value: _notificationsCubit),
          BlocProvider<ReportsCubit>.value(value: _reportsCubit),
          BlocProvider<WalletCubit>.value(value: _walletCubit),
          BlocProvider<OwnerWalletCubit>.value(value: _ownerWalletCubit),
        ],
        child: MultiBlocListener(
          listeners: [
            BlocListener<AuthCubit, AuthState>(
              listenWhen: _isSessionTransition,
              listener: (context, authState) => _syncSessionState(authState),
            ),
            BlocListener<BorrowCartCubit, BorrowCartState>(
              listenWhen: (previous, current) =>
                  current.lastCreatedOrder != null &&
                  current.lastCreatedOrder?.id != previous.lastCreatedOrder?.id,
              listener: (context, cartState) {
                final user = _authCubit.currentUser;
                if (user != null) {
                  _notificationsCubit.refreshNotifications(
                    role: user.role,
                    userId: user.id,
                  );
                  if (user.isBorrower) {
                    _walletCubit.refreshWallet();
                  }
                }
              },
            ),
            BlocListener<BorrowerOrdersCubit, BorrowerOrdersState>(
              listenWhen: (previous, current) =>
                  previous is BorrowerOrdersLoaded &&
                  current is BorrowerOrdersLoaded &&
                  current.allOrders.length < previous.allOrders.length,
              listener: (context, ordersState) {
                final user = _authCubit.currentUser;
                if (user != null && user.isBorrower) {
                  _walletCubit.refreshWallet();
                }
              },
            ),
          ],
          child: BlocBuilder<LocaleCubit, LocaleState>(
            builder: (context, localeState) {
              return MaterialApp.router(
                scaffoldMessengerKey: _scaffoldMessengerKey,
                onGenerateTitle: (context) => context.l10n.appName,
                debugShowCheckedModeBanner: false,
                locale: localeState.locale,
                supportedLocales: AppLocalizations.supportedLocales,
                localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                theme: KitabiTheme.light(localeState.locale),
                routerConfig: _router,
              );
            },
          ),
        ),
      ),
    );
  }
}
