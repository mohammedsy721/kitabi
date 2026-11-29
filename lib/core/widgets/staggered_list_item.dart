import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Wraps a list/grid item with a subtle staggered `fadeIn` + `slideY` entrance
/// animation derived from its [index].
class StaggeredListItem extends StatelessWidget {
  const StaggeredListItem({
    super.key,
    required this.index,
    required this.child,
    this.stepDelay = const Duration(milliseconds: 55),
    this.duration = const Duration(milliseconds: 380),
    this.maxStaggerCount = 8,
  });

  final int index;
  final Widget child;
  final Duration stepDelay;
  final Duration duration;
  final int maxStaggerCount;

  @override
  Widget build(BuildContext context) {
    final effectiveIndex = index.clamp(0, maxStaggerCount);
    final delay = stepDelay * effectiveIndex;

    return child
        .animate(delay: delay)
        .fadeIn(duration: duration, curve: Curves.easeOutCubic)
        .slideY(
          begin: 0.08,
          end: 0,
          duration: duration,
          curve: Curves.easeOutCubic,
        );
  }
}
