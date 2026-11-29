import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/app_colors.dart';

/// Paper-toned skeleton loader (`#EDE0C8` -> `#FAF5EB`) for cards and lists.
class KitabiShimmer extends StatelessWidget {
  const KitabiShimmer({
    super.key,
    required this.child,
  });

  final Widget child;

  /// Creates a single rounded skeleton block using the parchment shimmer palette.
  factory KitabiShimmer.box({
    Key? key,
    double? width,
    required double height,
    double borderRadius = 14,
  }) {
    return KitabiShimmer(
      key: key,
      child: _ShimmerBlock(
        width: width,
        height: height,
        borderRadius: borderRadius,
      ),
    );
  }

  /// Creates a text-line skeleton bar.
  factory KitabiShimmer.line({
    Key? key,
    double? width,
    double height = 14,
  }) {
    return KitabiShimmer(
      key: key,
      child: _ShimmerBlock(
        width: width,
        height: height,
        borderRadius: 8,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    return Shimmer.fromColors(
      baseColor: palette.shimmerBase,
      highlightColor: palette.shimmerHighlight,
      period: const Duration(milliseconds: 1450),
      child: child,
    );
  }
}

class _ShimmerBlock extends StatelessWidget {
  const _ShimmerBlock({
    this.width,
    required this.height,
    required this.borderRadius,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: palette.shimmerBase,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Ready-to-use warm paper book card skeleton placeholder.
class KitabiShimmerBookCard extends StatelessWidget {
  const KitabiShimmerBookCard({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.warmIvory,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.parchmentBorder),
      ),
      child: KitabiShimmer(
        child: Row(
          children: [
            Container(
              width: 68,
              height: 92,
              decoration: BoxDecoration(
                color: palette.shimmerBase,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 16,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: palette.shimmerBase,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 12,
                    width: 150,
                    decoration: BoxDecoration(
                      color: palette.shimmerBase,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        height: 24,
                        width: 78,
                        decoration: BoxDecoration(
                          color: palette.shimmerBase,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        height: 24,
                        width: 24,
                        decoration: BoxDecoration(
                          color: palette.shimmerBase,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
