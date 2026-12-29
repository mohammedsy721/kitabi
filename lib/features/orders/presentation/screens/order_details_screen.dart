import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../books/data/models/book_model.dart';
import '../../../books/presentation/widgets/book_card.dart';
import '../../data/models/order_enums.dart';
import '../../data/models/order_item_model.dart';
import '../../data/models/order_model.dart';
import '../cubit/borrower_orders_cubit.dart';
import '../cubit/borrower_orders_state.dart';
import '../cubit/owner_orders_cubit.dart';
import '../cubit/owner_orders_state.dart';
import '../widgets/order_status_stepper.dart';
import '../widgets/payment_status_toggle.dart';
import '../widgets/reject_order_dialog.dart';
import '../widgets/return_countdown_widget.dart';

/// Role-aware detailed view of a borrowing order showing status timeline,
/// interactive status controls (`Preparing` -> `Sent` -> `Received`),
/// individual book return dates, and (for Library Owners) Borrower info plus
/// `unpaid`/`paid` payment settlement toggle.
class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({
    super.key,
    required this.orderId,
  });

  final int orderId;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  OrderModel? _fallbackOrder;
  bool _isFetchingFallback = false;

  @override
  void initState() {
    super.initState();
    _ensureOrderLoaded();
  }

  Future<void> _ensureOrderLoaded() async {
    final isOwner = context.read<AuthCubit>().currentUser?.isOwner ?? false;

    if (isOwner) {
      final ownerCubit = context.read<OwnerOrdersCubit>();
      final state = ownerCubit.state;
      if (state is OwnerOrdersInitial) {
        ownerCubit.loadOrders();
      }

      final existing = state.orders.cast<OrderModel?>().firstWhere(
        (o) => o?.id == widget.orderId,
        orElse: () => null,
      );
      if (existing != null) return;

      setState(() => _isFetchingFallback = true);
      final fetched = await ownerCubit.getOrderById(widget.orderId);
      if (!mounted) return;
      setState(() {
        _fallbackOrder = fetched;
        _isFetchingFallback = false;
      });
      return;
    }

    final ordersCubit = context.read<BorrowerOrdersCubit>();
    final state = ordersCubit.state;
    if (state is BorrowerOrdersInitial) {
      ordersCubit.loadOrders();
    }

    final existing = state.allOrders.cast<OrderModel?>().firstWhere(
      (o) => o?.id == widget.orderId,
      orElse: () => null,
    );
    if (existing != null) return;

    setState(() => _isFetchingFallback = true);
    final fetched = await ordersCubit.getOrderById(widget.orderId);
    if (!mounted) return;
    setState(() {
      _fallbackOrder = fetched;
      _isFetchingFallback = false;
    });
  }

  Future<void> _confirmAndUpdateStatus(
    BuildContext context, {
    required OrderModel order,
    required OrderStatus targetStatus,
    required bool isOwner,
  }) async {
    if (order.status == targetStatus) return;

    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final ownerCubit = context.read<OwnerOrdersCubit>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final bodyText = targetStatus == OrderStatus.sent
            ? l10n.orderDetailsConfirmSentBody(order.orderNumber)
            : l10n.orderDetailsConfirmStatusBody(
                order.orderNumber,
                targetStatus.localizedLabel(l10n),
              );

        return AlertDialog(
          backgroundColor: palette.warmIvory,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: palette.parchmentBorder),
          ),
          title: Row(
            children: [
              Icon(
                targetStatus.icon,
                size: 22,
                color: targetStatus.statusColor(palette),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.orderDetailsConfirmStatusTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.deepInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            bodyText,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.mutedSepia,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                l10n.commonCancel,
                style: TextStyle(color: palette.mutedSepia),
              ),
            ),
            FilledButton(
              key: const ValueKey('order-status-confirm-btn'),
              style: FilledButton.styleFrom(
                backgroundColor: targetStatus.statusColor(palette),
                foregroundColor: palette.warmIvory,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(targetStatus.localizedLabel(l10n)),
            ),
          ],
        );
      },
    );

    if (confirmed == true && isOwner) {
      await ownerCubit.changeOrderStatus(order.id, targetStatus);
    }
  }

  Future<void> _confirmAndRejectOrder(
    BuildContext context, {
    required OrderModel order,
  }) async {
    final ownerCubit = context.read<OwnerOrdersCubit>();
    final reason = await showRejectOrderDialog(context, order: order);
    if (reason != null) {
      await ownerCubit.rejectOrder(
        order.id,
        reason: reason.isEmpty ? null : reason,
      );
    }
  }

  Future<void> _confirmAndCancelOrder(
    BuildContext context, {
    required OrderModel order,
  }) async {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final borrowerCubit = context.read<BorrowerOrdersCubit>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: palette.warmIvory,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: palette.parchmentBorder),
          ),
          title: Row(
            children: [
              Icon(
                PhosphorIconsRegular.xCircle,
                size: 22,
                color: palette.error,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.ordersCancelConfirmTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.deepInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            l10n.ordersCancelConfirmBody(order.orderNumber),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.mutedSepia,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                l10n.commonCancel,
                style: TextStyle(color: palette.mutedSepia),
              ),
            ),
            FilledButton(
              key: const ValueKey('order-cancel-confirm-btn'),
              style: FilledButton.styleFrom(
                backgroundColor: palette.error,
                foregroundColor: palette.warmIvory,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(l10n.ordersCancelConfirmAction),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      final cancelled = await borrowerCubit.cancelOrder(order.id);
      if (cancelled && context.mounted) {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go('${AppRoutes.home}?tab=1');
        }
      }
    }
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
    final locale = Localizations.localeOf(context);
    final isOwner = context.watch<AuthCubit>().currentUser?.isOwner ?? false;
    final borrowerState = context.watch<BorrowerOrdersCubit>().state;
    final ownerState = context.watch<OwnerOrdersCubit>().state;

    OrderModel? order;
    final sourceOrders = isOwner ? ownerState.orders : borrowerState.allOrders;
    for (final entry in sourceOrders) {
      if (entry.id == widget.orderId) {
        order = entry;
        break;
      }
    }
    order ??= _fallbackOrder;

    final isUpdatingStatus = isOwner
        ? (ownerState is OwnerOrdersLoaded &&
              order != null &&
              ownerState.updatingOrderId == order.id)
        : (borrowerState is BorrowerOrdersLoaded &&
              order != null &&
              borrowerState.updatingOrderId == order.id);

    final isUpdatingPayment = isOwner &&
        ownerState is OwnerOrdersLoaded &&
        order != null &&
        ownerState.updatingPaymentOrderId == order.id;

    final isLoadingList = isOwner
        ? ownerState is OwnerOrdersLoading
        : borrowerState is BorrowerOrdersLoading;

    return MultiBlocListener(
      listeners: [
        BlocListener<BorrowerOrdersCubit, BorrowerOrdersState>(
          listenWhen: (previous, current) {
            if (isOwner || current is! BorrowerOrdersLoaded) return false;
            final prevError = previous is BorrowerOrdersLoaded
                ? previous.actionError
                : null;
            final prevSuccess = previous is BorrowerOrdersLoaded
                ? previous.actionSuccess
                : null;
            return (current.actionError != null &&
                    current.actionError != prevError) ||
                (current.actionSuccess != null &&
                    current.actionSuccess != prevSuccess);
          },
          listener: (context, state) {
            if (state is! BorrowerOrdersLoaded) return;
            if (state.actionError != null) {
              _showSnackBar(
                context,
                message: state.actionError!,
                icon: PhosphorIconsRegular.warningCircle,
                backgroundColor: palette.error,
              );
            } else if (state.actionSuccess != null) {
              _showSnackBar(
                context,
                message: state.actionSuccess!,
                icon: PhosphorIconsRegular.checkCircle,
                backgroundColor: palette.success,
              );
            }
            context.read<BorrowerOrdersCubit>().clearActionFeedback();
          },
        ),
        BlocListener<OwnerOrdersCubit, OwnerOrdersState>(
          listenWhen: (previous, current) {
            if (!isOwner || current is! OwnerOrdersLoaded) return false;
            final prevError = previous is OwnerOrdersLoaded
                ? previous.actionError
                : null;
            final prevSuccess = previous is OwnerOrdersLoaded
                ? previous.actionSuccess
                : null;
            return (current.actionError != null &&
                    current.actionError != prevError) ||
                (current.actionSuccess != null &&
                    current.actionSuccess != prevSuccess);
          },
          listener: (context, state) {
            if (state is! OwnerOrdersLoaded) return;
            if (state.actionError != null) {
              _showSnackBar(
                context,
                message: state.actionError!,
                icon: PhosphorIconsRegular.warningCircle,
                backgroundColor: palette.error,
              );
            } else if (state.actionSuccess != null) {
              _showSnackBar(
                context,
                message: state.actionSuccess!,
                icon: PhosphorIconsRegular.checkCircle,
                backgroundColor: palette.success,
              );
            }
            context.read<OwnerOrdersCubit>().clearActionFeedback();
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('${AppRoutes.home}?tab=1');
              }
            },
            icon: const BackButtonIcon(),
            tooltip: l10n.commonClose,
          ),
          title: Text(l10n.orderDetailsTitle),
        ),
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: palette.warmPaperGradient),
          child: order == null
              ? _buildLoadingOrNotFound(context, isLoadingList)
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Timeline Header Card
                      KitabiCard(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        order.orderNumber,
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                          color: palette.deepInk,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        isOwner
                                            ? '${l10n.orderDetailsPlacedOn(DateFormat.yMMMd(locale.languageCode).format(order.createdAt))} • ${l10n.formatRelativeTime(order.createdAt)}'
                                            : l10n.orderDetailsPlacedOn(
                                                DateFormat.yMMMd(
                                                  locale.languageCode,
                                                ).format(order.createdAt),
                                              ),
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: palette.mutedSepia,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                _StatusPillBadge(
                                  icon: order.status.icon,
                                  label: order.status.localizedLabel(l10n),
                                  color: order.status.statusColor(palette),
                                  backgroundColor: order.status.statusSoftColor(
                                    palette,
                                  ),
                                ),
                              ],
                            ),
                            if (isOwner) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _StatusPillBadge(
                                    icon: PhosphorIconsRegular.creditCard,
                                    label: order.paymentStatus.localizedLabel(
                                      l10n,
                                    ),
                                    color: order.paymentStatus.statusColor(
                                      palette,
                                    ),
                                    backgroundColor: order.paymentStatus
                                        .statusSoftColor(palette),
                                  ),
                                ],
                              ),
                            ],
                            const SizedBox(height: 18),
                            Text(
                              l10n.orderDetailsTimelineHeading,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: palette.mutedSepia,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            OrderStatusStepper(currentStatus: order.status),
                            if (order.isRejected &&
                                order.hasRejectionReason) ...[
                              const SizedBox(height: 12),
                              Container(
                                key: const ValueKey(
                                  'order-details-rejection-reason',
                                ),
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: palette.errorSoft.withValues(
                                    alpha: 0.72,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: palette.error.withValues(
                                      alpha: 0.28,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      PhosphorIconsRegular.info,
                                      size: 16,
                                      color: palette.error,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '${l10n.orderRejectionReasonLabel}: ${order.rejectionReason!}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(
                                          color: palette.deepInk,
                                          fontWeight: FontWeight.w600,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      if (isOwner) ...[
                        const SizedBox(height: 14),
                        // Owner-only Borrower Info Card
                        KitabiCard(
                          entranceDelay: const Duration(milliseconds: 35),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    PhosphorIconsRegular.user,
                                    size: 18,
                                    color: palette.espressoBrown,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      l10n.orderDetailsBorrowerHeading,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                        color: palette.deepInk,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _SummaryInfoRow(
                                icon: PhosphorIconsRegular.user,
                                label: l10n.orderDetailsBorrowerName,
                                value: order.borrowerName,
                              ),
                              const SizedBox(height: 10),
                              _SummaryInfoRow(
                                icon: PhosphorIconsRegular.phone,
                                label: l10n.orderDetailsBorrowerPhone,
                                value: order.borrowerPhone,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        // Owner-only Payment Status Settlement Card
                        KitabiCard(
                          entranceDelay: const Duration(milliseconds: 45),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    PhosphorIconsRegular.creditCard,
                                    size: 18,
                                    color: palette.espressoBrown,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      l10n.orderDetailsPaymentToggleHeading,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                        color: palette.deepInk,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.orderDetailsPaymentToggleHint,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: palette.mutedSepia,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (order.hasTransactionReference) ...[
                                _TransactionReferenceBanner(
                                  reference: order.transactionReference!,
                                  onCopy: () {
                                    Clipboard.setData(
                                      ClipboardData(
                                        text: order!.transactionReference!,
                                      ),
                                    );
                                    _showSnackBar(
                                      context,
                                      message: l10n.shamCashRefCopiedToast,
                                      icon: PhosphorIconsRegular.copy,
                                      backgroundColor: palette.espressoBrown,
                                    );
                                  },
                                ),
                                const SizedBox(height: 12),
                              ],
                              PaymentStatusToggle(
                                key: const ValueKey(
                                  'order-details-payment-toggle',
                                ),
                                status: order.paymentStatus,
                                isLoading: isUpdatingPayment,
                                onChanged: (nextStatus) => context
                                    .read<OwnerOrdersCubit>()
                                    .togglePaymentStatus(order!.id, nextStatus),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Borrower-only Live Book Return Countdown Card —
                      // appears strictly after the Library Owner marks the
                      // order as Received (`OrderStatus.received`).
                      if (!isOwner &&
                          order.status == OrderStatus.received &&
                          order.nearestReturnDate != null) ...[
                        const SizedBox(height: 14),
                        ReturnCountdownWidget(
                          key: const ValueKey('order-details-return-countdown'),
                          returnDate: order.nearestReturnDate!,
                          isArchived: false,
                          compact: false,
                        ),
                      ],

                      // Borrower-only Cancel Order Card (strictly before Owner approves)
                      if (!isOwner && order.status == OrderStatus.preparing) ...[
                        const SizedBox(height: 14),
                        KitabiCard(
                          entranceDelay: const Duration(milliseconds: 45),
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                l10n.ordersCancelPendingHint,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: palette.mutedSepia,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                key: const ValueKey('order-details-cancel-btn'),
                                onPressed: isUpdatingStatus
                                    ? null
                                    : () => _confirmAndCancelOrder(
                                          context,
                                          order: order!,
                                        ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: palette.error,
                                  side: BorderSide(
                                    color: palette.error.withValues(alpha: 0.45),
                                  ),
                                  backgroundColor: palette.errorSoft.withValues(
                                    alpha: 0.45,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: isUpdatingStatus
                                    ? SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: palette.error,
                                        ),
                                      )
                                    : const Icon(
                                        PhosphorIconsRegular.xCircle,
                                        size: 18,
                                      ),
                                label: Text(
                                  l10n.ordersCancelBtn,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: palette.error,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      if (isOwner && !order.isRejected) ...[
                        const SizedBox(height: 14),
                        // Owner-only Interactive Order Status Switcher Card
                        KitabiCard(
                          entranceDelay: const Duration(milliseconds: 50),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    PhosphorIconsRegular.arrowsClockwise,
                                    size: 18,
                                    color: palette.espressoBrown,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      l10n.orderDetailsStatusSwitcherHeading,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                        color: palette.deepInk,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.orderDetailsStatusSwitcherHint,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: palette.mutedSepia,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  for (var i = 0;
                                      i < OrderStatus.progressionSteps.length;
                                      i++) ...[
                                    if (i > 0) const SizedBox(width: 8),
                                    Expanded(
                                      child: _StatusActionChip(
                                        key: ValueKey(
                                          'order-status-${OrderStatus.progressionSteps[i].apiValue}',
                                        ),
                                        status: OrderStatus.progressionSteps[i],
                                        selected: order.status ==
                                            OrderStatus.progressionSteps[i],
                                        isLoading: isUpdatingStatus,
                                        onTap: isUpdatingStatus
                                            ? null
                                            : () => _confirmAndUpdateStatus(
                                                  context,
                                                  order: order!,
                                                  targetStatus: OrderStatus
                                                      .progressionSteps[i],
                                                  isOwner: isOwner,
                                                ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (order.status != OrderStatus.received) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    key: const ValueKey(
                                      'order-details-reject-btn',
                                    ),
                                    onPressed: isUpdatingStatus
                                        ? null
                                        : () => _confirmAndRejectOrder(
                                              context,
                                              order: order!,
                                            ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: palette.error,
                                      side: BorderSide(
                                        color: palette.error.withValues(
                                          alpha: 0.45,
                                        ),
                                      ),
                                      backgroundColor: palette.errorSoft
                                          .withValues(alpha: 0.45),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 11,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(
                                      PhosphorIconsRegular.xCircle,
                                      size: 18,
                                    ),
                                    label: Text(
                                      l10n.ownerOrderRejectBtn,
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(
                                        color: palette.error,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),
                      Text(
                        l10n.orderDetailsBooksHeading,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: palette.deepInk,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),

                      for (var i = 0; i < order.items.length; i++) ...[
                        _OrderDetailBookCard(
                          item: order.items[i],
                          showCountdown: order.status == OrderStatus.received,
                          index: i,
                        ),
                        const SizedBox(height: 10),
                      ],

                      const SizedBox(height: 6),
                      if (isOwner)
                        KitabiCard(
                          entranceDelay: const Duration(milliseconds: 140),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.orderDetailsSummaryHeading,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: palette.deepInk,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 12),
                              _SummaryInfoRow(
                                icon: PhosphorIconsRegular.mapPin,
                                label: l10n.authLocationLabel,
                                value: order.location,
                              ),
                              const SizedBox(height: 10),
                              _SummaryInfoRow(
                                icon: order.paymentMethod.icon,
                                label: l10n.authPaymentLabel,
                                value: order.hasTransactionReference
                                    ? order.paymentMethod.localizedLabel(l10n)
                                    : (order.paymentInfo.isNotEmpty
                                          ? order.paymentInfo
                                          : order.paymentMethod.localizedLabel(
                                              l10n,
                                            )),
                              ),
                              if (order.hasTransactionReference) ...[
                                const SizedBox(height: 10),
                                _TransactionReferenceBanner(
                                  key: const ValueKey(
                                    'order-details-transaction-ref',
                                  ),
                                  reference: order.transactionReference!,
                                  onCopy: () {
                                    Clipboard.setData(
                                      ClipboardData(
                                        text: order!.transactionReference!,
                                      ),
                                    );
                                    _showSnackBar(
                                      context,
                                      message: l10n.shamCashRefCopiedToast,
                                      icon: PhosphorIconsRegular.copy,
                                      backgroundColor: palette.espressoBrown,
                                    );
                                  },
                                ),
                              ],
                              const SizedBox(height: 12),
                              Divider(color: palette.parchmentBorder),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${l10n.cartTotalBooksLabel}: ${order.totalBooksCount}',
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                        color: palette.mutedSepia,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    l10n.formatPrice(order.totalPrice),
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      color: palette.espressoBrown,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )
                      else
                        KitabiCard(
                          entranceDelay: const Duration(milliseconds: 140),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${l10n.cartTotalBooksLabel}: ${order.totalBooksCount}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: palette.mutedSepia,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                l10n.formatPrice(order.totalPrice),
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: palette.espressoBrown,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildLoadingOrNotFound(
    BuildContext context,
    bool isLoadingList,
  ) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    if (isLoadingList || _isFetchingFallback) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          KitabiShimmer.box(height: 180),
          const SizedBox(height: 14),
          KitabiShimmer.box(height: 140),
          const SizedBox(height: 14),
          const KitabiShimmerBookCard(),
        ],
      );
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: KitabiCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                PhosphorIconsRegular.warningCircle,
                size: 38,
                color: palette.error,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.orderDetailsNotFound,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: palette.deepInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              KitabiAnimatedButton(
                label: l10n.cartGoToOrders,
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('${AppRoutes.home}?tab=1');
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPillBadge extends StatelessWidget {
  const _StatusPillBadge({
    required this.icon,
    required this.label,
    required this.color,
    required this.backgroundColor,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusActionChip extends StatelessWidget {
  const _StatusActionChip({
    super.key,
    required this.status,
    required this.selected,
    required this.isLoading,
    required this.onTap,
  });

  final OrderStatus status;
  final bool selected;
  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final statusColor = status.statusColor(palette);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? statusColor : palette.softBeige,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? statusColor : palette.parchmentBorder,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                status.icon,
                size: 18,
                color: selected ? palette.warmIvory : statusColor,
              ),
              const SizedBox(height: 5),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  status.localizedLabel(l10n),
                  maxLines: 1,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: selected ? palette.warmIvory : palette.deepInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderDetailBookCard extends StatelessWidget {
  const _OrderDetailBookCard({
    required this.item,
    required this.showCountdown,
    required this.index,
  });

  final OrderItemModel item;
  final bool showCountdown;
  final int index;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);

    final formattedReturn = DateFormat.yMMMd(
      locale.languageCode,
    ).format(item.returnDate);

    final (String countdownLabel, Color badgeColor, Color badgeBg)? countdown =
        showCountdown ? _resolveCountdown(item.daysFrom(), l10n, palette) : null;

    return StaggeredListItem(
      index: index,
      child: KitabiCard(
        animateEntrance: false,
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 54,
              height: 76,
              child: BookCoverView(
                book: BookModel.fromJson(<String, dynamic>{
                  'id': item.bookId,
                  'title': item.bookTitle,
                  'author': item.bookAuthor,
                  'category_id': 0,
                  'available_quantity': 1,
                  'price': item.unitPrice,
                  'description': '',
                  'cover_url': item.bookCoverUrl,
                }),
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
                  const SizedBox(height: 2),
                  Text(
                    item.bookAuthor,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.mutedSepia,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: palette.softBeige,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          l10n.orderDetailsQtyLabel(item.quantity),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.espressoDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        l10n.formatPrice(item.lineTotal),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: palette.espressoBrown,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            PhosphorIconsRegular.calendarCheck,
                            size: 14,
                            color: palette.espressoBrown,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '${l10n.cartReturnDateLabel}: $formattedReturn',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.deepInk,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (countdown != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: countdown.$3,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            countdown.$1,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: countdown.$2,
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  (String, Color, Color) _resolveCountdown(
    int days,
    AppLocalizations l10n,
    KitabiPalette palette,
  ) {
    if (days > 0) {
      return (
        l10n.orderDetailsDaysRemaining(days),
        palette.info,
        palette.infoSoft,
      );
    }
    if (days == 0) {
      return (
        l10n.orderDetailsDueToday,
        palette.warning,
        palette.warningSoft,
      );
    }
    return (
      l10n.orderDetailsOverdueDays(-days),
      palette.error,
      palette.errorSoft,
    );
  }
}

class _SummaryInfoRow extends StatelessWidget {
  const _SummaryInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: palette.espressoBrown),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.mutedSepia,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.deepInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TransactionReferenceBanner extends StatelessWidget {
  const _TransactionReferenceBanner({
    super.key,
    required this.reference,
    required this.onCopy,
  });

  final String reference;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.honeyGoldSoft.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: palette.honeyGold.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: palette.warmIvory,
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(
              PhosphorIconsRegular.hash,
              size: 16,
              color: palette.espressoBrown,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.shamCashRefSummaryLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.mutedSepia,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    reference,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: palette.espressoDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: palette.warmIvory,
            borderRadius: BorderRadius.circular(9),
            child: InkWell(
              onTap: onCopy,
              borderRadius: BorderRadius.circular(9),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: palette.parchmentBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsRegular.copy,
                      size: 13,
                      color: palette.espressoBrown,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.shamCashRefCopyBtn,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.espressoBrown,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
