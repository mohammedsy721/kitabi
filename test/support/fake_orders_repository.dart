import 'package:kitabi/core/config/app_config.dart';
import 'package:kitabi/core/localization/app_localizations.dart';
import 'package:kitabi/core/network/api_exception.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/features/orders/data/models/order_enums.dart';
import 'package:kitabi/features/orders/data/models/order_item_model.dart';
import 'package:kitabi/features/orders/data/models/order_model.dart';
import 'package:kitabi/features/orders/data/repositories/orders_repository.dart';

import 'test_memory_store.dart';

/// In-memory mock implementation of [OrdersRepository] backed by [MockDatabase].
///
/// Enforces the critical business rule that transitioning an order to
/// [OrderStatus.sent] deducts book stock quantities in [MockDatabase] strictly
/// once (`stockDeducted == false -> true`) after validating availability.
class MockOrdersRepository implements OrdersRepository {
  MockOrdersRepository({
    MockDatabase? database,
    LocaleCodeProvider? localeProvider,
    this.simulatedDelay = const Duration(milliseconds: 400),
  }) : _database = database ?? MockDatabase.instance,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode);

  final MockDatabase _database;
  final LocaleCodeProvider _localeProvider;
  final Duration simulatedDelay;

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
  }) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    if (items.isEmpty) {
      throw ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_validation',
        ),
      );
    }

    // Validate stock availability for every requested item against MockDatabase.
    final bookMapById = <int, Map<String, dynamic>>{
      for (final book in _database.books.value) (book['id'] as int): book,
    };

    for (final item in items) {
      final bookMap = bookMapById[item.bookId];
      final available = _parseInt(bookMap?['available_quantity']);
      if (bookMap == null || available < item.quantity) {
        throw ApiException(
          type: ApiErrorType.validation,
          statusCode: 422,
          message: _insufficientStockMessage(item.bookTitle),
        );
      }
    }

    final activeUser = _database.currentUser.value;
    final resolvedBorrowerId =
        borrowerId ?? _parseInt(activeUser?['id'], fallback: 1);
    final resolvedBorrowerName =
        (borrowerName?.trim().isNotEmpty == true
            ? borrowerName!.trim()
            : activeUser?['name']?.toString().trim()) ??
        'أحمد القارئ / Ahmad Reader';
    final resolvedBorrowerPhone =
        (borrowerPhone?.trim().isNotEmpty == true
            ? borrowerPhone!.trim()
            : activeUser?['phone']?.toString().trim()) ??
        '0911111111';

    final nextOrderId =
        _database.orders.value.fold<int>(
          0,
          (maxId, record) =>
              _parseInt(record['id']) > maxId ? _parseInt(record['id']) : maxId,
        ) +
        1;

    var nextItemId =
        _database.orders.value.fold<int>(0, (maxItemId, orderRecord) {
          final orderItems = orderRecord['items'];
          if (orderItems is! List) return maxItemId;
          var localMax = maxItemId;
          for (final rawItem in orderItems) {
            if (rawItem is Map) {
              final candidate = _parseInt(rawItem['id']);
              if (candidate > localMax) localMax = candidate;
            }
          }
          return localMax;
        }) +
        1;

    final persistedItems = items
        .map((item) => item.copyWith(id: nextItemId++))
        .toList(growable: false);

    final totalPrice = persistedItems.fold<double>(
      0,
      (sum, item) => sum + item.lineTotal,
    );

    final trimmedRef = transactionReference?.trim();

    final order = OrderModel(
      id: nextOrderId,
      orderNumber: 'KTB-${1000 + nextOrderId}',
      borrowerId: resolvedBorrowerId,
      borrowerName: resolvedBorrowerName,
      borrowerPhone: resolvedBorrowerPhone,
      location: location.trim(),
      paymentInfo: paymentInfo.trim(),
      paymentMethod: paymentMethod,
      transactionReference:
          (trimmedRef == null || trimmedRef.isEmpty) ? null : trimmedRef,
      status: OrderStatus.preparing,
      paymentStatus: PaymentStatus.unpaid,
      stockDeducted: false,
      items: List<OrderItemModel>.unmodifiable(persistedItems),
      totalPrice: totalPrice,
      createdAt: DateTime.now(),
    );

    _database.orders.value = <Map<String, dynamic>>[
      order.toJson(),
      ..._database.orders.value,
    ];

    // Step 6: Immediately alert Library Owner & refresh Borrower return reminders.
    _database.addOwnerNewOrderNotification(
      orderId: order.id,
      orderNumber: order.orderNumber,
      borrowerName: order.borrowerName,
      totalBooksCount: order.totalBooksCount,
    );
    _database.syncBorrowerReturnReminders(borrowerId: order.borrowerId);

    return order;
  }

  @override
  Future<List<OrderModel>> getBorrowerOrders({int? borrowerId}) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final effectiveBorrowerId =
        borrowerId ??
        (_database.currentUser.value != null
            ? _parseInt(_database.currentUser.value!['id'])
            : null);

    final orders = _database.orders.value
        .map((record) => OrderModel.fromJson(record))
        .where(
          (order) =>
              effectiveBorrowerId == null ||
              order.borrowerId == effectiveBorrowerId,
        )
        .toList();

    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  @override
  Future<OrderModel> getOrderById(int id) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    for (final record in _database.orders.value) {
      final order = OrderModel.fromJson(record);
      if (order.id == id) {
        return order;
      }
    }

    throw ApiException(
      type: ApiErrorType.notFound,
      statusCode: 404,
      message: AppLocalizations.translateForLocale(
        _localeProvider(),
        'order_details_not_found',
      ),
    );
  }

  @override
  Future<OrderModel> updateOrderStatus({
    required int orderId,
    required OrderStatus status,
    bool asOwner = false,
  }) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final currentOrders = _database.orders.value;
    final targetIndex = currentOrders.indexWhere(
      (record) => _parseInt(record['id']) == orderId,
    );

    if (targetIndex == -1) {
      throw ApiException(
        type: ApiErrorType.notFound,
        statusCode: 404,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'order_details_not_found',
        ),
      );
    }

    final existingOrder = OrderModel.fromJson(currentOrders[targetIndex]);
    var nextStockDeducted = existingOrder.stockDeducted;

    // Critical Business Rule: Deduct stock strictly once when entering `sent`
    // using the centralized atomic helper on MockDatabase.
    if (status == OrderStatus.sent && !existingOrder.stockDeducted) {
      _database.deductStockForOrderItems(
        existingOrder.items
            .map(
              (item) => (
                bookId: item.bookId,
                bookTitle: item.bookTitle,
                quantity: item.quantity,
              ),
            )
            .toList(growable: false),
        insufficientStockExceptionBuilder: (title) => ApiException(
          type: ApiErrorType.validation,
          statusCode: 422,
          message: _insufficientStockMessage(title),
        ),
      );
      nextStockDeducted = true;
    }

    final updatedOrder = existingOrder.copyWith(
      status: status,
      stockDeducted: nextStockDeducted,
    );

    final updatedOrders = <Map<String, dynamic>>[...currentOrders];
    updatedOrders[targetIndex] = updatedOrder.toJson();
    _database.orders.value = updatedOrders;

    return updatedOrder;
  }

  @override
  Future<List<OrderModel>> getAllOwnerOrders({
    OrderStatus? status,
    PaymentStatus? paymentStatus,
  }) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final orders = _database.orders.value
        .map((record) => OrderModel.fromJson(record))
        .where((order) {
          if (status != null && order.status != status) return false;
          if (paymentStatus != null && order.paymentStatus != paymentStatus) {
            return false;
          }
          return true;
        })
        .toList();

    orders.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return orders;
  }

  @override
  Future<OrderModel> updatePaymentStatus(
    int orderId,
    PaymentStatus newPaymentStatus,
  ) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final currentOrders = _database.orders.value;
    final targetIndex = currentOrders.indexWhere(
      (record) => _parseInt(record['id']) == orderId,
    );

    if (targetIndex == -1) {
      throw ApiException(
        type: ApiErrorType.notFound,
        statusCode: 404,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'order_details_not_found',
        ),
      );
    }

    final existingOrder = OrderModel.fromJson(currentOrders[targetIndex]);
    final updatedOrder = existingOrder.copyWith(
      paymentStatus: newPaymentStatus,
    );

    final updatedOrders = <Map<String, dynamic>>[...currentOrders];
    updatedOrders[targetIndex] = updatedOrder.toJson();
    _database.orders.value = updatedOrders;

    return updatedOrder;
  }

  @override
  Future<void> cancelOrder(int orderId) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final index = _database.orders.value.indexWhere((o) => o['id'] == orderId);
    if (index == -1) {
      throw ApiException(
        type: ApiErrorType.notFound,
        statusCode: 404,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'order_details_not_found',
        ),
      );
    }

    final existing = OrderModel.fromJson(_database.orders.value[index]);
    if (existing.status != OrderStatus.preparing || existing.stockDeducted) {
      throw ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'orders_cancel_not_allowed',
        ),
      );
    }

    _database.orders.value = _database.orders.value
        .where((o) => o['id'] != orderId)
        .toList();
  }

  @override
  Future<OrderModel> rejectOrder(int orderId, {String? reason}) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final currentOrders = _database.orders.value;
    final targetIndex = currentOrders.indexWhere(
      (record) => _parseInt(record['id']) == orderId,
    );

    if (targetIndex == -1) {
      throw ApiException(
        type: ApiErrorType.notFound,
        statusCode: 404,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'order_details_not_found',
        ),
      );
    }

    final existing = OrderModel.fromJson(currentOrders[targetIndex]);
    if (existing.status == OrderStatus.received || existing.isRejected) {
      throw ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_validation',
        ),
      );
    }

    if (existing.stockDeducted) {
      final restoredBooks = _database.books.value
          .map((book) => Map<String, dynamic>.from(book))
          .toList();
      for (final item in existing.items) {
        for (final book in restoredBooks) {
          if (_parseInt(book['id']) == item.bookId) {
            book['available_quantity'] =
                _parseInt(book['available_quantity']) + item.quantity;
          }
        }
      }
      _database.books.value = restoredBooks;
    }

    final trimmedReason = reason?.trim();
    final updatedOrder = existing.copyWith(
      status: OrderStatus.rejected,
      rejectionReason: (trimmedReason == null || trimmedReason.isEmpty)
          ? null
          : trimmedReason,
      clearRejectionReason: trimmedReason == null || trimmedReason.isEmpty,
      stockDeducted: false,
    );

    final updatedOrders = <Map<String, dynamic>>[...currentOrders];
    updatedOrders[targetIndex] = updatedOrder.toJson();
    _database.orders.value = updatedOrders;

    return updatedOrder;
  }

  String _insufficientStockMessage(String title) {
    final template = AppLocalizations.translateForLocale(
      _localeProvider(),
      'error_insufficient_stock',
    );
    return template.replaceAll('{title}', title);
  }

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
