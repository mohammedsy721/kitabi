import 'package:equatable/equatable.dart';

import '../../../../core/utils/json_parsers.dart';
import 'order_enums.dart';
import 'order_item_model.dart';

/// Immutable borrowing order domain model aligned with Laravel REST API payloads.
class OrderModel extends Equatable {
  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.borrowerId,
    required this.borrowerName,
    required this.borrowerPhone,
    required this.location,
    required this.paymentInfo,
    this.paymentMethod = OrderPaymentMethod.cashOnDelivery,
    this.transactionReference,
    required this.status,
    this.rejectionReason,
    required this.paymentStatus,
    this.stockDeducted = false,
    required this.items,
    required this.totalPrice,
    required this.createdAt,
  });

  final int id;
  final String orderNumber;
  final int borrowerId;
  final String borrowerName;
  final String borrowerPhone;
  final String location;
  final String paymentInfo;
  final OrderPaymentMethod paymentMethod;
  final String? transactionReference;
  final OrderStatus status;
  final String? rejectionReason;
  final PaymentStatus paymentStatus;

  /// Whether the customer attached a Sham Cash transfer operation reference.
  bool get hasTransactionReference =>
      transactionReference != null && transactionReference!.trim().isNotEmpty;

  bool get isRejected => status == OrderStatus.rejected;
  bool get hasRejectionReason =>
      rejectionReason != null && rejectionReason!.trim().isNotEmpty;

  /// Safeguard flag ensuring stock is deducted at most once when an order
  /// transitions to [OrderStatus.sent].
  final bool stockDeducted;

  final List<OrderItemModel> items;
  final double totalPrice;
  final DateTime createdAt;

  /// Sum of quantities across all books in this order.
  int get totalBooksCount =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);

  bool get isArchived =>
      status == OrderStatus.received || status == OrderStatus.rejected;
  bool get isActive =>
      status == OrderStatus.preparing || status == OrderStatus.sent;

  /// Nearest upcoming (or earliest) return date across all order items.
  DateTime? get nearestReturnDate {
    if (items.isEmpty) return null;
    var earliest = items.first.returnDate;
    for (final item in items.skip(1)) {
      if (item.returnDate.isBefore(earliest)) {
        earliest = item.returnDate;
      }
    }
    return earliest;
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawBorrower = json['borrower'] ?? json['user'];
    final borrowerMap = rawBorrower is Map
        ? Map<String, dynamic>.from(rawBorrower)
        : null;

    final rawItems = json['items'];
    final parsedItems = <OrderItemModel>[];
    if (rawItems is List) {
      for (final entry in rawItems) {
        if (entry is Map) {
          parsedItems.add(
            OrderItemModel.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    final parsedId = JsonParsers.parseInt(json['id']);
    final rawOrderNumber =
        (json['order_number'] ?? json['orderNumber'])?.toString().trim();
    final computedTotal = parsedItems.fold<double>(
      0,
      (sum, item) => sum + item.lineTotal,
    );
    final rawTotal = json['total_price'] ?? json['totalPrice'];

    final parsedCreatedAt = JsonParsers.parseDateTime(
      json['created_at'] ?? json['createdAt'],
    );
    final rawPaymentInfo =
        (json['payment_info'] ?? json['paymentInfo'])?.toString().trim() ?? '';
    final parsedPaymentMethod = OrderPaymentMethod.fromValue(
      json['payment_method'] ?? json['paymentMethod'],
      fallbackPaymentInfo: rawPaymentInfo,
    );
    final rawTransactionRef =
        (json['transaction_reference'] ??
                json['transactionReference'] ??
                json['operation_number'])
            ?.toString()
            .trim();

    return OrderModel(
      id: parsedId,
      orderNumber: (rawOrderNumber != null && rawOrderNumber.isNotEmpty)
          ? rawOrderNumber
          : 'KTB-${1000 + parsedId}',
      borrowerId: JsonParsers.parseInt(
        json['borrower_id'] ?? json['borrowerId'] ?? borrowerMap?['id'],
      ),
      borrowerName:
          (json['borrower_name'] ??
                  json['borrowerName'] ??
                  borrowerMap?['name'])
              ?.toString()
              .trim() ??
          '',
      borrowerPhone:
          (json['borrower_phone'] ??
                  json['borrowerPhone'] ??
                  borrowerMap?['phone'])
              ?.toString()
              .trim() ??
          '',
      location: (json['location'])?.toString().trim() ?? '',
      paymentInfo: rawPaymentInfo,
      paymentMethod: parsedPaymentMethod,
      transactionReference:
          (rawTransactionRef == null || rawTransactionRef.isEmpty)
              ? null
              : rawTransactionRef,
      status: OrderStatus.fromValue(json['status']),
      rejectionReason: () {
        final raw =
            (json['rejection_reason'] ?? json['rejectionReason'])
                ?.toString()
                .trim();
        return (raw == null || raw.isEmpty) ? null : raw;
      }(),
      paymentStatus: PaymentStatus.fromValue(
        json['payment_status'] ?? json['paymentStatus'],
      ),
      stockDeducted: JsonParsers.parseBool(
        json['stock_deducted'] ?? json['stockDeducted'],
      ),
      items: List<OrderItemModel>.unmodifiable(parsedItems),
      totalPrice: rawTotal != null
          ? JsonParsers.parseDouble(rawTotal)
          : computedTotal,
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'order_number': orderNumber,
      'borrower_id': borrowerId,
      'borrower_name': borrowerName,
      'borrower_phone': borrowerPhone,
      'location': location,
      'payment_info': paymentInfo,
      'payment_method': paymentMethod.apiValue,
      'transaction_reference': ?transactionReference,
      'status': status.apiValue,
      'rejection_reason': ?rejectionReason,
      'payment_status': paymentStatus.apiValue,
      'stock_deducted': stockDeducted,
      'items': items.map((item) => item.toJson()).toList(),
      'total_price': totalPrice,
      'created_at': createdAt.toIso8601String(),
    };
  }

  OrderModel copyWith({
    int? id,
    String? orderNumber,
    int? borrowerId,
    String? borrowerName,
    String? borrowerPhone,
    String? location,
    String? paymentInfo,
    OrderPaymentMethod? paymentMethod,
    String? transactionReference,
    OrderStatus? status,
    String? rejectionReason,
    bool clearRejectionReason = false,
    PaymentStatus? paymentStatus,
    bool? stockDeducted,
    List<OrderItemModel>? items,
    double? totalPrice,
    DateTime? createdAt,
  }) {
    return OrderModel(
      id: id ?? this.id,
      orderNumber: orderNumber ?? this.orderNumber,
      borrowerId: borrowerId ?? this.borrowerId,
      borrowerName: borrowerName ?? this.borrowerName,
      borrowerPhone: borrowerPhone ?? this.borrowerPhone,
      location: location ?? this.location,
      paymentInfo: paymentInfo ?? this.paymentInfo,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      transactionReference: transactionReference ?? this.transactionReference,
      status: status ?? this.status,
      rejectionReason: clearRejectionReason
          ? null
          : (rejectionReason ?? this.rejectionReason),
      paymentStatus: paymentStatus ?? this.paymentStatus,
      stockDeducted: stockDeducted ?? this.stockDeducted,
      items: items ?? this.items,
      totalPrice: totalPrice ?? this.totalPrice,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    orderNumber,
    borrowerId,
    borrowerName,
    borrowerPhone,
    location,
    paymentInfo,
    paymentMethod,
    transactionReference,
    status,
    rejectionReason,
    paymentStatus,
    stockDeducted,
    items,
    totalPrice,
    createdAt,
  ];
}
