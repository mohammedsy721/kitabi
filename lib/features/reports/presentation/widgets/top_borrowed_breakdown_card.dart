import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/kitabi_widgets.dart';
import '../../data/models/report_models.dart';

/// Ranked breakdown card of most-borrowed book categories with smooth animated
/// horizontal progress indicators.
class TopBorrowedBreakdownCard extends StatelessWidget {
  const TopBorrowedBreakdownCard({
    super.key,
    required this.stats,
  });

  final List<CategoryBorrowStat> stats;

  @override
  Widget build(BuildContext context) {
    if (stats.isEmpty) return const SizedBox.shrink();

    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);

    final visible = stats.take(6).toList(growable: false);
    final maxBorrowed = visible.first.borrowedBooksCount > 0
        ? visible.first.borrowedBooksCount
        : 1;

    return KitabiCard(
      key: const ValueKey('reports-top-categories-card'),
      entranceDelay: const Duration(milliseconds: 160),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                PhosphorIconsRegular.trendUp,
                size: 19,
                color: palette.espressoBrown,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.reportsTopCategoriesTitle,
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
            l10n.reportsTopCategoriesSubtitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.mutedSepia,
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _CategoryProgressRow(
              name: visible[i].localizedName(locale),
              countLabel: l10n.reportsBooksCountUnit(
                visible[i].borrowedBooksCount,
              ),
              ratio: (visible[i].borrowedBooksCount / maxBorrowed).clamp(
                0.08,
                1.0,
              ),
              isTop: i == 0,
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryProgressRow extends StatelessWidget {
  const _CategoryProgressRow({
    required this.name,
    required this.countLabel,
    required this.ratio,
    required this.isTop,
  });

  final String name;
  final String countLabel;
  final double ratio;
  final bool isTop;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.deepInk,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              countLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.espressoBrown,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: ratio),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          builder: (context, animatedRatio, _) {
            return ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: animatedRatio,
                minHeight: 8,
                backgroundColor: palette.softBeige,
                valueColor: AlwaysStoppedAnimation<Color>(
                  isTop ? palette.espressoBrown : palette.honeyGold,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
