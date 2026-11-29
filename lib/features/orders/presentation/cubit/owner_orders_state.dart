import 'package:equatable/equatable.dart';

import '../../data/models/order_enums.dart';
import '../../data/models/order_model.dart';

/// States emitted by [OwnerOrdersCubit].
sealed class OwnerOrdersState extends Equatable {
  const OwnerOrdersState();

  List<OrderModel> get orders => const <OrderModel>[];

  OrderStatus? get statusFilter => null;

  PaymentStatus? get paymentFilter => null;

  @override
  List<Object?> get props => [];
}

final class OwnerOrdersInitial extends OwnerOrdersState {
  const OwnerOrdersInitial();
}

final class OwnerOrdersLoading extends OwnerOrdersState {
  const OwnerOrdersLoading({
    this.orders = const <OrderModel>[],
    this.statusFilter,
    this.paymentFilter,
  });

  @override
  final List<OrderModel> orders;

  @override
  final OrderStatus? statusFilter;

  @override
  final PaymentStatus? paymentFilter;

  @override
  List<Object?> get props => [orders, statusFilter, paymentFilter];
}

final class OwnerOrdersLoaded extends OwnerOrdersState {
  const OwnerOrdersLoaded({
    required this.orders,
    this.statusFilter,
    this.paymentFilter,
    this.updatingOrderId,
    this.updatingPaymentOrderId,
    this.actionError,
    this.actionSuccess,
    this.isRefreshing = false,
  });

  @override
  final List<OrderModel> orders;

  @override
  final OrderStatus? statusFilter;

  @override
  final PaymentStatus? paymentFilter;

  final int? updatingOrderId;
  final int? updatingPaymentOrderId;
  final String? actionError;
  final String? actionSuccess;
  final bool isRefreshing;

  bool get hasActiveFilters => statusFilter != null || paymentFilter != null;

  OrderModel? findOrderById(int id) {
    for (final order in orders) {
      if (order.id == id) return order;
    }
    return null;
  }

  OwnerOrdersLoaded copyWith({
    List<OrderModel>? orders,
    OrderStatus? statusFilter,
    bool clearStatusFilter = false,
    PaymentStatus? paymentFilter,
    bool clearPaymentFilter = false,
    int? updatingOrderId,
    bool clearUpdatingOrderId = false,
    int? updatingPaymentOrderId,
    bool clearUpdatingPaymentOrderId = false,
    String? actionError,
    bool clearActionError = false,
    String? actionSuccess,
    bool clearActionSuccess = false,
    bool? isRefreshing,
  }) {
    return OwnerOrdersLoaded(
      orders: orders ?? this.orders,
      statusFilter: clearStatusFilter
          ? null
          : (statusFilter ?? this.statusFilter),
      paymentFilter: clearPaymentFilter
          ? null
          : (paymentFilter ?? this.paymentFilter),
      updatingOrderId: clearUpdatingOrderId
          ? null
          : (updatingOrderId ?? this.updatingOrderId),
      updatingPaymentOrderId: clearUpdatingPaymentOrderId
          ? null
          : (updatingPaymentOrderId ?? this.updatingPaymentOrderId),
      actionError: clearActionError ? null : (actionError ?? this.actionError),
      actionSuccess: clearActionSuccess
          ? null
          : (actionSuccess ?? this.actionSuccess),
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [
    orders,
    statusFilter,
    paymentFilter,
    updatingOrderId,
    updatingPaymentOrderId,
    actionError,
    actionSuccess,
    isRefreshing,
  ];
}

final class OwnerOrdersError extends OwnerOrdersState {
  const OwnerOrdersError(
    this.message, {
    this.orders = const <OrderModel>[],
    this.statusFilter,
    this.paymentFilter,
  });

  final String message;

  @override
  final List<OrderModel> orders;

  @override
  final OrderStatus? statusFilter;

  @override
  final PaymentStatus? paymentFilter;

  @override
  List<Object?> get props => [message, orders, statusFilter, paymentFilter];
}
