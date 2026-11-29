import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../cubit/notifications_cubit.dart';

/// Live notification bell button displaying an animated Crimson/Gold badge
/// with [NotificationsCubit.unreadCount] and a gentle ring shake when unread
/// notifications are present.
class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({
    super.key,
    this.onTap,
  });

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final unreadCount = context.select<NotificationsCubit, int>(
      (cubit) => cubit.unreadCount,
    );
    final hasUrgent = context.select<NotificationsCubit, bool>(
      (cubit) => cubit.state.notifications.any((n) => !n.isRead && n.isUrgent),
    );

    final badgeColor = hasUrgent ? palette.error : palette.honeyGold;
    final badgeFg = hasUrgent ? palette.warmIvory : palette.deepInk;

    Widget bellIcon = Icon(
      unreadCount > 0
          ? PhosphorIconsRegular.bellRinging
          : PhosphorIconsRegular.bell,
      size: 20,
      color: palette.espressoBrown,
    );

    if (unreadCount > 0) {
      bellIcon = bellIcon
          .animate(key: ValueKey('bell-shake-$unreadCount'))
          .shake(
            hz: 3,
            rotation: 0.08,
            duration: const Duration(milliseconds: 500),
          );
    }

    return Tooltip(
      message: l10n.catalogNotificationsTooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: palette.warmIvory,
            shape: CircleBorder(
              side: BorderSide(
                color: unreadCount > 0
                    ? badgeColor.withValues(alpha: 0.7)
                    : palette.parchmentBorder,
                width: 1.2,
              ),
            ),
            child: InkWell(
              key: const ValueKey('notification-bell-btn'),
              onTap: onTap ?? () => context.push(AppRoutes.notifications),
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 40,
                height: 40,
                child: bellIcon,
              ),
            ),
          ),
          if (unreadCount > 0)
            PositionedDirectional(
              top: -3,
              end: -3,
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('bell-badge-scale-$unreadCount'),
                  tween: Tween<double>(begin: 0.6, end: 1.0),
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    key: const ValueKey('notification-bell-badge'),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: palette.warmIvory,
                        width: 1.4,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      unreadCount > 99 ? '99+' : '$unreadCount',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: badgeFg,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
