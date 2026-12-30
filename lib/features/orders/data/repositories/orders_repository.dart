// واجهة مستودع الطلبات

import '../models/order_enums.dart';
import '../models/order_item_model.dart';
import '../models/order_model.dart';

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

  Future<void> cancelOrder(int orderId);

  Future<OrderModel> rejectOrder(int orderId, {String? reason});
}
