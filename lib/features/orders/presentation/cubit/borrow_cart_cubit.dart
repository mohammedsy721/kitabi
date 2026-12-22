import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../../books/data/models/book_model.dart';
import '../../data/models/order_enums.dart';
import '../../data/models/order_item_model.dart';
import '../../data/models/order_model.dart';
import '../../data/repositories/orders_repository.dart';
import 'borrow_cart_state.dart';

/// Callback returning the current [DateTime] (injectable for deterministic tests).
typedef NowProvider = DateTime Function();

/// Manages the Borrower's borrowing basket, individual per-book return dates,
/// stock bounds, and order submission.
class BorrowCartCubit extends Cubit<BorrowCartState> {
  BorrowCartCubit({
    required OrdersRepository ordersRepository,
    LocaleCodeProvider? localeProvider,
    NowProvider? nowProvider,
  }) : _ordersRepository = ordersRepository,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode),
       _nowProvider = nowProvider ?? DateTime.now,
       super(const BorrowCartState());

  final OrdersRepository _ordersRepository;
  final LocaleCodeProvider _localeProvider;
  final NowProvider _nowProvider;

  int get totalCount => state.totalCount;

  bool containsBook(int bookId) => state.containsBook(bookId);

  /// Adds [book] to the borrowing basket with a default 7-day return date,
  /// enforcing stock boundaries (`availableQuantity`).
  bool addBook(BookModel book) {
    if (!book.isAvailable) {
      emit(
        state.copyWith(
          errorMessage: AppLocalizations.translateForLocale(
            _localeProvider(),
            'cart_out_of_stock_error',
          ),
          clearLastCreatedOrder: true,
        ),
      );
      return false;
    }

    final existingIndex = state.items.indexWhere(
      (item) => item.bookId == book.id,
    );

    if (existingIndex >= 0) {
      final existing = state.items[existingIndex];
      if (existing.quantity >= book.availableQuantity) {
        emit(
          state.copyWith(
            errorMessage: AppLocalizations.translateForLocale(
              _localeProvider(),
              'cart_max_stock_reached',
            ),
            clearLastCreatedOrder: true,
          ),
        );
        return false;
      }

      final updated = <OrderItemModel>[...state.items];
      updated[existingIndex] = existing.copyWith(
        quantity: existing.quantity + 1,
        unitPrice: book.price,
      );
      emit(
        state.copyWith(
          items: List<OrderItemModel>.unmodifiable(updated),
          clearError: true,
          clearLastCreatedOrder: true,
        ),
      );
      return true;
    }

    final defaultReturn = _nowProvider().add(const Duration(days: 7));
    final normalizedReturnDate = DateTime(
      defaultReturn.year,
      defaultReturn.month,
      defaultReturn.day,
    );

    final newItem = OrderItemModel(
      bookId: book.id,
      bookTitle: book.title,
      bookAuthor: book.author,
      bookCoverUrl: book.coverUrl,
      quantity: 1,
      unitPrice: book.price,
      returnDate: normalizedReturnDate,
    );

    emit(
      state.copyWith(
        items: List<OrderItemModel>.unmodifiable(<OrderItemModel>[
          ...state.items,
          newItem,
        ]),
        clearError: true,
        clearLastCreatedOrder: true,
      ),
    );
    return true;
  }

  /// Removes a book from the basket by [bookId].
  void removeBook(int bookId) {
    final updated = state.items
        .where((item) => item.bookId != bookId)
        .toList(growable: false);
    emit(
      state.copyWith(
        items: List<OrderItemModel>.unmodifiable(updated),
        clearError: true,
      ),
    );
  }

  /// Adjusts quantity for [bookId] by [delta], removing at `<= 0` and clamping
  /// against [maxStock].
  void updateQuantity(int bookId, int delta, int maxStock) {
    final index = state.items.indexWhere((item) => item.bookId == bookId);
    if (index == -1) return;

    final current = state.items[index];
    final nextQuantity = current.quantity + delta;

    if (nextQuantity <= 0) {
      removeBook(bookId);
      return;
    }

    if (maxStock > 0 && nextQuantity > maxStock) {
      emit(
        state.copyWith(
          errorMessage: AppLocalizations.translateForLocale(
            _localeProvider(),
            'cart_max_stock_reached',
          ),
        ),
      );
      return;
    }

    final updated = <OrderItemModel>[...state.items];
    updated[index] = current.copyWith(quantity: nextQuantity);
    emit(
      state.copyWith(
        items: List<OrderItemModel>.unmodifiable(updated),
        clearError: true,
      ),
    );
  }

  /// Updates the individual return [date] for [bookId].
  void updateReturnDate(int bookId, DateTime date) {
    final index = state.items.indexWhere((item) => item.bookId == bookId);
    if (index == -1) return;

    final normalized = DateTime(date.year, date.month, date.day);
    final updated = <OrderItemModel>[...state.items];
    updated[index] = updated[index].copyWith(returnDate: normalized);
    emit(
      state.copyWith(
        items: List<OrderItemModel>.unmodifiable(updated),
        clearError: true,
      ),
    );
  }

  /// Updates the Borrower's selected payment method (COD vs Sham Cash).
  void setPaymentMethod(OrderPaymentMethod method) {
    if (state.selectedPaymentMethod == method) return;
    emit(state.copyWith(selectedPaymentMethod: method, clearError: true));
  }

  /// Updates the Sham Cash operation reference number typed by the Borrower.
  void setTransactionReference(String reference) {
    if (state.transactionReference == reference) return;
    emit(state.copyWith(transactionReference: reference));
  }

  /// Empties all items in the basket.
  void clearCart() {
    emit(const BorrowCartState());
  }

  /// Clears transient error or confirmation state.
  void clearFeedback() {
    emit(state.copyWith(clearError: true, clearLastCreatedOrder: true));
  }

  /// Submits the multi-book borrowing order and clears the basket on success.
  Future<OrderModel?> submitOrder({
    required String location,
    required String paymentInfo,
    OrderPaymentMethod? paymentMethod,
    String? transactionReference,
    int? borrowerId,
    String? borrowerName,
    String? borrowerPhone,
  }) async {
    if (state.items.isEmpty || state.isSubmitting) return null;

    final effectiveMethod = paymentMethod ?? state.selectedPaymentMethod;
    final effectiveRef = effectiveMethod.isElectronic
        ? (transactionReference ?? state.transactionReference).trim()
        : null;

    emit(
      state.copyWith(
        isSubmitting: true,
        clearError: true,
        clearLastCreatedOrder: true,
      ),
    );

    try {
      final created = await _ordersRepository.createOrder(
        location: location,
        paymentInfo: paymentInfo,
        paymentMethod: effectiveMethod,
        transactionReference: effectiveRef,
        items: state.items,
        borrowerId: borrowerId,
        borrowerName: borrowerName,
        borrowerPhone: borrowerPhone,
      );
      if (isClosed) return null;

      emit(
        BorrowCartState(
          items: const <OrderItemModel>[],
          selectedPaymentMethod: OrderPaymentMethod.cashOnDelivery,
          transactionReference: '',
          isSubmitting: false,
          lastCreatedOrder: created,
        ),
      );
      return created;
    } on ApiException catch (error) {
      if (isClosed) return null;
      emit(state.copyWith(isSubmitting: false, errorMessage: error.message));
      return null;
    } catch (_) {
      if (isClosed) return null;
      emit(
        state.copyWith(
          isSubmitting: false,
          errorMessage: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
      return null;
    }
  }
}
