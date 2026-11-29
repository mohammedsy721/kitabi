import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/order_enums.dart';
import '../../data/models/order_model.dart';

/// Opens the tactile warm-parchment status selection bottom sheet shared by
/// Borrower and Owner order views. Returns the chosen [OrderStatus] if picked.
Future<OrderStatus?> showOrderQuickStatusSheet(
  BuildContext context, {
  required OrderModel order,
}) {
  final palette = context.kitabiColors;
  final theme = Theme.of(context);
  final l10n = context.l10n;

  return showModalBottomSheet<OrderStatus>(
    context: context,
    useSafeArea: true,
    backgroundColor: palette.warmIvory,
    shape: RoundedRectangleBorder(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      side: BorderSide(color: palette.parchmentBorder),
    ),
    builder: (sheetContext) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.parchmentBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '${l10n.ordersUpdateStatusBtn} • ${order.orderNumber}',
              style: theme.textTheme.titleMedium?.copyWith(
                color: palette.deepInk,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.orderDetailsStatusSwitcherHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.mutedSepia,
              ),
            ),
            const SizedBox(height: 14),
            for (final status in OrderStatus.values) ...[
              _StatusOptionTile(
                status: status,
                isSelected: status == order.status,
                onTap: () => Navigator.of(sheetContext).pop(status),
              ),
              const SizedBox(height: 8),
            ],
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: palette.infoSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: palette.info.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsRegular.info,
                    size: 16,
                    color: palette.info,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.orderDetailsSentStockNotice,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.deepInk,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _StatusOptionTile extends StatelessWidget {
  const _StatusOptionTile({
    required this.status,
    required this.isSelected,
    required this.onTap,
  });

  final OrderStatus status;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final statusColor = status.statusColor(palette);

    return Material(
      color: isSelected
          ? status.statusSoftColor(palette)
          : palette.parchmentCream,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: ValueKey('quick-status-option-${status.apiValue}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? statusColor : palette.parchmentBorder,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(status.icon, size: 20, color: statusColor),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  status.localizedLabel(l10n),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: palette.deepInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (isSelected)
                Icon(
                  PhosphorIconsRegular.checkCircle,
                  size: 18,
                  color: statusColor,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
