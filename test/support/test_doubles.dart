import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kitabi/core/di/repository_registry.dart';
import 'package:kitabi/core/network/dio_client.dart';

import 'fake_auth_repository.dart';
import 'fake_books_repository.dart';
import 'fake_favorites_repository.dart';
import 'fake_notifications_repository.dart';
import 'fake_orders_repository.dart';
import 'fake_reports_repository.dart';
import 'fake_wallet_repository.dart';

export 'fake_auth_repository.dart';
export 'fake_books_repository.dart';
export 'fake_favorites_repository.dart';
export 'fake_notifications_repository.dart';
export 'fake_orders_repository.dart';
export 'fake_reports_repository.dart';
export 'fake_wallet_repository.dart';
export 'test_memory_store.dart';

/// Builds a [RepositoryRegistry] wired with fast in-memory test doubles for
/// offline widget tests (never shipped in `lib/`).
RepositoryRegistry buildTestRepositoryRegistry({
  required DioClient dioClient,
  required LocaleCodeProvider localeProvider,
  FlutterSecureStorage? secureStorage,
  Duration simulatedDelay = Duration.zero,
  ServerHealthProbe? customHealthProbe,
}) {
  return RepositoryRegistry(
    dioClient: dioClient,
    localeProvider: localeProvider,
    authOverride: MockAuthRepository(
      localeProvider: localeProvider,
      secureStorage: secureStorage ?? dioClient.secureStorage,
      simulatedDelay: simulatedDelay,
    ),
    booksOverride: MockBooksRepository(
      localeProvider: localeProvider,
      simulatedDelay: simulatedDelay,
    ),
    favoritesOverride: MockFavoritesRepository(
      localeProvider: localeProvider,
      simulatedDelay: simulatedDelay,
    ),
    ordersOverride: MockOrdersRepository(
      localeProvider: localeProvider,
      simulatedDelay: simulatedDelay,
    ),
    notificationsOverride: MockNotificationsRepository(
      localeProvider: localeProvider,
      simulatedDelay: simulatedDelay,
    ),
    reportsOverride: MockReportsRepository(
      localeProvider: localeProvider,
      simulatedDelay: simulatedDelay,
    ),
    walletOverride: MockWalletRepository(
      localeProvider: localeProvider,
      simulatedDelay: simulatedDelay,
    ),
    customHealthProbe: customHealthProbe,
  );
}
