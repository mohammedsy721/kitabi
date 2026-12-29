import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

import '../../features/auth/data/models/password_reset_models.dart';
import '../../features/auth/data/models/user_model.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/auth/data/repositories/remote_auth_repository.dart';
import '../../features/books/data/models/book_form_payload.dart';
import '../../features/books/data/models/book_model.dart';
import '../../features/books/data/models/category_model.dart';
import '../../features/books/data/repositories/books_repository.dart';
import '../../features/books/data/repositories/remote_books_repository.dart';
import '../../features/favorites/data/repositories/favorites_repository.dart';
import '../../features/notifications/data/models/notification_model.dart';
import '../../features/notifications/data/repositories/notifications_repository.dart';
import '../../features/notifications/data/repositories/remote_notifications_repository.dart';
import '../../features/orders/data/models/order_enums.dart';
import '../../features/orders/data/models/order_item_model.dart';
import '../../features/orders/data/models/order_model.dart';
import '../../features/orders/data/repositories/orders_repository.dart';
import '../../features/orders/data/repositories/remote_orders_repository.dart';
import '../../features/reports/data/models/report_models.dart';
import '../../features/reports/data/repositories/remote_reports_repository.dart';
import '../../features/reports/data/repositories/reports_repository.dart';
import '../../features/wallet/data/models/wallet_models.dart';
import '../../features/wallet/data/repositories/remote_wallet_repository.dart';
import '../../features/wallet/data/repositories/wallet_repository.dart';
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

/// Centralized runtime registry wiring all 6 domain repositories directly to
/// the live Laravel Sanctum REST API with runtime server URL configuration and
/// health probing.
class RepositoryRegistry {
  RepositoryRegistry({
    required DioClient dioClient,
    required LocaleCodeProvider localeProvider,
    String? initialBaseUrl,
    AuthRepository? authOverride,
    BooksRepository? booksOverride,
    FavoritesRepository? favoritesOverride,
    OrdersRepository? ordersOverride,
    NotificationsRepository? notificationsOverride,
    ReportsRepository? reportsOverride,
    WalletRepository? walletOverride,
    ServerHealthProbe? customHealthProbe,
  }) : _dioClient = dioClient,
       _localeProvider = localeProvider,
       _baseUrl = AppConfig.normalizeApiBaseUrl(
         initialBaseUrl ?? dioClient.baseUrl,
       ),
       _authOverride = authOverride,
       _booksOverride = booksOverride,
       _favoritesOverride = favoritesOverride,
       _ordersOverride = ordersOverride,
       _notificationsOverride = notificationsOverride,
       _reportsOverride = reportsOverride,
       _walletOverride = walletOverride,
       _customHealthProbe = customHealthProbe {
    AppConfig.activeBaseUrl = _baseUrl;
    _dioClient.updateBaseUrl(_baseUrl);

    _remoteAuth = RemoteAuthRepository(dioClient: _dioClient);
    _remoteBooks = RemoteBooksRepository(dioClient: _dioClient);
    _remoteFavorites = RemoteFavoritesRepository(dioClient: _dioClient);
    _remoteOrders = RemoteOrdersRepository(dioClient: _dioClient);
    _remoteNotifications = RemoteNotificationsRepository(dioClient: _dioClient);
    _remoteReports = RemoteReportsRepository(dioClient: _dioClient);
    _remoteWallet = RemoteWalletRepository(dioClient: _dioClient);

    authRepository = _LiveAuthRepositoryProxy(this);
    booksRepository = _LiveBooksRepositoryProxy(this);
    favoritesRepository = _LiveFavoritesRepositoryProxy(this);
    ordersRepository = _LiveOrdersRepositoryProxy(this);
    notificationsRepository = _LiveNotificationsRepositoryProxy(this);
    reportsRepository = _LiveReportsRepositoryProxy(this);
    walletRepository = _LiveWalletRepositoryProxy(this);
  }

  final DioClient _dioClient;
  final LocaleCodeProvider _localeProvider;
  final AuthRepository? _authOverride;
  final BooksRepository? _booksOverride;
  final FavoritesRepository? _favoritesOverride;
  final OrdersRepository? _ordersOverride;
  final NotificationsRepository? _notificationsOverride;
  final ReportsRepository? _reportsOverride;
  final WalletRepository? _walletOverride;
  final ServerHealthProbe? _customHealthProbe;

  late final RemoteAuthRepository _remoteAuth;
  late final RemoteBooksRepository _remoteBooks;
  late final RemoteFavoritesRepository _remoteFavorites;
  late final RemoteOrdersRepository _remoteOrders;
  late final RemoteNotificationsRepository _remoteNotifications;
  late final RemoteReportsRepository _remoteReports;
  late final RemoteWalletRepository _remoteWallet;

  final String _baseUrl;

  final ValueNotifier<int> _changes = ValueNotifier<int>(0);
  ValueListenable<int> get changes => _changes;

  String get baseUrl => _baseUrl;
  DioClient get dioClient => _dioClient;

  void dispose() {
    _changes.dispose();
  }

  late final AuthRepository authRepository;
  late final BooksRepository booksRepository;
  late final FavoritesRepository favoritesRepository;
  late final OrdersRepository ordersRepository;
  late final NotificationsRepository notificationsRepository;
  late final ReportsRepository reportsRepository;
  late final WalletRepository walletRepository;

  AuthRepository get _activeAuth => _authOverride ?? _remoteAuth;
  BooksRepository get _activeBooks => _booksOverride ?? _remoteBooks;
  FavoritesRepository get _activeFavorites =>
      _favoritesOverride ?? _remoteFavorites;
  OrdersRepository get _activeOrders => _ordersOverride ?? _remoteOrders;
  NotificationsRepository get _activeNotifications =>
      _notificationsOverride ?? _remoteNotifications;
  ReportsRepository get _activeReports => _reportsOverride ?? _remoteReports;
  WalletRepository get _activeWallet => _walletOverride ?? _remoteWallet;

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

class _LiveAuthRepositoryProxy implements AuthRepository {
  const _LiveAuthRepositoryProxy(this._registry);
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
  Future<OtpRequestResult> requestRegistrationOtp({
    required String name,
    required String phone,
    required String password,
  }) => _registry._activeAuth.requestRegistrationOtp(
    name: name,
    phone: phone,
    password: password,
  );

  @override
  Future<UserModel> verifyRegistrationOtp({
    required String name,
    required String phone,
    required String password,
    required String otp,
  }) => _registry._activeAuth.verifyRegistrationOtp(
    name: name,
    phone: phone,
    password: password,
    otp: otp,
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
  Future<OtpRequestResult> requestPasswordResetOtp({required String phone}) =>
      _registry._activeAuth.requestPasswordResetOtp(phone: phone);

  @override
  Future<OtpVerificationResult> verifyPasswordResetOtp({
    required String phone,
    required String otp,
  }) => _registry._activeAuth.verifyPasswordResetOtp(phone: phone, otp: otp);

  @override
  Future<void> resetPassword({
    required String phone,
    required String otp,
    required String newPassword,
    String? resetToken,
  }) => _registry._activeAuth.resetPassword(
    phone: phone,
    otp: otp,
    newPassword: newPassword,
    resetToken: resetToken,
  );

  @override
  Future<void> logout() => _registry._activeAuth.logout();
}

class _LiveBooksRepositoryProxy implements BooksRepository {
  const _LiveBooksRepositoryProxy(this._registry);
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

class _LiveFavoritesRepositoryProxy implements FavoritesRepository {
  const _LiveFavoritesRepositoryProxy(this._registry);
  final RepositoryRegistry _registry;

  @override
  Future<List<BookModel>> getFavorites() =>
      _registry._activeFavorites.getFavorites();

  @override
  Future<bool> toggleFavorite(int bookId) =>
      _registry._activeFavorites.toggleFavorite(bookId);
}

class _LiveOrdersRepositoryProxy implements OrdersRepository {
  const _LiveOrdersRepositoryProxy(this._registry);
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

  @override
  Future<void> cancelOrder(int orderId) =>
      _registry._activeOrders.cancelOrder(orderId);

  @override
  Future<OrderModel> rejectOrder(int orderId, {String? reason}) =>
      _registry._activeOrders.rejectOrder(orderId, reason: reason);
}

class _LiveNotificationsRepositoryProxy implements NotificationsRepository {
  const _LiveNotificationsRepositoryProxy(this._registry);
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
  Future<NotificationModel> markAsRead(String id) =>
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

class _LiveReportsRepositoryProxy implements ReportsRepository {
  const _LiveReportsRepositoryProxy(this._registry);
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

class _LiveWalletRepositoryProxy implements WalletRepository {
  const _LiveWalletRepositoryProxy(this._registry);
  final RepositoryRegistry _registry;

  @override
  Future<WalletSummaryModel> getWalletSummary() =>
      _registry._activeWallet.getWalletSummary();

  @override
  Future<WalletTopupRequestModel> submitTopupRequest({
    required double amount,
    required String transferReference,
    String? notes,
  }) => _registry._activeWallet.submitTopupRequest(
    amount: amount,
    transferReference: transferReference,
    notes: notes,
  );

  @override
  Future<OwnerWalletRequestsResponse> getOwnerTopupRequests({
    WalletTopupStatus? status,
  }) => _registry._activeWallet.getOwnerTopupRequests(status: status);

  @override
  Future<WalletTopupRequestModel> approveTopupRequest(int requestId) =>
      _registry._activeWallet.approveTopupRequest(requestId);

  @override
  Future<WalletTopupRequestModel> rejectTopupRequest(
    int requestId, {
    String? reason,
  }) => _registry._activeWallet.rejectTopupRequest(requestId, reason: reason);
}
