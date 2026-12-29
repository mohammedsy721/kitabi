import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../notifications/presentation/widgets/notification_bell_button.dart';
import '../../../wallet/presentation/widgets/customer_wallet_button.dart';
import '../../data/models/order_enums.dart';
import '../../data/models/order_model.dart';
import '../cubit/borrower_orders_cubit.dart';
import '../cubit/borrower_orders_state.dart';
import '../widgets/order_card.dart';

/// Borrower's Orders & Previously Borrowed Archive view (`Active` vs `Archive`).
class BorrowerOrdersScreen extends StatelessWidget {
  const BorrowerOrdersScreen({
    super.key,
    this.onBrowseBooksTap,
  });

  /// Optional callback used inside [MainShellScreen] to jump directly to the
  /// Library Catalog tab when the borrower taps "Browse Books".
  final VoidCallback? onBrowseBooksTap;

  Future<void> _confirmAndCancelOrder(
    BuildContext context, {
    required OrderModel order,
  }) async {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final ordersCubit = context.read<BorrowerOrdersCubit>();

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
      await ordersCubit.cancelOrder(order.id);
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
    final userId = context.select<AuthCubit, int?>(
      (cubit) => cubit.currentUser?.id,
    );

    return BlocConsumer<BorrowerOrdersCubit, BorrowerOrdersState>(
      listenWhen: (previous, current) {
        if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
        if (current is! BorrowerOrdersLoaded) return false;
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
      builder: (context, state) {
        final cubit = context.read<BorrowerOrdersCubit>();
        final allOrders = state.allOrders;
        final activeFilter = state.filter;
        final activeCount = allOrders.where((o) => o.isActive).length;
        final archiveCount = allOrders.where((o) => o.isArchived).length;
        final filteredOrders = switch (activeFilter) {
          OrdersFilter.all => allOrders,
          OrdersFilter.active =>
            allOrders.where((o) => o.isActive).toList(growable: false),
          OrdersFilter.archive =>
            allOrders.where((o) => o.isArchived).toList(growable: false),
        };
        final updatingOrderId = state is BorrowerOrdersLoaded
            ? state.updatingOrderId
            : null;

        return SafeArea(
          bottom: false,
          child: RefreshIndicator(
            color: palette.espressoBrown,
            backgroundColor: palette.warmIvory,
            onRefresh: () => cubit.refreshOrders(borrowerId: userId),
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
                                    l10n.ordersTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                      color: palette.deepInk,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    l10n.ordersSubtitle,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: palette.mutedSepia,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const CustomerWalletButton(
                              key: ValueKey('borrower-orders-wallet-btn'),
                            ),
                            const SizedBox(width: 8),
                            Tooltip(
                              message: l10n.reportsBorrowerTitle,
                              child: Material(
                                color: palette.warmIvory,
                                shape: CircleBorder(
                                  side: BorderSide(
                                    color: palette.parchmentBorder,
                                    width: 1.1,
                                  ),
                                ),
                                child: InkWell(
                                  key: const ValueKey(
                                    'borrower-orders-reports-btn',
                                  ),
                                  onTap: () => context.push(AppRoutes.reports),
                                  customBorder: const CircleBorder(),
                                  child: SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: Icon(
                                      PhosphorIconsRegular.chartBar,
                                      size: 20,
                                      color: palette.espressoBrown,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const NotificationBellButton(),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _OrdersSegmentedFilter(
                          selectedFilter: activeFilter,
                          totalCount: allOrders.length,
                          activeCount: activeCount,
                          archiveCount: archiveCount,
                          onSelect: cubit.setFilter,
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),

                if ((state is BorrowerOrdersInitial ||
                        state is BorrowerOrdersLoading) &&
                    allOrders.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: SliverList.separated(
                      itemCount: 3,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) =>
                          const KitabiShimmerBookCard(),
                    ),
                  )
                else if (state is BorrowerOrdersError && allOrders.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: KitabiErrorView(
                          message: state.message,
                          onRetry: () => cubit.loadOrders(borrowerId: userId),
                        ),
                      ),
                    ),
                  )
                else if (filteredOrders.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                        child: _OrdersEmptyState(
                          filter: activeFilter,
                          onBrowseBooks: onBrowseBooksTap ??
                              () => context.go(AppRoutes.home),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                    sliver: SliverList.separated(
                      itemCount: filteredOrders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final order = filteredOrders[index];
                        return OrderCard(
                          key: ValueKey('order-card-${order.id}'),
                          order: order,
                          index: index,
                          isUpdating: updatingOrderId == order.id,
                          onTap: () => context.push(
                            AppRoutes.orderDetailPath(order.id),
                          ),
                          onCancelTap: order.status == OrderStatus.preparing
                              ? () => _confirmAndCancelOrder(
                                    context,
                                    order: order,
                                  )
                              : null,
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

class _OrdersSegmentedFilter extends StatelessWidget {
  const _OrdersSegmentedFilter({
    required this.selectedFilter,
    required this.totalCount,
    required this.activeCount,
    required this.archiveCount,
    required this.onSelect,
  });

  final OrdersFilter selectedFilter;
  final int totalCount;
  final int activeCount;
  final int archiveCount;
  final ValueChanged<OrdersFilter> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final l10n = context.l10n;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.softBeige,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.parchmentBorder),
      ),
      child: Row(
        children: [
          _FilterPill(
            key: const ValueKey('orders-filter-all'),
            label: '${l10n.ordersFilterAll} ($totalCount)',
            selected: selectedFilter == OrdersFilter.all,
            onTap: () => onSelect(OrdersFilter.all),
          ),
          _FilterPill(
            key: const ValueKey('orders-filter-active'),
            label: '${l10n.ordersFilterActive} ($activeCount)',
            selected: selectedFilter == OrdersFilter.active,
            onTap: () => onSelect(OrdersFilter.active),
          ),
          _FilterPill(
            key: const ValueKey('orders-filter-archive'),
            label: '${l10n.ordersFilterArchive} ($archiveCount)',
            selected: selectedFilter == OrdersFilter.archive,
            onTap: () => onSelect(OrdersFilter.archive),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? palette.espressoBrown : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: palette.warmShadow,
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected ? palette.warmIvory : palette.mutedSepia,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OrdersEmptyState extends StatelessWidget {
  const _OrdersEmptyState({
    required this.filter,
    required this.onBrowseBooks,
  });

  final OrdersFilter filter;
  final VoidCallback onBrowseBooks;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    final (IconData icon, String title, String subtitle) = switch (filter) {
      OrdersFilter.all => (
        PhosphorIconsRegular.receipt,
        l10n.ordersEmptyAllTitle,
        l10n.ordersEmptyAllSubtitle,
      ),
      OrdersFilter.active => (
        PhosphorIconsRegular.hourglassMedium,
        l10n.ordersEmptyActiveTitle,
        l10n.ordersEmptyActiveSubtitle,
      ),
      OrdersFilter.archive => (
        PhosphorIconsRegular.archive,
        l10n.ordersEmptyArchiveTitle,
        l10n.ordersEmptyArchiveSubtitle,
      ),
    };

    return KitabiEmptyView(
      icon: icon,
      title: title,
      subtitle: subtitle,
      actionLabel: filter != OrdersFilter.archive ? l10n.cartBrowseBooks : null,
      actionIcon: PhosphorIconsRegular.books,
      onAction: filter != OrdersFilter.archive ? onBrowseBooks : null,
    );
  }
}
