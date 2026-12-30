// مؤشر مراحل حالة الطلب

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/order_enums.dart';

class OrderStatusStepper extends StatelessWidget {
  const OrderStatusStepper({
    super.key,
    required this.currentStatus,
    this.compact = false,
  });

  final OrderStatus currentStatus;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    if (currentStatus == OrderStatus.rejected) {
      return Container(
        key: const ValueKey('order-status-rejected-banner'),
        width: double.infinity,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 14,
          vertical: compact ? 10 : 12,
        ),
        decoration: BoxDecoration(
          color: palette.errorSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.error.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(
              PhosphorIconsRegular.xCircle,
              size: compact ? 18 : 22,
              color: palette.error,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.orderRejectedBannerTitle,
                style:
                    (compact
                            ? theme.textTheme.labelMedium
                            : theme.textTheme.titleSmall)
                        ?.copyWith(
                          color: palette.error,
                          fontWeight: FontWeight.w700,
                        ),
              ),
            ),
          ],
        ),
      );
    }

    const steps = OrderStatus.progressionSteps;
    final activeIndex = currentStatus.stepIndex;

    final nodeSize = compact ? 32.0 : 40.0;
    final iconSize = compact ? 16.0 : 20.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              _StepNode(
                status: steps[i],
                isCompleted:
                    i < activeIndex ||
                    (currentStatus == OrderStatus.received && i == activeIndex),
                isCurrent: i == activeIndex,
                nodeSize: nodeSize,
                iconSize: iconSize,
              ),
              if (i < steps.length - 1)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 340),
                    curve: Curves.easeOutCubic,
                    height: 3,
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: i < activeIndex
                          ? steps[i + 1].statusColor(palette)
                          : palette.parchmentBorder,
                    ),
                  ),
                ),
            ],
          ],
        ),
        SizedBox(height: compact ? 6 : 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < steps.length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Text(
                    steps[i].localizedLabel(l10n),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: i == 0
                        ? TextAlign.start
                        : (i == steps.length - 1
                              ? TextAlign.end
                              : TextAlign.center),
                    style:
                        (compact
                                ? theme.textTheme.labelSmall
                                : theme.textTheme.labelMedium)
                            ?.copyWith(
                              color: i <= activeIndex
                                  ? palette.deepInk
                                  : palette.mutedSepia,
                              fontWeight: i == activeIndex
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _StepNode extends StatelessWidget {
  const _StepNode({
    required this.status,
    required this.isCompleted,
    required this.isCurrent,
    required this.nodeSize,
    required this.iconSize,
  });

  final OrderStatus status;
  final bool isCompleted;
  final bool isCurrent;
  final double nodeSize;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final activeColor = status.statusColor(palette);
    final isReached = isCompleted || isCurrent;

    return AnimatedScale(
      scale: isCurrent ? 1.06 : 1.0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutBack,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        width: nodeSize,
        height: nodeSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isReached ? activeColor : palette.warmIvory,
          border: Border.all(
            color: isReached ? activeColor : palette.parchmentBorder,
            width: isCurrent ? 2.2 : 1.4,
          ),
          boxShadow: isCurrent
              ? [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        alignment: Alignment.center,
        child: Icon(
          isCompleted && !isCurrent ? PhosphorIconsRegular.check : status.icon,
          size: iconSize,
          color: isReached ? palette.warmIvory : palette.mutedSepia,
        ),
      ),
    );
  }
}
