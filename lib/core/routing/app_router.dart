import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../features/orders/presentation/screens/borrow_cart_screen.dart';
import '../../features/orders/presentation/screens/order_details_screen.dart';

import '../../features/auth/presentation/cubit/auth_cubit.dart';
import '../../features/auth/presentation/cubit/auth_state.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/books/data/models/book_model.dart';
import '../../features/books/presentation/screens/add_edit_book_screen.dart';
import '../../features/books/presentation/screens/book_details_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/reports/presentation/screens/reports_screen.dart';
import '../../features/shell/presentation/screens/main_shell_screen.dart';
import '../../features/splash/presentation/pages/design_system_preview_page.dart';
import '../../features/wallet/presentation/screens/owner_wallet_requests_screen.dart';
import '../../features/wallet/presentation/screens/wallet_screen.dart';
import 'page_transitions.dart';

/// Named route path constants across Kitabi.
abstract final class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String home = '/home';
  static const String designPreview = '/design-preview';

  // Book catalog, detail & owner book management routes
  static const String bookDetail = '/books/:id';
  static String bookDetailPath(int id) => '/books/$id';
  static const String addBook = '/owner/books/add';
  static const String editBook = '/owner/books/:id/edit';
  static String editBookPath(int id) => '/owner/books/$id/edit';

  // Borrowing basket & orders routes (Step 4)
  static const String cart = '/cart';
  static const String orderDetail = '/orders/:id';
  static String orderDetailPath(int id) => '/orders/$id';

  // Upcoming Step 4+ feature routes
  static const String orders = '/orders';
  static const String favorites = '/favorites';
  static const String notifications = '/notifications';
  static const String reports = '/reports';
  static const String wallet = '/wallet';
  static const String ownerWalletRequests = '/owner/wallet-requests';
}

/// Bridges a reactive [Stream] (such as [AuthCubit.stream]) to a [Listenable]
/// for [GoRouter.refreshListenable].
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Central [GoRouter] factory wired to [AuthCubit] state transitions and smooth
/// [KitabiPageTransition] page animations.
abstract final class AppRouter {
  static GoRouter createRouter({
    required AuthCubit authCubit,
    Listenable? refreshListenable,
    String initialLocation = AppRoutes.onboarding,
  }) {
    return GoRouter(
      initialLocation: initialLocation,
      refreshListenable: refreshListenable,
      redirect: (context, state) {
        final location = state.matchedLocation;

        // Allow Onboarding (and legacy /splash) to check session & present slides.
        if (location == AppRoutes.onboarding ||
            location == AppRoutes.splash ||
            location == AppRoutes.designPreview) {
          return null;
        }

        final authState = authCubit.state;
        final isAuthenticated = authState is Authenticated;
        final hasActiveSession =
            isAuthenticated ||
            (authState is AuthLoading && authState.previousUser != null) ||
            (authState is AuthError && authState.previousUser != null);

        final isAuthRoute =
            location == AppRoutes.login ||
            location == AppRoutes.register ||
            location == AppRoutes.forgotPassword;

        if (hasActiveSession && isAuthRoute) {
          return AppRoutes.home;
        }
        if (!hasActiveSession && authState is Unauthenticated && !isAuthRoute) {
          return AppRoutes.login;
        }

        return null;
      },
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.onboarding,
          name: 'onboarding',
          pageBuilder: (context, state) => KitabiPageTransition<void>(
            key: state.pageKey,
            name: state.name,
            child: const OnboardingPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.splash,
          name: 'splash',
          pageBuilder: (context, state) => KitabiPageTransition<void>(
            key: state.pageKey,
            name: state.name,
            child: const OnboardingPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.login,
          name: 'login',
          pageBuilder: (context, state) {
            final extra = state.extra;
            final args = extra is LoginScreenArgs ? extra : null;
            return KitabiPageTransition<void>(
              key: state.pageKey,
              name: state.name,
              child: LoginScreen(
                initialPhone: args?.initialPhone,
                initialSuccessMessage: args?.successMessage,
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.register,
          name: 'register',
          pageBuilder: (context, state) => KitabiPageTransition<void>(
            key: state.pageKey,
            name: state.name,
            child: const RegisterScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          name: 'forgotPassword',
          pageBuilder: (context, state) {
            final extra = state.extra;
            final initialPhone = extra is String ? extra : null;
            return KitabiPageTransition<void>(
              key: state.pageKey,
              name: state.name,
              child: ForgotPasswordScreen(initialPhone: initialPhone),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.home,
          name: 'home',
          pageBuilder: (context, state) {
            final tabParam =
                int.tryParse(state.uri.queryParameters['tab'] ?? '0') ?? 0;
            return KitabiPageTransition<void>(
              key: state.pageKey,
              name: state.name,
              child: MainShellScreen(initialTabIndex: tabParam),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.cart,
          name: 'cart',
          pageBuilder: (context, state) => KitabiPageTransition<void>(
            key: state.pageKey,
            name: state.name,
            child: const BorrowCartScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.orderDetail,
          name: 'orderDetail',
          pageBuilder: (context, state) {
            final orderId =
                int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            return KitabiPageTransition<void>(
              key: state.pageKey,
              name: state.name,
              child: OrderDetailsScreen(orderId: orderId),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.bookDetail,
          name: 'bookDetail',
          pageBuilder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            final extra = state.extra;
            final initialBook = extra is BookModel ? extra : null;
            return KitabiPageTransition<void>(
              key: state.pageKey,
              name: state.name,
              child: BookDetailsScreen(bookId: id, initialBook: initialBook),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.addBook,
          name: 'addBook',
          pageBuilder: (context, state) => KitabiPageTransition<void>(
            key: state.pageKey,
            name: state.name,
            child: const AddEditBookScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.editBook,
          name: 'editBook',
          pageBuilder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            final extra = state.extra;
            final initialBook = extra is BookModel ? extra : null;
            return KitabiPageTransition<void>(
              key: state.pageKey,
              name: state.name,
              child: AddEditBookScreen(
                bookId: id,
                initialBook: initialBook,
              ),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.notifications,
          name: 'notifications',
          pageBuilder: (context, state) => KitabiPageTransition<void>(
            key: state.pageKey,
            name: state.name,
            child: const NotificationsScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.reports,
          name: 'reports',
          pageBuilder: (context, state) => KitabiPageTransition<void>(
            key: state.pageKey,
            name: state.name,
            child: const ReportsScreen(showBackButton: true),
          ),
        ),
        GoRoute(
          path: AppRoutes.wallet,
          name: 'wallet',
          pageBuilder: (context, state) => KitabiPageTransition<void>(
            key: state.pageKey,
            name: state.name,
            child: const WalletScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.ownerWalletRequests,
          name: 'ownerWalletRequests',
          pageBuilder: (context, state) => KitabiPageTransition<void>(
            key: state.pageKey,
            name: state.name,
            child: const OwnerWalletRequestsScreen(),
          ),
        ),
        GoRoute(
          path: AppRoutes.designPreview,
          name: 'designPreview',
          pageBuilder: (context, state) => KitabiPageTransition<void>(
            key: state.pageKey,
            name: state.name,
            child: const DesignSystemPreviewPage(),
          ),
        ),
      ],
    );
  }
}
