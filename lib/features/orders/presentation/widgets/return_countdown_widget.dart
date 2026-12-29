import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';

/// Warm-paper live return countdown displaying the remaining **Days, Hours,
/// and Minutes** until a borrowed book's due date (end of `returnDate`).
///
/// Supports a [compact] strip layout for [OrderCard] and an expanded hero card
/// layout for [OrderDetailsScreen].
class ReturnCountdownWidget extends StatefulWidget {
  const ReturnCountdownWidget({
    super.key,
    required this.returnDate,
    this.isArchived = false,
    this.compact = false,
  });

  final DateTime returnDate;
  final bool isArchived;
  final bool compact;

  @override
  State<ReturnCountdownWidget> createState() => _ReturnCountdownWidgetState();
}

class _ReturnCountdownWidgetState extends State<ReturnCountdownWidget> {
  Timer? _ticker;
  late DateTime _now;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    if (!widget.isArchived) {
      _startTicker();
    }
  }

  @override
  void didUpdateWidget(covariant ReturnCountdownWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isArchived != oldWidget.isArchived) {
      if (widget.isArchived) {
        _ticker?.cancel();
        _ticker = null;
      } else {
        _now = DateTime.now();
        _startTicker();
      }
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  DateTime get _deadline => DateTime(
    widget.returnDate.year,
    widget.returnDate.month,
    widget.returnDate.day,
    23,
    59,
    59,
  );

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final formattedDate = DateFormat.yMMMd(
      locale.languageCode,
    ).format(widget.returnDate);

    if (widget.isArchived) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 11 : 14,
          vertical: widget.compact ? 8 : 12,
        ),
        decoration: BoxDecoration(
          color: palette.successSoft.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(widget.compact ? 12 : 16),
          border: Border.all(color: palette.success.withValues(alpha: 0.30)),
        ),
        child: Row(
          children: [
            Icon(
              PhosphorIconsFill.checkCircle,
              size: widget.compact ? 16 : 20,
              color: palette.success,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.ordersReturnCountdownCompleted,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    (widget.compact
                            ? theme.textTheme.labelMedium
                            : theme.textTheme.titleSmall)
                        ?.copyWith(
                          color: palette.success,
                          fontWeight: FontWeight.w700,
                        ),
              ),
            ),
          ],
        ),
      );
    }

    final remaining = _deadline.difference(_now);
    final isOverdue = remaining.isNegative;
    final isUrgent = !isOverdue && remaining.inHours <= 48;

    final Color accentColor;
    final Color softBg;
    if (isOverdue) {
      accentColor = palette.error;
      softBg = palette.errorSoft;
    } else if (isUrgent) {
      accentColor = palette.warning;
      softBg = palette.warningSoft;
    } else {
      accentColor = palette.espressoBrown;
      softBg = palette.honeyGoldSoft.withValues(alpha: 0.65);
    }

    if (isOverdue) {
      final overdueDays = remaining.abs().inDays.clamp(1, 9999);
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 11 : 14,
          vertical: widget.compact ? 9 : 13,
        ),
        decoration: BoxDecoration(
          color: softBg.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(widget.compact ? 12 : 16),
          border: Border.all(color: accentColor.withValues(alpha: 0.38)),
        ),
        child: Row(
          children: [
            Icon(
              PhosphorIconsFill.warningCircle,
              size: widget.compact ? 18 : 22,
              color: accentColor,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.ordersReturnCountdownOverdueTitle,
                    style:
                        (widget.compact
                                ? theme.textTheme.labelMedium
                                : theme.textTheme.titleSmall)
                            ?.copyWith(
                              color: accentColor,
                              fontWeight: FontWeight.w800,
                            ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${l10n.orderDetailsOverdueDays(overdueDays)} • $formattedDate',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.deepInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final days = remaining.inDays;
    final hours = remaining.inHours % 24;
    final minutes = remaining.inMinutes % 60;

    if (widget.compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
        decoration: BoxDecoration(
          color: softBg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: isUrgent
                ? accentColor.withValues(alpha: 0.4)
                : palette.honeyGold.withValues(alpha: 0.45),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  PhosphorIconsRegular.hourglassMedium,
                  size: 14,
                  color: accentColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.ordersReturnCountdownCompactTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  formattedDate,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.mutedSepia,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _CountdownUnitBox(
                    value: days.toString().padLeft(2, '0'),
                    unitLabel: l10n.ordersReturnCountdownDays,
                    accentColor: accentColor,
                    compact: true,
                  ),
                ),
                _CountdownColon(color: accentColor),
                Expanded(
                  child: _CountdownUnitBox(
                    value: hours.toString().padLeft(2, '0'),
                    unitLabel: l10n.ordersReturnCountdownHours,
                    accentColor: accentColor,
                    compact: true,
                  ),
                ),
                _CountdownColon(color: accentColor),
                Expanded(
                  child: _CountdownUnitBox(
                    value: minutes.toString().padLeft(2, '0'),
                    unitLabel: l10n.ordersReturnCountdownMinutes,
                    accentColor: accentColor,
                    compact: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // Expanded warm-parchment countdown card for OrderDetailsScreen
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.warmIvory,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isUrgent
              ? accentColor.withValues(alpha: 0.45)
              : palette.honeyGold.withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: palette.warmShadow,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: softBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Icon(
                  PhosphorIconsRegular.hourglassMedium,
                  size: 18,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.ordersReturnCountdownTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: palette.deepInk,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${l10n.cartReturnDateLabel}: $formattedDate',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.mutedSepia,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _CountdownUnitBox(
                  value: days.toString().padLeft(2, '0'),
                  unitLabel: l10n.ordersReturnCountdownDays,
                  accentColor: accentColor,
                  compact: false,
                ),
              ),
              _CountdownColon(color: accentColor),
              Expanded(
                child: _CountdownUnitBox(
                  value: hours.toString().padLeft(2, '0'),
                  unitLabel: l10n.ordersReturnCountdownHours,
                  accentColor: accentColor,
                  compact: false,
                ),
              ),
              _CountdownColon(color: accentColor),
              Expanded(
                child: _CountdownUnitBox(
                  value: minutes.toString().padLeft(2, '0'),
                  unitLabel: l10n.ordersReturnCountdownMinutes,
                  accentColor: accentColor,
                  compact: false,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CountdownUnitBox extends StatelessWidget {
  const _CountdownUnitBox({
    required this.value,
    required this.unitLabel,
    required this.accentColor,
    required this.compact,
  });

  final String value;
  final String unitLabel;
  final Color accentColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Container(
      padding: EdgeInsets.symmetric(
        vertical: compact ? 6 : 11,
        horizontal: compact ? 4 : 8,
      ),
      decoration: BoxDecoration(
        color: palette.warmIvory,
        borderRadius: BorderRadius.circular(compact ? 10 : 14),
        border: Border.all(
          color: palette.parchmentBorder,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style:
                (compact
                        ? theme.textTheme.titleMedium
                        : theme.textTheme.headlineSmall)
                    ?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
          ),
          SizedBox(height: compact ? 2 : 4),
          Text(
            unitLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: palette.mutedSepia,
              fontWeight: FontWeight.w700,
              fontSize: compact ? 10.5 : 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _CountdownColon extends StatelessWidget {
  const _CountdownColon({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Text(
        ':',
        style: TextStyle(
          color: color.withValues(alpha: 0.65),
          fontWeight: FontWeight.w800,
          fontSize: 16,
        ),
      ),
    );
  }
}
