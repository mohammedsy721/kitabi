import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../data/models/order_enums.dart';
import '../../data/models/order_model.dart';
import '../../data/repositories/orders_repository.dart';
import 'borrower_orders_cubit.dart';
import 'owner_orders_state.dart';

/// Manages the Library Owner's incoming borrowing orders dashboard, filtering
/// by [OrderStatus] & [PaymentStatus], order status lifecycle transitions
/// (triggering live catalog stock refresh on `sent`), and payment toggling.
class OwnerOrdersCubit extends Cubit<OwnerOrdersState> {
  OwnerOrdersCubit({
    required OrdersRepository ordersRepository,
    LocaleCodeProvider? localeProvider,
    StockChangedCallback? onStockChanged,
  }) : _ordersRepository = ordersRepository,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode),
       _onStockChanged = onStockChanged,
       super(const OwnerOrdersInitial());

  final OrdersRepository _ordersRepository;
  final LocaleCodeProvider _localeProvider;
  final StockChangedCallback? _onStockChanged;

  OrderStatus? _statusFilter;
  PaymentStatus? _paymentFilter;
  int _sessionEpoch = 0;

  OrderStatus? get statusFilter => _statusFilter;
  PaymentStatus? get paymentFilter => _paymentFilter;

  /// Loads incoming orders matching the active filters.
  Future<void> loadOrders({bool preserveExisting = false}) async {
    final epoch = _sessionEpoch;
    final previous = state.orders;

    if (preserveExisting && state is OwnerOrdersLoaded) {
      emit((state as OwnerOrdersLoaded).copyWith(isRefreshing: true));
    } else {
      emit(
        OwnerOrdersLoading(
          orders: previous,
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
        ),
      );
    }

    try {
      final fetched = await _ordersRepository.getAllOwnerOrders(
        status: _statusFilter,
        paymentStatus: _paymentFilter,
      );
      if (isClosed || epoch != _sessionEpoch) return;

      emit(
        OwnerOrdersLoaded(
          orders: List<OrderModel>.unmodifiable(fetched),
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        OwnerOrdersError(
          error.message,
          orders: previous,
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
        ),
      );
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        OwnerOrdersError(
          AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
          orders: previous,
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
        ),
      );
    }
  }

  /// Refreshes visible orders without clearing existing cards.
  Future<void> refreshOrders() => loadOrders(preserveExisting: true);

  /// Updates the active [OrderStatus] filter (`null` = All) and reloads.
  Future<void> setStatusFilter(OrderStatus? status) {
    if (_statusFilter == status && state is OwnerOrdersLoaded) {
      return Future<void>.value();
    }
    _statusFilter = status;
    return loadOrders(preserveExisting: state is OwnerOrdersLoaded);
  }

  /// Updates the active [PaymentStatus] filter (`null` = All) and reloads.
  Future<void> setPaymentFilter(PaymentStatus? paymentStatus) {
    if (_paymentFilter == paymentStatus && state is OwnerOrdersLoaded) {
      return Future<void>.value();
    }
    _paymentFilter = paymentStatus;
    return loadOrders(preserveExisting: state is OwnerOrdersLoaded);
  }

  /// Resets both order status and payment filters and reloads all orders.
  Future<void> resetFilters() {
    _statusFilter = null;
    _paymentFilter = null;
    return loadOrders(preserveExisting: state is OwnerOrdersLoaded);
  }

  /// Fetches a single order by [id] (for direct route loads).
  Future<OrderModel?> getOrderById(int id) async {
    try {
      final order = await _ordersRepository.getOrderById(id);
      if (isClosed) return null;
      return order;
    } catch (_) {
      return null;
    }
  }

  /// Updates [orderId] to [newStatus] as Owner. Transitions to [OrderStatus.sent]
  /// invoke [_onStockChanged] so catalog inventory refreshes immediately.
  Future<bool> changeOrderStatus(int orderId, OrderStatus newStatus) async {
    final epoch = _sessionEpoch;
    final previousOrders = state.orders;

    if (state is OwnerOrdersLoaded) {
      emit(
        (state as OwnerOrdersLoaded).copyWith(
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
        asOwner: true,
      );
      if (isClosed || epoch != _sessionEpoch) return false;

      if (newStatus == OrderStatus.sent) {
        await _onStockChanged?.call();
      }
      if (isClosed || epoch != _sessionEpoch) return true;

      final nextOrders = _mergeAndFilter(previousOrders, updated);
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
        OwnerOrdersLoaded(
          orders: List<OrderModel>.unmodifiable(nextOrders),
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
          actionSuccess: successMsg,
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        OwnerOrdersLoaded(
          orders: List<OrderModel>.unmodifiable(previousOrders),
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
          actionError: error.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        OwnerOrdersLoaded(
          orders: List<OrderModel>.unmodifiable(previousOrders),
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
          actionError: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  /// Rejects [orderId] as the Library Owner with an optional [reason] shown
  /// to the customer. Also triggers catalog stock refresh if stock was restored.
  Future<bool> rejectOrder(int orderId, {String? reason}) async {
    final epoch = _sessionEpoch;
    final previousOrders = state.orders;

    if (state is OwnerOrdersLoaded) {
      emit(
        (state as OwnerOrdersLoaded).copyWith(
          updatingOrderId: orderId,
          clearActionError: true,
          clearActionSuccess: true,
        ),
      );
    }

    try {
      final updated = await _ordersRepository.rejectOrder(
        orderId,
        reason: reason,
      );
      if (isClosed || epoch != _sessionEpoch) return false;

      await _onStockChanged?.call();
      if (isClosed || epoch != _sessionEpoch) return true;

      final nextOrders = _mergeAndFilter(previousOrders, updated);
      final successMsg = AppLocalizations.translateForLocale(
        _localeProvider(),
        'owner_order_rejected_toast',
      );

      emit(
        OwnerOrdersLoaded(
          orders: List<OrderModel>.unmodifiable(nextOrders),
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
          actionSuccess: successMsg,
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        OwnerOrdersLoaded(
          orders: List<OrderModel>.unmodifiable(previousOrders),
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
          actionError: error.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        OwnerOrdersLoaded(
          orders: List<OrderModel>.unmodifiable(previousOrders),
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
          actionError: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  /// Toggles [orderId]'s payment settlement to [newPaymentStatus].
  Future<bool> togglePaymentStatus(
    int orderId,
    PaymentStatus newPaymentStatus,
  ) async {
    final epoch = _sessionEpoch;
    final previousOrders = state.orders;

    if (state is OwnerOrdersLoaded) {
      emit(
        (state as OwnerOrdersLoaded).copyWith(
          updatingPaymentOrderId: orderId,
          clearActionError: true,
          clearActionSuccess: true,
        ),
      );
    }

    try {
      final updated = await _ordersRepository.updatePaymentStatus(
        orderId,
        newPaymentStatus,
      );
      if (isClosed || epoch != _sessionEpoch) return false;

      final nextOrders = _mergeAndFilter(previousOrders, updated);
      final lang = _localeProvider();
      final paymentLabel = switch (newPaymentStatus) {
        PaymentStatus.unpaid => AppLocalizations.translateForLocale(
          lang,
          'payment_status_unpaid',
        ),
        PaymentStatus.paid => AppLocalizations.translateForLocale(
          lang,
          'payment_status_paid',
        ),
      };
      final successMsg = AppLocalizations.translateForLocale(
        lang,
        'owner_orders_payment_updated',
      ).replaceAll('{status}', paymentLabel);

      emit(
        OwnerOrdersLoaded(
          orders: List<OrderModel>.unmodifiable(nextOrders),
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
          actionSuccess: successMsg,
        ),
      );
      return true;
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        OwnerOrdersLoaded(
          orders: List<OrderModel>.unmodifiable(previousOrders),
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
          actionError: error.message,
        ),
      );
      return false;
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return false;
      emit(
        OwnerOrdersLoaded(
          orders: List<OrderModel>.unmodifiable(previousOrders),
          statusFilter: _statusFilter,
          paymentFilter: _paymentFilter,
          actionError: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return false;
    }
  }

  List<OrderModel> _mergeAndFilter(
    List<OrderModel> current,
    OrderModel updated,
  ) {
    final nextOrders = <OrderModel>[...current];
    final index = nextOrders.indexWhere((o) => o.id == updated.id);
    final matchesFilter =
        (_statusFilter == null || updated.status == _statusFilter) &&
        (_paymentFilter == null || updated.paymentStatus == _paymentFilter);

    if (matchesFilter) {
      if (index >= 0) {
        nextOrders[index] = updated;
      } else {
        nextOrders.insert(0, updated);
      }
    } else if (index >= 0) {
      nextOrders.removeAt(index);
    }
    return nextOrders;
  }

  void clearActionFeedback() {
    final current = state;
    if (current is OwnerOrdersLoaded &&
        (current.actionError != null || current.actionSuccess != null)) {
      emit(
        current.copyWith(
          clearActionError: true,
          clearActionSuccess: true,
        ),
      );
    }
  }

  /// Clears Owner orders state on sign-out or role switch.
  void clearSession() {
    _sessionEpoch++;
    _statusFilter = null;
    _paymentFilter = null;
    emit(const OwnerOrdersInitial());
  }
}
