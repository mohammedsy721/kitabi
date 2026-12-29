import '../models/order_enums.dart';
import '../models/order_item_model.dart';
import '../models/order_model.dart';

/// Borrowing orders repository contract shared by mock and Laravel Sanctum
/// remote implementations.
abstract interface class OrdersRepository {
  Future<OrderModel> createOrder({
    required String location,
    required String paymentInfo,
    required List<OrderItemModel> items,
    OrderPaymentMethod paymentMethod = OrderPaymentMethod.cashOnDelivery,
    String? transactionReference,
    int? borrowerId,
    String? borrowerName,
    String? borrowerPhone,
  });

  Future<List<OrderModel>> getBorrowerOrders({int? borrowerId});

  Future<OrderModel> getOrderById(int id);

  Future<OrderModel> updateOrderStatus({
    required int orderId,
    required OrderStatus status,
    bool asOwner = false,
  });

  Future<List<OrderModel>> getAllOwnerOrders({
    OrderStatus? status,
    PaymentStatus? paymentStatus,
  });

  Future<OrderModel> updatePaymentStatus(
    int orderId,
    PaymentStatus newPaymentStatus,
  );

  /// Cancels a pending (`preparing`) borrowing order before the library owner
  /// approves/dispatches it (`POST /api/orders/{id}/cancel`).
  Future<void> cancelOrder(int orderId);

  /// Rejects a borrowing order as the Library Owner with an optional reason
  /// shown to the customer (`POST /api/owner/orders/{id}/reject`).
  Future<OrderModel> rejectOrder(int orderId, {String? reason});
}
