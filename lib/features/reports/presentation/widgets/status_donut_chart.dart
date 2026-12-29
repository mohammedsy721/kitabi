import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../../orders/data/models/order_enums.dart';
import '../../data/models/report_models.dart';

/// Interactive [PieChart] (Donut style) breaking down orders across
/// [OrderStatus.preparing], [OrderStatus.sent], and [OrderStatus.received].
class StatusDonutChart extends StatefulWidget {
  const StatusDonutChart({
    super.key,
    required this.breakdown,
  });

  final StatusBreakdown breakdown;

  @override
  State<StatusDonutChart> createState() => _StatusDonutChartState();
}

class _StatusDonutChartState extends State<StatusDonutChart> {
  int _touchedIndex = -1;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final breakdown = widget.breakdown;
    final total = breakdown.total;

    final entries = <(OrderStatus, int)>[
      (OrderStatus.preparing, breakdown.preparing),
      (OrderStatus.sent, breakdown.sent),
      (OrderStatus.received, breakdown.received),
      if (breakdown.rejected > 0) (OrderStatus.rejected, breakdown.rejected),
    ];

    final sections = total == 0
        ? <PieChartSectionData>[
            PieChartSectionData(
              value: 1,
              color: palette.softBeige,
              radius: 36,
              showTitle: false,
            ),
          ]
        : <PieChartSectionData>[
            for (var i = 0; i < entries.length; i++)
              PieChartSectionData(
                value: entries[i].$2.toDouble(),
                color: entries[i].$1.statusColor(palette),
                radius: _touchedIndex == i ? 46 : 38,
                showTitle: false,
              ),
          ];

    return KitabiCard(
      key: const ValueKey('reports-donut-chart-card'),
      entranceDelay: const Duration(milliseconds: 110),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIconsRegular.chartPieSlice,
                size: 19,
                color: palette.espressoBrown,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.reportsDonutChartTitle,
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
            l10n.reportsDonutChartSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.mutedSepia,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              SizedBox(
                width: 142,
                height: 142,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        centerSpaceRadius: 36,
                        sectionsSpace: total == 0 ? 0 : 3,
                        sections: sections,
                        pieTouchData: PieTouchData(
                          touchCallback: (event, response) {
                            if (!event.isInterestedForInteractions ||
                                response == null ||
                                response.touchedSection == null) {
                              if (_touchedIndex != -1) {
                                setState(() => _touchedIndex = -1);
                              }
                              return;
                            }
                            final idx =
                                response.touchedSection!.touchedSectionIndex;
                            if (_touchedIndex != idx) {
                              setState(() => _touchedIndex = idx);
                            }
                          },
                        ),
                      ),
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$total',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: palette.deepInk,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l10n.reportsDonutCenterTotal,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.mutedSepia,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < entries.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _StatusLegendTile(
                        status: entries[i].$1,
                        count: entries[i].$2,
                        total: total,
                        highlighted: _touchedIndex == i,
                        onTap: () => setState(
                          () => _touchedIndex = _touchedIndex == i ? -1 : i,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusLegendTile extends StatelessWidget {
  const _StatusLegendTile({
    required this.status,
    required this.count,
    required this.total,
    required this.highlighted,
    required this.onTap,
  });

  final OrderStatus status;
  final int count;
  final int total;
  final bool highlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final color = status.statusColor(palette);
    final pct = total == 0 ? 0 : ((count / total) * 100).round();

    return Material(
      color: highlighted ? status.statusSoftColor(palette) : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  status.localizedLabel(l10n),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.deepInk,
                    fontWeight: highlighted
                        ? FontWeight.w800
                        : FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '$count ($pct%)',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
