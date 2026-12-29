import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/models/order_enums.dart';
import '../../data/models/order_model.dart';
import '../../data/repositories/orders_repository.dart';
import 'borrower_orders_state.dart';

/// Optional callback invoked when an order transitions to [OrderStatus.sent]
/// and book stock changes in the repository/backend.
typedef StockChangedCallback = Future<void> Function();

/// Manages the authenticated Borrower's orders, Active/Archive filtering,
/// status transitions, and live catalog synchronization on stock deduction.
class BorrowerOrdersCubit extends Cubit<BorrowerOrdersState> {
  BorrowerOrdersCubit({
    required OrdersRepository ordersRepository,
    LocaleCodeProvider? localeProvider,
    StockChangedCallback? onStockChanged,
  }) : _ordersRepository = ordersRepository,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode),
       _onStockChanged = onStockChanged,
       super(const BorrowerOrdersInitial());

  final OrdersRepository _ordersRepository;
  final LocaleCodeProvider _localeProvider;
  final StockChangedCallback? _onStockChanged;

  OrdersFilter _filter = OrdersFilter.all;
  int _sessionEpoch = 0;

  OrdersFilter get activeFilter => _filter;

  /// Loads the borrower's orders (including archived `received` orders).
  Future<void> loadOrders({
    int? borrowerId,
    bool preserveExisting = false,
  }) async {
    final epoch = _sessionEpoch;
    final previousOrders = state.allOrders;

    if (preserveExisting && state is BorrowerOrdersLoaded) {
      emit((state as BorrowerOrdersLoaded).copyWith(isRefreshing: true));
    } else {
      emit(
        BorrowerOrdersLoading(allOrders: previousOrders, filter: _filter),
      );
    }

    try {
      final fetched = await _ordersRepository.getBorrowerOrders(
        borrowerId: borrowerId,
      );
      if (isClosed || epoch != _sessionEpoch) return;

      emit(
        BorrowerOrdersLoaded(
          allOrders: List<OrderModel>.unmodifiable(fetched),
          filter: _filter,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        BorrowerOrdersError(
          error.message,
          allOrders: previousOrders,
          filter: _filter,
        ),
      );
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        BorrowerOrdersError(
          AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
          allOrders: previousOrders,
          filter: _filter,
        ),
      );
    }
  }

  /// Refreshes orders without blanking existing cards.
  Future<void> refreshOrders({int? borrowerId}) =>
      loadOrders(borrowerId: borrowerId, preserveExisting: true);

  /// Updates the active list filter (`All`, `Active`, or `Archive`).
  void setFilter(OrdersFilter filter) {
    _filter = filter;
    final current = state;
    if (current is BorrowerOrdersLoaded) {
      emit(
        current.copyWith(
          filter: filter,
          clearActionError: true,
          clearActionSuccess: true,
        ),
      );
    } else if (current is BorrowerOrdersLoading) {
      emit(BorrowerOrdersLoading(allOrders: current.allOrders, filter: filter));
    } else if (current is BorrowerOrdersError) {
      emit(
        BorrowerOrdersError(
          current.message,
          allOrders: current.allOrders,
          filter: filter,
        ),
      );
    }
  }

  /// Fetches the latest details for a single order by [id].
  Future<OrderModel?> getOrderById(int id) async {
    try {
      final order = await _ordersRepository.getOrderById(id);
      if (isClosed) return null;

      final current = state;
      if (current is BorrowerOrdersLoaded) {
        final index = current.allOrders.indexWhere((o) => o.id == id);
        final nextList = <OrderModel>[...current.allOrders];
        if (index >= 0) {
          nextList[index] = order;
        } else {
          nextList.insert(0, order);
        }
        emit(
          current.copyWith(
            allOrders: List<OrderModel>.unmodifiable(nextList),
          ),
        );
      }
      return order;
    } catch (_) {
      return null;
    }
  }

  /// Transitions [orderId] to [newStatus] (`preparing`, `sent`, `received`).
  ///
  /// When [newStatus] becomes [OrderStatus.sent] and stock was deducted,
  /// notifies [_onStockChanged] so the Books Catalog & Details refresh live.
  Future<bool> changeOrderStatus(int orderId, OrderStatus newStatus) async {
    final epoch = _sessionEpoch;
    final current = state;
    final previousOrders = current.allOrders;

    if (current is BorrowerOrdersLoaded) {
      emit(
        current.copyWith(
          updatingOrderId: orderId,
          clearActionError: true,
          clearActionSuccess: true,
        ),
      );
    }

    try {
      final updated = await _ordersRepository.updateOrderStatus(
        orderId: orderId,
        status: newStatus,
      );
      if (isClosed || epoch != _sessionEpoch) return false;

      final existingList = state.allOrders;
      final index = existingList.indexWhere((o) => o.id == orderId);
      final nextOrders = <OrderModel>[...existingList];
      if (index >= 0) {
        nextOrders[index] = updated;
      } else {
        nextOrders.insert(0, updated);
      }

      if (newStatus == OrderStatus.sent) {
        await _onStockChanged?.call();
      }
      if (isClosed || epoch != _sessionEpoch) return true;

      final lang = _localeProvider();
      final statusLabel = switch (newStatus) {
        OrderStatus.preparing => AppLocalizations.translateForLocale(
          lang,
          'order_status_preparing',
        ),
        OrderStatus.sent => AppLocalizations.translateForLocale(
          lang,
          'order_status_sent',
        ),
        OrderStatus.received => AppLocalizations.translateForLocale(
          lang,
          'order_status_received',
        ),
        OrderStatus.rejected => AppLocalizations.translateForLocale(
          lang,
          'order_status_rejected',
        ),
      };
      final successMsg = AppLocalizations.translateForLocale(
        lang,
        'order_details_status_updated',
      ).replaceAll('{status}', statusLabel);

      emit(
        BorrowerOrdersLoaded(
          allOrders: List<OrderModel>.unmodifiable(nextOrders),
          filter: _filter,
          actionSuccess: successMsg,
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        BorrowerOrdersLoaded(
          allOrders: List<OrderModel>.unmodifiable(previousOrders),
          filter: _filter,
          actionError: error.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        BorrowerOrdersLoaded(
          allOrders: List<OrderModel>.unmodifiable(previousOrders),
          filter: _filter,
          actionError: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  /// Cancels a pending (`preparing`) borrowing order before the library owner
  /// approves it (`POST /api/orders/{orderId}/cancel`).
  Future<bool> cancelOrder(int orderId) async {
    final epoch = _sessionEpoch;
    final current = state;
    final previousOrders = current.allOrders;

    if (current is BorrowerOrdersLoaded) {
      emit(
        current.copyWith(
          updatingOrderId: orderId,
          clearActionError: true,
          clearActionSuccess: true,
        ),
      );
    }

    try {
      await _ordersRepository.cancelOrder(orderId);
      if (isClosed || epoch != _sessionEpoch) return false;

      final remaining = state.allOrders
          .where((order) => order.id != orderId)
          .toList(growable: false);
      final successMsg = AppLocalizations.translateForLocale(
        _localeProvider(),
        'orders_cancel_success_toast',
      );

      emit(
        BorrowerOrdersLoaded(
          allOrders: List<OrderModel>.unmodifiable(remaining),
          filter: _filter,
          actionSuccess: successMsg,
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        BorrowerOrdersLoaded(
          allOrders: List<OrderModel>.unmodifiable(previousOrders),
          filter: _filter,
          actionError: error.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        BorrowerOrdersLoaded(
          allOrders: List<OrderModel>.unmodifiable(previousOrders),
          filter: _filter,
          actionError: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  /// Inserts or replaces a newly created [order] in the loaded orders list.
  void prependOrder(OrderModel order) {
    final currentOrders = state.allOrders
        .where((existing) => existing.id != order.id)
        .toList();
    emit(
      BorrowerOrdersLoaded(
        allOrders: List<OrderModel>.unmodifiable(<OrderModel>[
          order,
          ...currentOrders,
        ]),
        filter: _filter,
      ),
    );
  }

  void clearActionFeedback() {
    final current = state;
    if (current is BorrowerOrdersLoaded &&
        (current.actionError != null || current.actionSuccess != null)) {
      emit(
        current.copyWith(
          clearActionError: true,
          clearActionSuccess: true,
        ),
      );
    }
  }

  /// Resets state cleanly on sign-out or role change.
  void clearSession() {
    _sessionEpoch++;
    _filter = OrdersFilter.all;
    emit(const BorrowerOrdersInitial());
  }
}
