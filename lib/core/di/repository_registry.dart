import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/data/models/user_model.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/auth/data/repositories/mock_auth_repository.dart';
import '../../features/auth/data/repositories/remote_auth_repository.dart';
import '../../features/books/data/models/book_form_payload.dart';
import '../../features/books/data/models/book_model.dart';
import '../../features/books/data/models/category_model.dart';
import '../../features/books/data/repositories/books_repository.dart';
import '../../features/books/data/repositories/mock_books_repository.dart';
import '../../features/books/data/repositories/remote_books_repository.dart';
import '../../features/favorites/data/repositories/favorites_repository.dart';
import '../../features/notifications/data/models/notification_model.dart';
import '../../features/notifications/data/repositories/mock_notifications_repository.dart';
import '../../features/notifications/data/repositories/notifications_repository.dart';
import '../../features/notifications/data/repositories/remote_notifications_repository.dart';
import '../../features/orders/data/models/order_enums.dart';
import '../../features/orders/data/models/order_item_model.dart';
import '../../features/orders/data/models/order_model.dart';
import '../../features/orders/data/repositories/mock_orders_repository.dart';
import '../../features/orders/data/repositories/orders_repository.dart';
import '../../features/orders/data/repositories/remote_orders_repository.dart';
import '../../features/reports/data/models/report_models.dart';
import '../../features/reports/data/repositories/mock_reports_repository.dart';
import '../../features/reports/data/repositories/remote_reports_repository.dart';
import '../../features/reports/data/repositories/reports_repository.dart';
import '../config/app_config.dart';
import '../network/api_endpoints.dart';
import '../network/dio_client.dart';

/// Result returned by [RepositoryRegistry.testConnection].
class ServerHealthResult extends Equatable {
  const ServerHealthResult({
    required this.isConnected,
    required this.testedUrl,
    required this.endpoint,
    required this.latencyMs,
    this.statusCode,
    this.errorMessage,
  });

  final bool isConnected;
  final String testedUrl;
  final String endpoint;
  final int latencyMs;
  final int? statusCode;
  final String? errorMessage;

  @override
  List<Object?> get props => [
    isConnected,
    testedUrl,
    endpoint,
    latencyMs,
    statusCode,
    errorMessage,
  ];
}

typedef ServerHealthProbe = Future<ServerHealthResult> Function(String baseUrl);

/// Centralized runtime registry & switcher between Mock repositories and live
/// Laravel Sanctum REST repositories across all 6 domains.
///
/// Exposed proxies ([authRepository], [booksRepository], [favoritesRepository],
/// [ordersRepository], [notificationsRepository], [reportsRepository]) delegate
/// dynamically to the active backend so runtime toggling in `ServerConfigSheet`
/// immediately applies across all existing Cubits without restarting the app.
class RepositoryRegistry {
  RepositoryRegistry({
    required DioClient dioClient,
    required LocaleCodeProvider localeProvider,
    bool? initialUseMockData,
    String? initialBaseUrl,
    AuthRepository? authOverride,
    BooksRepository? booksOverride,
    FavoritesRepository? favoritesOverride,
    OrdersRepository? ordersOverride,
    NotificationsRepository? notificationsOverride,
    ReportsRepository? reportsOverride,
    ServerHealthProbe? customHealthProbe,
  }) : _dioClient = dioClient,
       _localeProvider = localeProvider,
       _useMockData = initialUseMockData ?? AppConfig.useMockData,
       _baseUrl = AppConfig.normalizeApiBaseUrl(
         initialBaseUrl ?? dioClient.baseUrl,
       ),
       _authOverride = authOverride,
       _booksOverride = booksOverride,
       _favoritesOverride = favoritesOverride,
       _ordersOverride = ordersOverride,
       _notificationsOverride = notificationsOverride,
       _reportsOverride = reportsOverride,
       _customHealthProbe = customHealthProbe {
    AppConfig.activeUseMockData = _useMockData;
    AppConfig.activeBaseUrl = _baseUrl;
    _dioClient.updateBaseUrl(_baseUrl);

    _mockAuth = MockAuthRepository(
      localeProvider: _localeProvider,
      secureStorage: _dioClient.secureStorage,
    );
    _remoteAuth = RemoteAuthRepository(dioClient: _dioClient);

    _mockBooks = MockBooksRepository(localeProvider: _localeProvider);
    _remoteBooks = RemoteBooksRepository(dioClient: _dioClient);

    _mockFavorites = MockFavoritesRepository(localeProvider: _localeProvider);
    _remoteFavorites = RemoteFavoritesRepository(dioClient: _dioClient);

    _mockOrders = MockOrdersRepository(localeProvider: _localeProvider);
    _remoteOrders = RemoteOrdersRepository(dioClient: _dioClient);

    _mockNotifications = MockNotificationsRepository(
      localeProvider: _localeProvider,
    );
    _remoteNotifications = RemoteNotificationsRepository(dioClient: _dioClient);

    _mockReports = MockReportsRepository(localeProvider: _localeProvider);
    _remoteReports = RemoteReportsRepository(dioClient: _dioClient);

    authRepository = _SwitchingAuthRepository(this);
    booksRepository = _SwitchingBooksRepository(this);
    favoritesRepository = _SwitchingFavoritesRepository(this);
    ordersRepository = _SwitchingOrdersRepository(this);
    notificationsRepository = _SwitchingNotificationsRepository(this);
    reportsRepository = _SwitchingReportsRepository(this);
  }

  final DioClient _dioClient;
  final LocaleCodeProvider _localeProvider;
  final AuthRepository? _authOverride;
  final BooksRepository? _booksOverride;
  final FavoritesRepository? _favoritesOverride;
  final OrdersRepository? _ordersOverride;
  final NotificationsRepository? _notificationsOverride;
  final ReportsRepository? _reportsOverride;
  final ServerHealthProbe? _customHealthProbe;

  late final MockAuthRepository _mockAuth;
  late final RemoteAuthRepository _remoteAuth;
  late final MockBooksRepository _mockBooks;
  late final RemoteBooksRepository _remoteBooks;
  late final MockFavoritesRepository _mockFavorites;
  late final RemoteFavoritesRepository _remoteFavorites;
  late final MockOrdersRepository _mockOrders;
  late final RemoteOrdersRepository _remoteOrders;
  late final MockNotificationsRepository _mockNotifications;
  late final RemoteNotificationsRepository _remoteNotifications;
  late final MockReportsRepository _mockReports;
  late final RemoteReportsRepository _remoteReports;

  bool _useMockData;
  String _baseUrl;

  final ValueNotifier<int> _changes = ValueNotifier<int>(0);
  ValueListenable<int> get changes => _changes;

  bool get useMockData => _useMockData;
  String get baseUrl => _baseUrl;
  DioClient get dioClient => _dioClient;

  void _notifyChanged() {
    _changes.value++;
  }

  void dispose() {
    _changes.dispose();
  }

  late final AuthRepository authRepository;
  late final BooksRepository booksRepository;
  late final FavoritesRepository favoritesRepository;
  late final OrdersRepository ordersRepository;
  late final NotificationsRepository notificationsRepository;
  late final ReportsRepository reportsRepository;

  AuthRepository get _activeAuth =>
      _authOverride ?? (_useMockData ? _mockAuth : _remoteAuth);
  BooksRepository get _activeBooks =>
      _booksOverride ?? (_useMockData ? _mockBooks : _remoteBooks);
  FavoritesRepository get _activeFavorites =>
      _favoritesOverride ?? (_useMockData ? _mockFavorites : _remoteFavorites);
  OrdersRepository get _activeOrders =>
      _ordersOverride ?? (_useMockData ? _mockOrders : _remoteOrders);
  NotificationsRepository get _activeNotifications =>
      _notificationsOverride ??
      (_useMockData ? _mockNotifications : _remoteNotifications);
  ReportsRepository get _activeReports =>
      _reportsOverride ?? (_useMockData ? _mockReports : _remoteReports);

  /// Hydrates saved runtime Demo vs. Live Laravel server config from disk.
  Future<void> loadFromPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedMock = prefs.getBool(AppConfig.serverUseMockStorageKey);
      final savedUrl = prefs.getString(AppConfig.serverBaseUrlStorageKey);

      var changed = false;
      if (savedMock != null && savedMock != _useMockData) {
        _useMockData = savedMock;
        AppConfig.activeUseMockData = savedMock;
        changed = true;
      }
      if (savedUrl != null && savedUrl.trim().isNotEmpty) {
        final normalized = AppConfig.normalizeApiBaseUrl(savedUrl);
        if (normalized != _baseUrl) {
          _baseUrl = normalized;
          AppConfig.activeBaseUrl = normalized;
          _dioClient.updateBaseUrl(normalized);
          changed = true;
        }
      }
      if (changed) {
        _notifyChanged();
      }
    } catch (_) {
      // Fall back silently to AppConfig defaults if SharedPreferences unavailable.
    }
  }

  /// Updates Mock/Laravel mode and base URL, persists them, updates [DioClient],
  /// and returns `true` if the active backend configuration changed.
  Future<bool> updateServerConfig({
    required bool useMockData,
    required String baseUrl,
  }) async {
    final normalized = AppConfig.normalizeApiBaseUrl(baseUrl);
    final changed = useMockData != _useMockData || normalized != _baseUrl;

    _useMockData = useMockData;
    _baseUrl = normalized;
    AppConfig.activeUseMockData = useMockData;
    AppConfig.activeBaseUrl = normalized;
    _dioClient.updateBaseUrl(normalized);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(AppConfig.serverUseMockStorageKey, useMockData);
      await prefs.setString(AppConfig.serverBaseUrlStorageKey, normalized);
    } catch (_) {
      // Persistence failure should not block runtime switch.
    }

    if (changed) {
      _notifyChanged();
    }
    return changed;
  }

  /// Probes `GET /api/health` (falling back to `GET /api/categories` if
  /// `/health` returns `404`) and returns measured round-trip latency.
  Future<ServerHealthResult> testConnection({String? overrideBaseUrl}) async {
    final target = AppConfig.normalizeApiBaseUrl(overrideBaseUrl ?? _baseUrl);
    final customProbe = _customHealthProbe;
    if (customProbe != null) {
      return customProbe(target);
    }

    final probeDio = Dio(
      BaseOptions(
        baseUrl: target,
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 6),
        sendTimeout: const Duration(seconds: 6),
        headers: <String, dynamic>{
          'Accept': 'application/json',
          'Accept-Language': _localeProvider(),
        },
      ),
    );

    final stopwatch = Stopwatch()..start();
    try {
      var testedEndpoint = ApiEndpoints.health;
      var response = await probeDio.get<dynamic>(
        testedEndpoint,
        options: Options(validateStatus: (code) => code != null && code < 500),
      );

      if (response.statusCode == 404) {
        testedEndpoint = ApiEndpoints.categories;
        response = await probeDio.get<dynamic>(
          testedEndpoint,
          options: Options(validateStatus: (code) => code != null && code < 500),
        );
      }

      stopwatch.stop();
      final code = response.statusCode ?? 0;
      if (code >= 200 && code < 400) {
        return ServerHealthResult(
          isConnected: true,
          testedUrl: target,
          endpoint: testedEndpoint,
          latencyMs: stopwatch.elapsedMilliseconds,
          statusCode: code,
        );
      }

      return ServerHealthResult(
        isConnected: false,
        testedUrl: target,
        endpoint: testedEndpoint,
        latencyMs: stopwatch.elapsedMilliseconds,
        statusCode: code,
        errorMessage: 'HTTP $code',
      );
    } on DioException catch (err) {
      stopwatch.stop();
      return ServerHealthResult(
        isConnected: false,
        testedUrl: target,
        endpoint: ApiEndpoints.health,
        latencyMs: stopwatch.elapsedMilliseconds,
        statusCode: err.response?.statusCode,
        errorMessage: err.message ?? err.type.name,
      );
    } finally {
      probeDio.close(force: true);
    }
  }
}

class _SwitchingAuthRepository implements AuthRepository {
  const _SwitchingAuthRepository(this._registry);
  final RepositoryRegistry _registry;

  @override
  Future<UserModel> register({
    required String name,
    required String phone,
    required String password,
    UserRole role = UserRole.borrower,
    String? location,
    String? paymentInfo,
    double? latitude,
    double? longitude,
  }) => _registry._activeAuth.register(
    name: name,
    phone: phone,
    password: password,
    role: role,
    location: location,
    paymentInfo: paymentInfo,
    latitude: latitude,
    longitude: longitude,
  );

  @override
  Future<UserModel> login({required String phone, required String password}) =>
      _registry._activeAuth.login(phone: phone, password: password);

  @override
  Future<UserModel?> getCurrentUser() => _registry._activeAuth.getCurrentUser();

  @override
  Future<UserModel> updateProfile({
    required String name,
    String? location,
    String? paymentInfo,
    double? latitude,
    double? longitude,
    bool clearCoordinates = false,
    String? shamCashImageUrl,
    bool clearShamCashImage = false,
  }) => _registry._activeAuth.updateProfile(
    name: name,
    location: location,
    paymentInfo: paymentInfo,
    latitude: latitude,
    longitude: longitude,
    clearCoordinates: clearCoordinates,
    shamCashImageUrl: shamCashImageUrl,
    clearShamCashImage: clearShamCashImage,
  );

  @override
  Future<void> logout() => _registry._activeAuth.logout();
}

class _SwitchingBooksRepository implements BooksRepository {
  const _SwitchingBooksRepository(this._registry);
  final RepositoryRegistry _registry;

  @override
  Future<List<CategoryModel>> getCategories() =>
      _registry._activeBooks.getCategories();

  @override
  Future<List<BookModel>> getBooks({int? categoryId, String? search}) =>
      _registry._activeBooks.getBooks(categoryId: categoryId, search: search);

  @override
  Future<BookModel> getBookById(int id) =>
      _registry._activeBooks.getBookById(id);

  @override
  Future<BookModel> addBook(BookFormPayload payload) =>
      _registry._activeBooks.addBook(payload);

  @override
  Future<BookModel> updateBook(int bookId, BookFormPayload payload) =>
      _registry._activeBooks.updateBook(bookId, payload);

  @override
  Future<BookModel> adjustStock(int bookId, int newQuantity) =>
      _registry._activeBooks.adjustStock(bookId, newQuantity);
}

class _SwitchingFavoritesRepository implements FavoritesRepository {
  const _SwitchingFavoritesRepository(this._registry);
  final RepositoryRegistry _registry;

  @override
  Future<List<BookModel>> getFavorites() =>
      _registry._activeFavorites.getFavorites();

  @override
  Future<bool> toggleFavorite(int bookId) =>
      _registry._activeFavorites.toggleFavorite(bookId);
}

class _SwitchingOrdersRepository implements OrdersRepository {
  const _SwitchingOrdersRepository(this._registry);
  final RepositoryRegistry _registry;

  @override
  Future<OrderModel> createOrder({
    required String location,
    required String paymentInfo,
    required List<OrderItemModel> items,
    OrderPaymentMethod paymentMethod = OrderPaymentMethod.cashOnDelivery,
    String? transactionReference,
    int? borrowerId,
    String? borrowerName,
    String? borrowerPhone,
  }) => _registry._activeOrders.createOrder(
    location: location,
    paymentInfo: paymentInfo,
    items: items,
    paymentMethod: paymentMethod,
    transactionReference: transactionReference,
    borrowerId: borrowerId,
    borrowerName: borrowerName,
    borrowerPhone: borrowerPhone,
  );

  @override
  Future<List<OrderModel>> getBorrowerOrders({int? borrowerId}) =>
      _registry._activeOrders.getBorrowerOrders(borrowerId: borrowerId);

  @override
  Future<OrderModel> getOrderById(int id) =>
      _registry._activeOrders.getOrderById(id);

  @override
  Future<OrderModel> updateOrderStatus({
    required int orderId,
    required OrderStatus status,
    bool asOwner = false,
  }) => _registry._activeOrders.updateOrderStatus(
    orderId: orderId,
    status: status,
    asOwner: asOwner,
  );

  @override
  Future<List<OrderModel>> getAllOwnerOrders({
    OrderStatus? status,
    PaymentStatus? paymentStatus,
  }) => _registry._activeOrders.getAllOwnerOrders(
    status: status,
    paymentStatus: paymentStatus,
  );

  @override
  Future<OrderModel> updatePaymentStatus(
    int orderId,
    PaymentStatus newPaymentStatus,
  ) => _registry._activeOrders.updatePaymentStatus(orderId, newPaymentStatus);
}

class _SwitchingNotificationsRepository implements NotificationsRepository {
  const _SwitchingNotificationsRepository(this._registry);
  final RepositoryRegistry _registry;

  @override
  Future<List<NotificationModel>> getNotifications({
    required UserRole role,
    int? userId,
  }) => _registry._activeNotifications.getNotifications(
    role: role,
    userId: userId,
  );

  @override
  Future<NotificationModel> markAsRead(int id) =>
      _registry._activeNotifications.markAsRead(id);

  @override
  Future<void> markAllAsRead({required UserRole role}) =>
      _registry._activeNotifications.markAllAsRead(role: role);

  @override
  Future<List<NotificationModel>> checkDeadlineReminders({
    required UserRole role,
    int? userId,
  }) => _registry._activeNotifications.checkDeadlineReminders(
    role: role,
    userId: userId,
  );
}

class _SwitchingReportsRepository implements ReportsRepository {
  const _SwitchingReportsRepository(this._registry);
  final RepositoryRegistry _registry;

  @override
  Future<LibraryReportSummary> getReportSummary({
    required ReportDateRange range,
    required UserRole role,
    int? userId,
  }) => _registry._activeReports.getReportSummary(
    range: range,
    role: role,
    userId: userId,
  );
}
