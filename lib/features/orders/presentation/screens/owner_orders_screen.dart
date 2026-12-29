import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../notifications/presentation/widgets/notification_bell_button.dart';
import '../../../wallet/presentation/widgets/owner_wallet_button.dart';
import '../../data/models/order_enums.dart';
import '../../data/models/order_model.dart';
import '../cubit/owner_orders_cubit.dart';
import '../cubit/owner_orders_state.dart';
import '../widgets/order_quick_status_sheet.dart';
import '../widgets/owner_order_card.dart';
import '../widgets/reject_order_dialog.dart';

/// Library Owner Incoming Orders dashboard featuring dual Order Status &
/// Payment Status filters, quick order status updates (deducting stock on
/// `sent`), and one-tap `unpaid`/`paid` payment settlement toggles.
class OwnerOrdersScreen extends StatelessWidget {
  const OwnerOrdersScreen({super.key});

  Future<void> _openQuickStatusSheet(
    BuildContext context, {
    required OrderModel order,
  }) async {
    final ordersCubit = context.read<OwnerOrdersCubit>();
    final chosen = await showOrderQuickStatusSheet(context, order: order);
    if (chosen != null && chosen != order.status) {
      await ordersCubit.changeOrderStatus(order.id, chosen);
    }
  }

  Future<void> _openRejectOrderDialog(
    BuildContext context, {
    required OrderModel order,
  }) async {
    final ordersCubit = context.read<OwnerOrdersCubit>();
    final reason = await showRejectOrderDialog(context, order: order);
    if (reason != null) {
      await ordersCubit.rejectOrder(
        order.id,
        reason: reason.isEmpty ? null : reason,
      );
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

    return BlocConsumer<OwnerOrdersCubit, OwnerOrdersState>(
      listenWhen: (previous, current) {
        if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
        if (current is! OwnerOrdersLoaded) return false;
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
      builder: (context, state) {
        final cubit = context.read<OwnerOrdersCubit>();
        final orders = state.orders;
        final statusFilter = state.statusFilter;
        final paymentFilter = state.paymentFilter;
        final updatingOrderId = state is OwnerOrdersLoaded
            ? state.updatingOrderId
            : null;
        final updatingPaymentOrderId = state is OwnerOrdersLoaded
            ? state.updatingPaymentOrderId
            : null;

        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: palette.espressoBrown,
            backgroundColor: palette.warmIvory,
            onRefresh: () => cubit.refreshOrders(),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.ownerOrdersTitle,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                      color: palette.deepInk,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    l10n.ownerOrdersSubtitle,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: palette.mutedSepia,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const OwnerWalletRequestsButton(
                              key: ValueKey('owner-orders-wallet-btn'),
                            ),
                            const SizedBox(width: 8),
                            const NotificationBellButton(),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Order status filter row
                        Text(
                          l10n.ownerOrdersStatusFilterLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.mutedSepia,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterChipBtn(
                                key: const ValueKey('owner-status-filter-all'),
                                label: l10n.ordersFilterAll,
                                selected: statusFilter == null,
                                onTap: () => cubit.setStatusFilter(null),
                              ),
                              for (final status in OrderStatus.values) ...[
                                const SizedBox(width: 8),
                                _FilterChipBtn(
                                  key: ValueKey(
                                    'owner-status-filter-${status.apiValue}',
                                  ),
                                  label: status.localizedLabel(l10n),
                                  icon: status.icon,
                                  selected: statusFilter == status,
                                  activeColor: status.statusColor(palette),
                                  onTap: () => cubit.setStatusFilter(status),
                                ),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(height: 10),
                        // Payment status filter row
                        Text(
                          l10n.ownerOrdersPaymentFilterLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.mutedSepia,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _FilterChipBtn(
                                key: const ValueKey('owner-payment-filter-all'),
                                label: l10n.ownerOrdersAllPayments,
                                selected: paymentFilter == null,
                                onTap: () => cubit.setPaymentFilter(null),
                              ),
                              for (final pStatus in PaymentStatus.values) ...[
                                const SizedBox(width: 8),
                                _FilterChipBtn(
                                  key: ValueKey(
                                    'owner-payment-filter-${pStatus.apiValue}',
                                  ),
                                  label: pStatus.localizedLabel(l10n),
                                  icon: pStatus == PaymentStatus.paid
                                      ? PhosphorIconsRegular.checkCircle
                                      : PhosphorIconsRegular.money,
                                  selected: paymentFilter == pStatus,
                                  activeColor: pStatus.statusColor(palette),
                                  onTap: () => cubit.setPaymentFilter(pStatus),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),

                if ((state is OwnerOrdersInitial ||
                        state is OwnerOrdersLoading) &&
                    orders.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                    sliver: SliverList.separated(
                      itemCount: 3,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) =>
                          const KitabiShimmerBookCard(),
                    ),
                  )
                else if (state is OwnerOrdersError && orders.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 110),
                        child: KitabiErrorView(
                          message: state.message,
                          onRetry: () => cubit.loadOrders(),
                        ),
                      ),
                    ),
                  )
                else if (orders.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 110),
                        child: KitabiCard(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: palette.honeyGoldSoft,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: palette.honeyGold.withValues(
                                      alpha: 0.4,
                                    ),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  PhosphorIconsRegular.funnel,
                                  size: 30,
                                  color: palette.espressoBrown,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                l10n.ownerOrdersEmptyTitle,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: palette.deepInk,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                l10n.ownerOrdersEmptySubtitle,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: palette.mutedSepia,
                                  height: 1.45,
                                ),
                              ),
                              if (statusFilter != null ||
                                  paymentFilter != null) ...[
                                const SizedBox(height: 18),
                                KitabiAnimatedButton(
                                  key: const ValueKey(
                                    'owner-orders-reset-filters-btn',
                                  ),
                                  label: l10n.ownerOrdersResetFilters,
                                  leadingIcon:
                                      PhosphorIconsRegular.arrowsClockwise,
                                  expanded: true,
                                  onPressed: () => cubit.resetFilters(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                    sliver: SliverList.separated(
                      itemCount: orders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final order = orders[index];
                        return OwnerOrderCard(
                          key: ValueKey('owner-order-card-${order.id}'),
                          order: order,
                          index: index,
                          isUpdatingStatus: updatingOrderId == order.id,
                          isUpdatingPayment: updatingPaymentOrderId == order.id,
                          onTap: () => context.push(
                            AppRoutes.orderDetailPath(order.id),
                          ),
                          onQuickStatusTap: () => _openQuickStatusSheet(
                            context,
                            order: order,
                          ),
                          onRejectTap:
                              (!order.isRejected &&
                                  order.status != OrderStatus.received)
                              ? () => _openRejectOrderDialog(
                                  context,
                                  order: order,
                                )
                              : null,
                          onPaymentStatusChanged: (nextStatus) =>
                              cubit.togglePaymentStatus(order.id, nextStatus),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FilterChipBtn extends StatelessWidget {
  const _FilterChipBtn({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.activeColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final selectedBg = activeColor ?? palette.espressoBrown;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? selectedBg : palette.warmIvory,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? selectedBg : palette.parchmentBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? palette.warmIvory : palette.espressoBrown,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: selected ? palette.warmIvory : palette.deepInk,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
