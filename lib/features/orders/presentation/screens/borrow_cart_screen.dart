import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../../core/widgets/sham_cash_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../books/data/models/book_model.dart';
import '../../../books/presentation/cubit/books_cubit.dart';
import '../../../books/presentation/widgets/book_card.dart';
import '../../data/models/order_item_model.dart';
import '../../data/models/order_model.dart';
import '../cubit/borrow_cart_cubit.dart';
import '../cubit/borrow_cart_state.dart';
import '../cubit/borrower_orders_cubit.dart';
import '../widgets/return_date_picker_tile.dart';

/// Multi-book borrowing basket & checkout screen with per-book return dates,
/// stock-bounded quantities, and pre-filled delivery/payment confirmation.
class BorrowCartScreen extends StatefulWidget {
  const BorrowCartScreen({super.key});

  @override
  State<BorrowCartScreen> createState() => _BorrowCartScreenState();
}

class _BorrowCartScreenState extends State<BorrowCartScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _locationController;
  late final TextEditingController _transactionRefController;
  bool _prefilledFromUser = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthCubit>().currentUser;
    final cartState = context.read<BorrowCartCubit>().state;
    _locationController = TextEditingController(text: user?.location ?? '');
    _transactionRefController = TextEditingController(
      text: cartState.transactionReference,
    );
    _prefilledFromUser = user?.location?.isNotEmpty == true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_prefilledFromUser) {
      final user = context.read<AuthCubit>().currentUser;
      if (user != null) {
        if (_locationController.text.isEmpty &&
            user.location != null &&
            user.location!.isNotEmpty) {
          _locationController.text = user.location!;
        }
        _prefilledFromUser = true;
      }
    }
  }

  @override
  void dispose() {
    _locationController.dispose();
    _transactionRefController.dispose();
    super.dispose();
  }

  BookModel? _resolvePrimaryBook(
    BooksCubit booksCubit,
    List<OrderItemModel> items,
  ) {
    BookModel? firstBook;
    for (final item in items) {
      final cached = booksCubit.findCachedBookById(item.bookId);
      if (cached == null) continue;
      firstBook ??= cached;
      if (cached.hasLibraryShamCashImage) {
        return cached;
      }
    }
    return firstBook;
  }

  Future<void> _submitOrder() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final l10n = context.l10n;
    final cartCubit = context.read<BorrowCartCubit>();
    final ordersCubit = context.read<BorrowerOrdersCubit>();
    final user = context.read<AuthCubit>().currentUser;
    final method = cartCubit.state.selectedPaymentMethod;
    final trimmedRef = _transactionRefController.text.trim();

    final resolvedPaymentInfo = method.isElectronic
        ? '${l10n.paymentMethodShamCashTitle} • ${l10n.shamCashRefSummaryLabel}: $trimmedRef'
        : l10n.paymentMethodCodTitle;

    final created = await cartCubit.submitOrder(
      location: _locationController.text.trim(),
      paymentInfo: resolvedPaymentInfo,
      paymentMethod: method,
      transactionReference: method.isElectronic ? trimmedRef : null,
      borrowerId: user?.id,
      borrowerName: user?.name,
      borrowerPhone: user?.phone,
    );

    if (!mounted || created == null) return;

    _transactionRefController.clear();
    ordersCubit.prependOrder(created);
    await _showOrderSuccessDialog(created);
  }

  Future<void> _showOrderSuccessDialog(OrderModel createdOrder) async {
    final l10n = context.l10n;
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: palette.warmIvory,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: palette.parchmentBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: palette.successSoft,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: palette.success.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    PhosphorIconsRegular.checkCircle,
                    size: 34,
                    color: palette.success,
                  ),
                )
                    .animate()
                    .scale(
                      begin: const Offset(0.7, 0.7),
                      end: const Offset(1, 1),
                      duration: const Duration(milliseconds: 360),
                      curve: Curves.easeOutBack,
                    )
                    .fadeIn(duration: const Duration(milliseconds: 240)),
                const SizedBox(height: 16),
                Text(
                  l10n.cartSuccessTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: palette.deepInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.cartSuccessBody(createdOrder.orderNumber),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.mutedSepia,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                KitabiAnimatedButton(
                  key: const ValueKey('cart-success-go-orders'),
                  label: l10n.cartGoToOrders,
                  leadingIcon: PhosphorIconsRegular.receipt,
                  expanded: true,
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    if (mounted) {
                      context.go('${AppRoutes.home}?tab=1');
                    }
                  },
                ),
                const SizedBox(height: 10),
                KitabiAnimatedButton(
                  key: const ValueKey('cart-success-browse'),
                  label: l10n.cartContinueBrowsing,
                  variant: KitabiButtonVariant.secondary,
                  expanded: true,
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    if (mounted) {
                      context.go(AppRoutes.home);
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showSnackBar(
    BuildContext context, {
    required String message,
    required IconData icon,
    required Color backgroundColor,
  }) {
    final palette = context.kitabiColors;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: backgroundColor,
          content: Row(
            children: [
              Icon(icon, size: 18, color: palette.warmIvory),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: palette.warmIvory,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final booksCubit = context.watch<BooksCubit>();

    return BlocConsumer<BorrowCartCubit, BorrowCartState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        final msg = state.errorMessage;
        if (msg == null) return;
        _showSnackBar(
          context,
          message: msg,
          icon: PhosphorIconsRegular.warningCircle,
          backgroundColor: palette.error,
        );
        context.read<BorrowCartCubit>().clearFeedback();
      },
      builder: (context, cartState) {
        final cartCubit = context.read<BorrowCartCubit>();

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutes.home);
                }
              },
              icon: const BackButtonIcon(),
              tooltip: l10n.commonClose,
            ),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    l10n.cartTitle,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (cartState.totalCount > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: palette.honeyGoldSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: palette.honeyGold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      '${cartState.totalCount}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.espressoDark,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              if (!cartState.isEmpty)
                IconButton(
                  key: const ValueKey('cart-clear-all'),
                  tooltip: l10n.cartClearAll,
                  onPressed: cartState.isSubmitting
                      ? null
                      : () => cartCubit.clearCart(),
                  icon: Icon(
                    PhosphorIconsRegular.trash,
                    color: palette.error,
                  ),
                ),
            ],
          ),
          body: DecoratedBox(
            decoration: BoxDecoration(gradient: palette.warmPaperGradient),
            child: cartState.isEmpty
                ? _EmptyCartView(
                    onBrowseTap: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutes.home);
                      }
                    },
                  )
                : Form(
                    key: _formKey,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l10n.cartSubtitle,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: palette.mutedSepia,
                            ),
                          ),
                          const SizedBox(height: 14),
                          for (var i = 0; i < cartState.items.length; i++) ...[
                            _CartItemCard(
                              item: cartState.items[i],
                              index: i,
                              maxStock: _resolveMaxStock(
                                booksCubit,
                                cartState.items[i],
                              ),
                              enabled: !cartState.isSubmitting,
                              onRemove: () => cartCubit.removeBook(
                                cartState.items[i].bookId,
                              ),
                              onDecrement: () => cartCubit.updateQuantity(
                                cartState.items[i].bookId,
                                -1,
                                _resolveMaxStock(
                                  booksCubit,
                                  cartState.items[i],
                                ),
                              ),
                              onIncrement: () => cartCubit.updateQuantity(
                                cartState.items[i].bookId,
                                1,
                                _resolveMaxStock(
                                  booksCubit,
                                  cartState.items[i],
                                ),
                              ),
                              onReturnDateChanged: (date) =>
                                  cartCubit.updateReturnDate(
                                    cartState.items[i].bookId,
                                    date,
                                  ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          const SizedBox(height: 4),
                          KitabiCard(
                            animateEntrance: false,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      PhosphorIconsRegular.mapPin,
                                      size: 18,
                                      color: palette.espressoBrown,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        l10n.cartDeliveryPaymentSection,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          color: palette.deepInk,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                KitabiTextField(
                                  key: const ValueKey('cart-location-field'),
                                  controller: _locationController,
                                  labelText: l10n.authLocationLabel,
                                  hintText: l10n.authLocationHint,
                                  prefixIcon: PhosphorIconsRegular.mapPin,
                                  enabled: !cartState.isSubmitting,
                                  textInputAction: TextInputAction.next,
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return l10n.authErrorLocationRequired;
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                Builder(
                                  builder: (context) {
                                    final primaryBook = _resolvePrimaryBook(
                                      booksCubit,
                                      cartState.items,
                                    );
                                    return PaymentMethodSelectorSection(
                                      selectedMethod:
                                          cartState.selectedPaymentMethod,
                                      onMethodChanged: (method) =>
                                          cartCubit.setPaymentMethod(method),
                                      ownerShamCashImageUrl: primaryBook
                                          ?.resolvedLibraryShamCashImageUrl,
                                      libraryName: primaryBook?.libraryName,
                                      transactionRefController:
                                          _transactionRefController,
                                      onTransactionRefChanged: (value) =>
                                          cartCubit.setTransactionReference(
                                            value,
                                          ),
                                      requireTransactionRef: true,
                                      enabled: !cartState.isSubmitting,
                                      keyPrefix: 'cart',
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
          bottomNavigationBar: cartState.isEmpty
              ? null
              : _CheckoutFooter(
                  totalBooks: cartState.totalCount,
                  totalPrice: cartState.totalPrice,
                  isSubmitting: cartState.isSubmitting,
                  onConfirm: _submitOrder,
                ),
        );
      },
    );
  }

  int _resolveMaxStock(BooksCubit booksCubit, OrderItemModel item) {
    final catalogBook = booksCubit.findCachedBookById(item.bookId);
    if (catalogBook != null && catalogBook.availableQuantity > 0) {
      return catalogBook.availableQuantity;
    }
    return item.quantity;
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.index,
    required this.maxStock,
    required this.enabled,
    required this.onRemove,
    required this.onDecrement,
    required this.onIncrement,
    required this.onReturnDateChanged,
  });

  final OrderItemModel item;
  final int index;
  final int maxStock;
  final bool enabled;
  final VoidCallback onRemove;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ValueChanged<DateTime> onReturnDateChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    final previewBook = BookModel.fromJson(<String, dynamic>{
      'id': item.bookId,
      'title': item.bookTitle,
      'author': item.bookAuthor,
      'category_id': 0,
      'available_quantity': maxStock,
      'price': item.unitPrice,
      'description': '',
      'cover_url': item.bookCoverUrl,
    });

    return Dismissible(
      key: ValueKey('cart-dismiss-${item.bookId}'),
      direction: enabled ? DismissDirection.endToStart : DismissDirection.none,
      onDismissed: (_) => onRemove(),
      background: Container(
        decoration: BoxDecoration(
          color: palette.error,
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 20),
        child: Icon(
          PhosphorIconsRegular.trash,
          color: palette.warmIvory,
          size: 24,
        ),
      ),
      child: StaggeredListItem(
        index: index,
        child: KitabiCard(
          animateEntrance: false,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 54,
                    height: 76,
                    child: BookCoverView(
                      book: previewBook,
                      compact: true,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.bookTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: palette.deepInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.bookAuthor,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.mutedSepia,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              l10n.formatPrice(item.lineTotal),
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: palette.espressoBrown,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (item.quantity > 1)
                              Text(
                                '(${l10n.formatPrice(item.unitPrice)} × ${item.quantity})',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: palette.mutedSepia,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: ValueKey('cart-remove-${item.bookId}'),
                    onPressed: enabled ? onRemove : null,
                    tooltip: l10n.cartRemoveItemTooltip,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      PhosphorIconsRegular.trash,
                      size: 18,
                      color: palette.error,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.catalogAvailableCount(maxStock),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: palette.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: palette.softBeige,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: palette.parchmentBorder),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 3,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _QuantityIconBtn(
                          key: ValueKey('cart-dec-${item.bookId}'),
                          icon: PhosphorIconsRegular.minus,
                          onTap: enabled ? onDecrement : null,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '${item.quantity}',
                            key: ValueKey('cart-qty-${item.bookId}'),
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: palette.deepInk,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _QuantityIconBtn(
                          key: ValueKey('cart-inc-${item.bookId}'),
                          icon: PhosphorIconsRegular.plus,
                          muted: item.quantity >= maxStock,
                          onTap: enabled ? onIncrement : null,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ReturnDatePickerTile(
                key: ValueKey('cart-date-${item.bookId}'),
                returnDate: item.returnDate,
                enabled: enabled,
                onDateChanged: onReturnDateChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuantityIconBtn extends StatelessWidget {
  const _QuantityIconBtn({
    super.key,
    required this.icon,
    this.onTap,
    this.muted = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    return Material(
      color: palette.warmIvory,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(
            icon,
            size: 15,
            color: (onTap == null || muted)
                ? palette.mutedSepia
                : palette.espressoBrown,
          ),
        ),
      ),
    );
  }
}

class _CheckoutFooter extends StatelessWidget {
  const _CheckoutFooter({
    required this.totalBooks,
    required this.totalPrice,
    required this.isSubmitting,
    required this.onConfirm,
  });

  final int totalBooks;
  final double totalPrice;
  final bool isSubmitting;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Container(
      decoration: BoxDecoration(
        color: palette.warmIvory,
        border: Border(top: BorderSide(color: palette.parchmentBorder)),
        boxShadow: [
          BoxShadow(
            color: palette.warmShadow,
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l10n.cartTotalBooksLabel}: $totalBooks',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.mutedSepia,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      l10n.cartTotalCostLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.mutedSepia,
                      ),
                    ),
                    Text(
                      l10n.formatPrice(totalPrice),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: palette.espressoBrown,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            KitabiAnimatedButton(
              key: const ValueKey('cart-confirm-order-btn'),
              label: l10n.cartConfirmButton,
              leadingIcon: PhosphorIconsRegular.checkCircle,
              expanded: true,
              isLoading: isSubmitting,
              onPressed: isSubmitting ? null : onConfirm,
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyCartView extends StatelessWidget {
  const _EmptyCartView({required this.onBrowseTap});

  final VoidCallback onBrowseTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: KitabiCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: palette.honeyGoldSoft,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: palette.honeyGold.withValues(alpha: 0.4),
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  PhosphorIconsRegular.basket,
                  size: 34,
                  color: palette.espressoBrown,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.cartEmptyTitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: palette.deepInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.cartEmptySubtitle,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.mutedSepia,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              KitabiAnimatedButton(
                key: const ValueKey('cart-empty-browse-btn'),
                label: l10n.cartBrowseBooks,
                leadingIcon: PhosphorIconsRegular.books,
                expanded: true,
                onPressed: onBrowseTap,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
