import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../models/order_enums.dart';
import '../models/order_item_model.dart';
import '../models/order_model.dart';
import 'orders_repository.dart';

/// Production Laravel Sanctum REST API implementation of [OrdersRepository].
class RemoteOrdersRepository implements OrdersRepository {
  RemoteOrdersRepository({required DioClient dioClient})
    : _dioClient = dioClient;

  final DioClient _dioClient;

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
    final trimmedRef = transactionReference?.trim();
    final response = await _dioClient.post<dynamic>(
      ApiEndpoints.createOrder,
      data: <String, dynamic>{
        'location': location.trim(),
        'payment_info': paymentInfo.trim(),
        'payment_method': paymentMethod.apiValue,
        if (trimmedRef != null && trimmedRef.isNotEmpty)
          'transaction_reference': trimmedRef,
        'items': items.map((item) => item.toCreatePayload()).toList(),
      },
    );

    return OrderModel.fromJson(
      extractData(response.data, fallbackKey: 'order'),
    );
  }

  @override
  Future<List<OrderModel>> getBorrowerOrders({int? borrowerId}) async {
    final response = await _dioClient.get<dynamic>(ApiEndpoints.orders);
    final rawList = extractList(response.data, fallbackKey: 'orders');
    return rawList.map(OrderModel.fromJson).toList();
  }

  @override
  Future<OrderModel> getOrderById(int id) async {
    final response = await _dioClient.get<dynamic>(ApiEndpoints.orderDetail(id));
    return OrderModel.fromJson(
      extractData(response.data, fallbackKey: 'order'),
    );
  }

  @override
  Future<OrderModel> updateOrderStatus({
    required int orderId,
    required OrderStatus status,
    bool asOwner = false,
  }) async {
    final endpoint = asOwner
        ? ApiEndpoints.ownerOrderStatus(orderId)
        : ApiEndpoints.updateOrderStatus(orderId);
    final response = await _dioClient.patch<dynamic>(
      endpoint,
      data: <String, dynamic>{'status': status.apiValue},
    );

    return OrderModel.fromJson(
      extractData(response.data, fallbackKey: 'order'),
    );
  }

  @override
  Future<List<OrderModel>> getAllOwnerOrders({
    OrderStatus? status,
    PaymentStatus? paymentStatus,
  }) async {
    final response = await _dioClient.get<dynamic>(
      ApiEndpoints.ownerOrders,
      queryParameters: <String, dynamic>{
        if (status != null) 'status': status.apiValue,
        if (paymentStatus != null) 'payment_status': paymentStatus.apiValue,
      },
    );
    final rawList = extractList(response.data, fallbackKey: 'orders');
    return rawList.map(OrderModel.fromJson).toList();
  }

  @override
  Future<OrderModel> updatePaymentStatus(
    int orderId,
    PaymentStatus newPaymentStatus,
  ) async {
    final response = await _dioClient.patch<dynamic>(
      ApiEndpoints.ownerOrderPaymentStatus(orderId),
      data: <String, dynamic>{'payment_status': newPaymentStatus.apiValue},
    );

    return OrderModel.fromJson(
      extractData(response.data, fallbackKey: 'order'),
    );
  }

  @override
  Future<void> cancelOrder(int orderId) async {
    await _dioClient.post<dynamic>(ApiEndpoints.cancelOrder(orderId));
  }

  @override
  Future<OrderModel> rejectOrder(int orderId, {String? reason}) async {
    final trimmed = reason?.trim();
    final response = await _dioClient.post<dynamic>(
      ApiEndpoints.ownerRejectOrder(orderId),
      data: <String, dynamic>{
        if (trimmed != null && trimmed.isNotEmpty) 'reason': trimmed,
      },
    );
    return OrderModel.fromJson(
      extractData(response.data, fallbackKey: 'order'),
    );
  }
}
