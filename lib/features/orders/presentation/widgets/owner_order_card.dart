import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../data/models/order_enums.dart';
import '../../data/models/order_model.dart';
import 'order_status_stepper.dart';
import 'payment_status_toggle.dart';

/// Library Owner order management card showing Borrower contact details,
/// status stepper, book summary, inline payment settlement toggle, and quick
/// status action trigger.
class OwnerOrderCard extends StatelessWidget {
  const OwnerOrderCard({
    super.key,
    required this.order,
    required this.index,
    required this.onTap,
    required this.onQuickStatusTap,
    required this.onPaymentStatusChanged,
    this.onRejectTap,
    this.isUpdatingStatus = false,
    this.isUpdatingPayment = false,
  });

  final OrderModel order;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onQuickStatusTap;
  final ValueChanged<PaymentStatus> onPaymentStatusChanged;
  final VoidCallback? onRejectTap;
  final bool isUpdatingStatus;
  final bool isUpdatingPayment;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    final statusColor = order.status.statusColor(palette);
    final statusSoft = order.status.statusSoftColor(palette);
    final elapsedLabel = l10n.formatRelativeTime(order.createdAt);

    return StaggeredListItem(
      index: index,
      child: KitabiCard(
        animateEntrance: false,
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row: Order number, date, and order status badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: palette.softBeige,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: palette.parchmentBorder),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    PhosphorIconsRegular.receipt,
                    size: 19,
                    color: palette.espressoBrown,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.orderNumber,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: palette.deepInk,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(
                            PhosphorIconsRegular.clock,
                            size: 13,
                            color: palette.espressoBrown,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '$elapsedLabel • ${l10n.ordersItemsCount(order.totalBooksCount)}',
                              key: ValueKey('owner-order-elapsed-${order.id}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.mutedSepia,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusSoft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(order.status.icon, size: 14, color: statusColor),
                      const SizedBox(width: 5),
                      Text(
                        order.status.localizedLabel(l10n),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Borrower contact & delivery info pill
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.parchmentCream.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.parchmentBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.user,
                        size: 15,
                        color: palette.espressoBrown,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          order.borrowerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: palette.deepInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        PhosphorIconsRegular.phone,
                        size: 14,
                        color: palette.mutedSepia,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        order.borrowerPhone,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.espressoDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        PhosphorIconsRegular.mapPin,
                        size: 14,
                        color: palette.mutedSepia,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          order.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.mutedSepia,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),
            OrderStatusStepper(
              currentStatus: order.status,
              compact: true,
            ),

            if (order.isRejected && order.hasRejectionReason) ...[
              const SizedBox(height: 10),
              Container(
                key: ValueKey('owner-order-rejection-reason-${order.id}'),
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: palette.errorSoft.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: palette.error.withValues(alpha: 0.28),
                  ),
                ),
                child: Text(
                  '${l10n.orderRejectionReasonLabel}: ${order.rejectionReason!}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.deepInk,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),
            // Books concise list
            for (final item in order.items.take(2))
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.bookBookmark,
                      size: 13,
                      color: palette.espressoBrown,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${item.bookTitle} ×${item.quantity}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.deepInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (order.items.length > 2)
              Text(
                '+${order.items.length - 2}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.mutedSepia,
                  fontWeight: FontWeight.w700,
                ),
              ),

            const SizedBox(height: 10),
            Divider(color: palette.parchmentBorder, height: 1),
            const SizedBox(height: 10),

            // Footer: Inline Payment Status Toggle, Total Price, and Update Status CTA
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: PaymentStatusToggle(
                      key: ValueKey('owner-order-payment-toggle-${order.id}'),
                      status: order.paymentStatus,
                      compact: true,
                      isLoading: isUpdatingPayment,
                      onChanged: onPaymentStatusChanged,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.formatPrice(order.totalPrice),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.espressoBrown,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            if (!order.isRejected) ...[
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.end,
                  children: [
                    if (onRejectTap != null &&
                        order.status != OrderStatus.received)
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: ValueKey('owner-order-reject-${order.id}'),
                          onTap: isUpdatingStatus ? null : onRejectTap,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: palette.errorSoft.withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: palette.error.withValues(alpha: 0.38),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  PhosphorIconsRegular.xCircle,
                                  size: 14,
                                  color: palette.error,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  l10n.ownerOrderRejectBtn,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: palette.error,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: ValueKey('owner-order-quick-status-${order.id}'),
                        onTap: isUpdatingStatus ? null : onQuickStatusTap,
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: palette.softBeige,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: palette.parchmentBorder),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isUpdatingStatus)
                                SizedBox(
                                  width: 13,
                                  height: 13,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: palette.espressoBrown,
                                  ),
                                )
                              else
                                Icon(
                                  PhosphorIconsRegular.arrowsClockwise,
                                  size: 14,
                                  color: palette.espressoBrown,
                                ),
                              const SizedBox(width: 6),
                              Text(
                                l10n.ordersUpdateStatusBtn,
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
              ),
            ],
          ],
        ),
      ),
    );
  }
}
