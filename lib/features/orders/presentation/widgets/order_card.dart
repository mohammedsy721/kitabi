import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../books/data/models/book_model.dart';
import '../../../books/presentation/widgets/book_card.dart';
import '../../data/models/order_enums.dart';
import '../../data/models/order_item_model.dart';
import '../../data/models/order_model.dart';
import 'order_status_stepper.dart';
import 'return_countdown_widget.dart';

/// Warm parchment summary card representing a borrowing order in the Borrower's
/// active list or archive.
///
/// Displays live status progress, book thumbnails, a live return countdown
/// timer, total price, and a Cancel Order button ONLY before the Library Owner
/// approves/dispatches the order (`status == OrderStatus.preparing`).
class OrderCard extends StatelessWidget {
  const OrderCard({
    super.key,
    required this.order,
    required this.index,
    required this.onTap,
    this.onCancelTap,
    this.isUpdating = false,
  });

  final OrderModel order;
  final int index;
  final VoidCallback onTap;
  final VoidCallback? onCancelTap;
  final bool isUpdating;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);

    final statusColor = order.status.statusColor(palette);
    final statusSoft = order.status.statusSoftColor(palette);

    final createdLabel = DateFormat.yMMMd(
      locale.languageCode,
    ).format(order.createdAt);
    final nearestReturn = order.nearestReturnDate;
    final canCancel =
        order.status == OrderStatus.preparing && onCancelTap != null;

    return StaggeredListItem(
      index: index,
      child: KitabiCard(
        animateEntrance: false,
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: order number, placed date, and status badge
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
                      Text(
                        '$createdLabel • ${l10n.ordersItemsCount(order.totalBooksCount)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.mutedSepia,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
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
                      Icon(
                        order.status.icon,
                        size: 14,
                        color: statusColor,
                      ),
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

            const SizedBox(height: 14),
            OrderStatusStepper(
              currentStatus: order.status,
              compact: true,
            ),

            const SizedBox(height: 14),
            // Mini cover previews + concise item titles
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.parchmentCream.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.parchmentBorder),
              ),
              child: Row(
                children: [
                  _MiniCoversCluster(items: order.items),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final item in order.items.take(2))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 2),
                            child: Text(
                              '${item.bookTitle} ×${item.quantity}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: palette.deepInk,
                                fontWeight: FontWeight.w600,
                              ),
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
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.formatPrice(order.totalPrice),
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: palette.espressoBrown,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),

            if (order.isRejected && order.hasRejectionReason) ...[
              const SizedBox(height: 12),
              Container(
                key: ValueKey('order-card-rejection-reason-${order.id}'),
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: palette.errorSoft.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: palette.error.withValues(alpha: 0.28),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      PhosphorIconsRegular.info,
                      size: 15,
                      color: palette.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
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
                ),
              ),
            ] else if (nearestReturn != null &&
                order.status == OrderStatus.received) ...[
              const SizedBox(height: 12),
              ReturnCountdownWidget(
                key: ValueKey('order-card-countdown-${order.id}'),
                returnDate: nearestReturn,
                isArchived: false,
                compact: true,
              ),
            ] else if (nearestReturn != null && !order.isRejected) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.calendarCheck,
                    size: 14,
                    color: palette.mutedSepia,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${l10n.cartReturnDateLabel}: ${DateFormat.yMMMd(locale.languageCode).format(nearestReturn)} • ${l10n.ordersReturnStartsOnReceive}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.mutedSepia,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],

            if (canCancel) ...[
              const SizedBox(height: 10),
              Divider(color: palette.parchmentBorder, height: 1),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.ordersCancelPendingHint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.mutedSepia,
                        height: 1.35,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      key: ValueKey('order-cancel-btn-${order.id}'),
                      onTap: isUpdating ? null : onCancelTap,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: palette.errorSoft.withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: palette.error.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isUpdating)
                              SizedBox(
                                width: 13,
                                height: 13,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: palette.error,
                                ),
                              )
                            else
                              Icon(
                                PhosphorIconsRegular.xCircle,
                                size: 15,
                                color: palette.error,
                              ),
                            const SizedBox(width: 5),
                            Text(
                              l10n.ordersCancelBtn,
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
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniCoversCluster extends StatelessWidget {
  const _MiniCoversCluster({required this.items});

  final List<OrderItemModel> items;

  @override
  Widget build(BuildContext context) {
    final visible = items.take(2).toList(growable: false);
    if (visible.isEmpty) return const SizedBox.shrink();

    final clusterWidth = visible.length > 1 ? 56.0 : 40.0;
    return SizedBox(
      width: clusterWidth,
      height: 54,
      child: Stack(
        children: [
          for (var i = 0; i < visible.length; i++)
            PositionedDirectional(
              start: i * 16.0,
              top: i * 2.0,
              width: 38,
              height: 50,
              child: BookCoverView(
                book: BookModel.fromJson(<String, dynamic>{
                  'id': visible[i].bookId,
                  'title': visible[i].bookTitle,
                  'author': visible[i].bookAuthor,
                  'category_id': 0,
                  'available_quantity': 1,
                  'price': visible[i].unitPrice,
                  'description': '',
                  'cover_url': visible[i].bookCoverUrl,
                }),
                compact: true,
                borderRadius: BorderRadius.circular(7),
              ),
            ),
        ],
      ),
    );
  }
}
