import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/report_models.dart';

/// Horizontal date-preset selector (`7 Days`, `30 Days`, `3 Months`,
/// `This Year`, `Custom`) with warm parchment `showDateRangePicker` dialog and
/// active formatted date-window indicator.
class DateRangeSelectorBar extends StatelessWidget {
  const DateRangeSelectorBar({
    super.key,
    required this.activeRange,
    required this.onPresetSelected,
    required this.onCustomRangeSelected,
  });

  final ReportDateRange activeRange;
  final ValueChanged<ReportDatePreset> onPresetSelected;
  final void Function(DateTime from, DateTime to) onCustomRangeSelected;

  Future<void> _openCustomPicker(BuildContext context) async {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final firstDate = DateTime(today.year - 2, 1, 1);

    final initialStart = activeRange.from.isBefore(firstDate)
        ? firstDate
        : activeRange.from;
    final initialEnd = activeRange.to.isAfter(today) ? today : activeRange.to;

    final picked = await showDateRangePicker(
      context: context,
      locale: locale,
      firstDate: firstDate,
      lastDate: today,
      initialDateRange: DateTimeRange(
        start: initialStart,
        end: initialEnd.isBefore(initialStart) ? initialStart : initialEnd,
      ),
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
              rangeSelectionBackgroundColor: palette.honeyGoldSoft,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked != null) {
      onCustomRangeSelected(picked.start, picked.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);

    final df = DateFormat.yMMMd(locale.languageCode);
    final rangeDisplay =
        '${df.format(activeRange.from)} — ${df.format(activeRange.to)}';

    final presets = <(ReportDatePreset, String, Key)>[
      (
        ReportDatePreset.last7Days,
        l10n.reportsRange7d,
        const ValueKey('reports-preset-7d'),
      ),
      (
        ReportDatePreset.last30Days,
        l10n.reportsRange30d,
        const ValueKey('reports-preset-30d'),
      ),
      (
        ReportDatePreset.last3Months,
        l10n.reportsRange3m,
        const ValueKey('reports-preset-3m'),
      ),
      (
        ReportDatePreset.thisYear,
        l10n.reportsRangeYear,
        const ValueKey('reports-preset-year'),
      ),
      (
        ReportDatePreset.custom,
        l10n.reportsRangeCustom,
        const ValueKey('reports-preset-custom'),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < presets.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                _PresetPill(
                  key: presets[i].$3,
                  label: presets[i].$2,
                  icon: presets[i].$1 == ReportDatePreset.custom
                      ? PhosphorIconsRegular.calendar
                      : null,
                  selected: activeRange.preset == presets[i].$1,
                  onTap: () {
                    if (presets[i].$1 == ReportDatePreset.custom) {
                      _openCustomPicker(context);
                    } else {
                      onPresetSelected(presets[i].$1);
                    }
                  },
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: palette.softBeige.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.parchmentBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                PhosphorIconsRegular.calendarBlank,
                size: 14,
                color: palette.espressoBrown,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  rangeDisplay,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.espressoDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PresetPill extends StatelessWidget {
  const _PresetPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? palette.espressoBrown : palette.warmIvory,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? palette.espressoBrown : palette.parchmentBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? palette.honeyGoldLight : palette.espressoBrown,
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
