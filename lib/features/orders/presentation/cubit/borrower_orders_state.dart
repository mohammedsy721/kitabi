import 'package:equatable/equatable.dart';

import '../../data/models/order_model.dart';

/// Segment filters for the Borrower Orders & Archive view.
enum OrdersFilter {
  all,
  active,
  archive,
}

/// States emitted by [BorrowerOrdersCubit].
sealed class BorrowerOrdersState extends Equatable {
  const BorrowerOrdersState();

  List<OrderModel> get allOrders => const <OrderModel>[];

  OrdersFilter get filter => OrdersFilter.all;

  @override
  List<Object?> get props => [];
}

final class BorrowerOrdersInitial extends BorrowerOrdersState {
  const BorrowerOrdersInitial();
}

final class BorrowerOrdersLoading extends BorrowerOrdersState {
  const BorrowerOrdersLoading({
    this.allOrders = const <OrderModel>[],
    this.filter = OrdersFilter.all,
  });

  @override
  final List<OrderModel> allOrders;

  @override
  final OrdersFilter filter;

  @override
  List<Object?> get props => [allOrders, filter];
}

final class BorrowerOrdersLoaded extends BorrowerOrdersState {
  const BorrowerOrdersLoaded({
    required this.allOrders,
    this.filter = OrdersFilter.all,
    this.updatingOrderId,
    this.actionError,
    this.actionSuccess,
    this.isRefreshing = false,
  });

  @override
  final List<OrderModel> allOrders;

  @override
  final OrdersFilter filter;

  final int? updatingOrderId;
  final String? actionError;
  final String? actionSuccess;
  final bool isRefreshing;

  /// Returns orders filtered according to the active [filter].
  List<OrderModel> get filteredOrders => switch (filter) {
    OrdersFilter.all => allOrders,
    OrdersFilter.active =>
      allOrders.where((order) => order.isActive).toList(growable: false),
    OrdersFilter.archive =>
      allOrders.where((order) => order.isArchived).toList(growable: false),
  };

  int get activeCount => allOrders.where((o) => o.isActive).length;
  int get archiveCount => allOrders.where((o) => o.isArchived).length;

  OrderModel? findOrderById(int id) {
    for (final order in allOrders) {
      if (order.id == id) return order;
    }
    return null;
  }

  BorrowerOrdersLoaded copyWith({
    List<OrderModel>? allOrders,
    OrdersFilter? filter,
    int? updatingOrderId,
    bool clearUpdatingOrderId = false,
    String? actionError,
    bool clearActionError = false,
    String? actionSuccess,
    bool clearActionSuccess = false,
    bool? isRefreshing,
  }) {
    return BorrowerOrdersLoaded(
      allOrders: allOrders ?? this.allOrders,
      filter: filter ?? this.filter,
      updatingOrderId: clearUpdatingOrderId
          ? null
          : (updatingOrderId ?? this.updatingOrderId),
      actionError: clearActionError ? null : (actionError ?? this.actionError),
      actionSuccess: clearActionSuccess
          ? null
          : (actionSuccess ?? this.actionSuccess),
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }

  @override
  List<Object?> get props => [
    allOrders,
    filter,
    updatingOrderId,
    actionError,
    actionSuccess,
    isRefreshing,
  ];
}

final class BorrowerOrdersError extends BorrowerOrdersState {
  const BorrowerOrdersError(
    this.message, {
    this.allOrders = const <OrderModel>[],
    this.filter = OrdersFilter.all,
  });

  final String message;

  @override
  final List<OrderModel> allOrders;

  @override
  final OrdersFilter filter;

  @override
  List<Object?> get props => [message, allOrders, filter];
}
