import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../data/models/report_models.dart';

/// Interactive grouped [BarChart] comparing Orders Count (`Espresso`) vs.
/// Borrowed Books Count (`Honey Gold`) across the active date range.
class OrdersBooksBarChart extends StatelessWidget {
  const OrdersBooksBarChart({
    super.key,
    required this.points,
  });

  final List<TimeSeriesPoint> points;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;

    var maxCount = 0;
    for (final p in points) {
      maxCount = math.max(maxCount, math.max(p.ordersCount, p.borrowedBooksCount));
    }
    final maxY = math.max(4.0, (maxCount * 1.25).ceilToDouble());
    final interval = math.max(1.0, (maxY / 4).ceilToDouble());
    final rodWidth = points.length <= 7 ? 10.0 : 7.0;

    return KitabiCard(
      key: const ValueKey('reports-bar-chart-card'),
      entranceDelay: const Duration(milliseconds: 60),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIconsRegular.chartBar,
                size: 19,
                color: palette.espressoBrown,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.reportsBarChartTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.deepInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            l10n.reportsBarChartSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.mutedSepia,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _ChartLegendDot(
                color: palette.espressoBrown,
                label: l10n.reportsLegendOrders,
              ),
              _ChartLegendDot(
                color: palette.honeyGold,
                label: l10n.reportsLegendBooks,
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 210,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                minY: 0,
                groupsSpace: 10,
                alignment: BarChartAlignment.spaceAround,
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => palette.espressoDark,
                    tooltipRoundedRadius: 10,
                    tooltipPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      if (groupIndex < 0 || groupIndex >= points.length) {
                        return null;
                      }
                      final point = points[groupIndex];
                      return BarTooltipItem(
                        '${point.label}\n'
                        '${l10n.reportsLegendOrders}: ${point.ordersCount}\n'
                        '${l10n.reportsLegendBooks}: ${point.borrowedBooksCount}',
                        theme.textTheme.labelSmall!.copyWith(
                          color: palette.warmIvory,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      );
                    },
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: interval,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: palette.parchmentBorder.withValues(alpha: 0.7),
                    strokeWidth: 1,
                    dashArray: const <int>[4, 4],
                  ),
                ),
                borderData: FlBorderData(
                  show: true,
                  border: Border(
                    bottom: BorderSide(color: palette.parchmentBorder),
                    left: BorderSide(
                      color: palette.parchmentBorder.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: interval,
                      getTitlesWidget: (value, meta) {
                        return SideTitleWidget(
                          meta: meta,
                          child: Text(
                            value.toInt().toString(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.mutedSepia,
                              fontSize: 10,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= points.length) {
                          return const SizedBox.shrink();
                        }
                        final step = points.length > 7 ? 2 : 1;
                        if (idx % step != 0 && idx != points.length - 1) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          meta: meta,
                          space: 6,
                          child: Text(
                            points[idx].label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.mutedSepia,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: <BarChartGroupData>[
                  for (var i = 0; i < points.length; i++)
                    BarChartGroupData(
                      x: i,
                      barsSpace: 4,
                      barRods: <BarChartRodData>[
                        BarChartRodData(
                          toY: points[i].ordersCount.toDouble(),
                          color: palette.espressoBrown,
                          width: rodWidth,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                        ),
                        BarChartRodData(
                          toY: points[i].borrowedBooksCount.toDouble(),
                          color: palette.honeyGold,
                          width: rodWidth,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              duration: const Duration(milliseconds: 360),
              curve: Curves.easeOutCubic,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartLegendDot extends StatelessWidget {
  const _ChartLegendDot({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: palette.deepInk,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
