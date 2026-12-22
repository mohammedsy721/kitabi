import 'package:equatable/equatable.dart';

import '../../data/models/order_enums.dart';
import '../../data/models/order_item_model.dart';
import '../../data/models/order_model.dart';

/// Immutable state for the Borrower's active borrowing basket.
class BorrowCartState extends Equatable {
  const BorrowCartState({
    this.items = const <OrderItemModel>[],
    this.selectedPaymentMethod = OrderPaymentMethod.cashOnDelivery,
    this.transactionReference = '',
    this.isSubmitting = false,
    this.errorMessage,
    this.lastCreatedOrder,
  });

  final List<OrderItemModel> items;
  final OrderPaymentMethod selectedPaymentMethod;
  final String transactionReference;
  final bool isSubmitting;
  final String? errorMessage;
  final OrderModel? lastCreatedOrder;

  int get totalCount => items.fold<int>(0, (sum, item) => sum + item.quantity);

  double get totalPrice =>
      items.fold<double>(0, (sum, item) => sum + item.lineTotal);

  bool get isEmpty => items.isEmpty;

  bool containsBook(int bookId) => items.any((item) => item.bookId == bookId);

  BorrowCartState copyWith({
    List<OrderItemModel>? items,
    OrderPaymentMethod? selectedPaymentMethod,
    String? transactionReference,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    OrderModel? lastCreatedOrder,
    bool clearLastCreatedOrder = false,
  }) {
    return BorrowCartState(
      items: items ?? this.items,
      selectedPaymentMethod:
          selectedPaymentMethod ?? this.selectedPaymentMethod,
      transactionReference: transactionReference ?? this.transactionReference,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastCreatedOrder: clearLastCreatedOrder
          ? null
          : (lastCreatedOrder ?? this.lastCreatedOrder),
    );
  }

  @override
  List<Object?> get props => [
    items,
    selectedPaymentMethod,
    transactionReference,
    isSubmitting,
    errorMessage,
    lastCreatedOrder,
  ];
}
