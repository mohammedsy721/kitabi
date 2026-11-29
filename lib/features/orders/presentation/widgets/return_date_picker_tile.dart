import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// Tactile warm-paper selector tile for picking an individual book's return
/// date (tomorrow up to 60 days ahead) inside the borrowing basket.
class ReturnDatePickerTile extends StatelessWidget {
  const ReturnDatePickerTile({
    super.key,
    required this.returnDate,
    required this.onDateChanged,
    this.referenceDate,
    this.enabled = true,
    this.showHint = true,
  });

  final DateTime returnDate;
  final ValueChanged<DateTime> onDateChanged;
  final DateTime? referenceDate;
  final bool enabled;
  final bool showHint;

  int _daysUntilReturn(DateTime baseNow) {
    final today = DateTime(baseNow.year, baseNow.month, baseNow.day);
    final due = DateTime(returnDate.year, returnDate.month, returnDate.day);
    return due.difference(today).inDays.clamp(1, 365);
  }

  Future<void> _openPicker(BuildContext context) async {
    if (!enabled) return;
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);

    final base = referenceDate ?? DateTime.now();
    final today = DateTime(base.year, base.month, base.day);
    final tomorrow = today.add(const Duration(days: 1));
    final maxDate = today.add(const Duration(days: 60));

    final normalizedCurrent = DateTime(
      returnDate.year,
      returnDate.month,
      returnDate.day,
    );
    final firstDate = normalizedCurrent.isBefore(tomorrow)
        ? normalizedCurrent
        : tomorrow;
    final lastDate = normalizedCurrent.isAfter(maxDate)
        ? normalizedCurrent
        : maxDate;

    final picked = await showDatePicker(
      context: context,
      locale: locale,
      initialDate: normalizedCurrent,
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (dialogContext, child) {
        return Theme(
          data: theme.copyWith(
            colorScheme: theme.colorScheme.copyWith(
              primary: palette.espressoBrown,
              onPrimary: palette.warmIvory,
              surface: palette.warmIvory,
              onSurface: palette.deepInk,
              secondary: palette.honeyGold,
              onSecondary: palette.deepInk,
            ),
            datePickerTheme: DatePickerThemeData(
              backgroundColor: palette.warmIvory,
              surfaceTintColor: Colors.transparent,
              headerBackgroundColor: palette.espressoBrown,
              headerForegroundColor: palette.warmIvory,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: palette.parchmentBorder),
              ),
              dayStyle: theme.textTheme.bodyMedium,
              todayBorder: BorderSide(color: palette.honeyGold, width: 1.5),
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked != null) {
      onDateChanged(DateTime(picked.year, picked.month, picked.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);

    final base = referenceDate ?? DateTime.now();
    final formattedDate = DateFormat.yMMMd(locale.languageCode).format(
      DateTime(returnDate.year, returnDate.month, returnDate.day),
    );
    final durationDays = _daysUntilReturn(base);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? () => _openPicker(context) : null,
        borderRadius: BorderRadius.circular(KitabiTheme.controlRadius),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: palette.softBeige.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(KitabiTheme.controlRadius),
            border: Border.all(
              color: enabled
                  ? palette.parchmentBorder
                  : palette.parchmentBorder.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: palette.warmIvory,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: palette.parchmentBorder),
                ),
                alignment: Alignment.center,
                child: Icon(
                  PhosphorIconsRegular.calendarCheck,
                  size: 18,
                  color: palette.espressoBrown,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.cartReturnDateLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.mutedSepia,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formattedDate,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: palette.deepInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (showHint && enabled) ...[
                      const SizedBox(height: 2),
                      Text(
                        l10n.cartChangeDateHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.mutedSepia,
                          fontSize: 11,
                        ),
                      ),
                    ],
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
                  color: palette.honeyGoldSoft,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: palette.honeyGold.withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  l10n.cartDaysDuration(durationDays),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.espressoDark,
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
