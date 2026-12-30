// البانر المنبثق للإشعارات داخل التطبيق

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/models/notification_model.dart';
import '../cubit/notifications_cubit.dart';
import '../cubit/notifications_state.dart';

class InAppNotificationBanner extends StatefulWidget {
  const InAppNotificationBanner({super.key});

  @override
  State<InAppNotificationBanner> createState() =>
      _InAppNotificationBannerState();
}

class _InAppNotificationBannerState extends State<InAppNotificationBanner> {
  Timer? _autoDismissTimer;
  String? _lastBannerId;

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    super.dispose();
  }

  void _scheduleDismiss(NotificationsCubit cubit, String notificationId) {
    if (_lastBannerId == notificationId) return;
    _lastBannerId = notificationId;
    _autoDismissTimer?.cancel();
    _autoDismissTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        cubit.dismissBanner();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.kitabiColors;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final l10n = context.l10n;

    return BlocBuilder<NotificationsCubit, NotificationsState>(
      buildWhen: (prev, curr) =>
          prev.bannerNotification != curr.bannerNotification,
      builder: (context, state) {
        final banner = state.bannerNotification;
        if (banner == null) {
          _lastBannerId = null;
          _autoDismissTimer?.cancel();
          return const SizedBox.shrink();
        }

        final cubit = context.read<NotificationsCubit>();
        _scheduleDismiss(cubit, banner.id);

        final isUrgent = banner.isOverdue || banner.isUrgent;
        final accent = banner.isOverdue
            ? palette.error
            : (isUrgent ? palette.warning : palette.espressoBrown);
        final icon = banner.isWalletNotification
            ? PhosphorIconsRegular.wallet
            : (banner.type == NotificationType.newOrder
                  ? PhosphorIconsRegular.receipt
                  : PhosphorIconsRegular.clockCountdown);

        return SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child:
                Material(
                      color: palette.warmIvory,
                      elevation: 8,
                      shadowColor: palette.warmShadow,
                      borderRadius: BorderRadius.circular(16),
                      child: InkWell(
                        key: const ValueKey('in-app-notification-banner'),
                        onTap: () {
                          _autoDismissTimer?.cancel();
                          cubit.markAsRead(banner.id);
                          cubit.dismissBanner();
                          if (banner.type ==
                              NotificationType.walletTopupRequest) {
                            context.push(AppRoutes.ownerWalletRequests);
                          } else if (banner.type ==
                                  NotificationType.walletTopupApproved ||
                              banner.type ==
                                  NotificationType.walletTopupRejected) {
                            context.push(AppRoutes.wallet);
                          } else if (banner.relatedOrderId != null) {
                            context.push(
                              AppRoutes.orderDetailPath(banner.relatedOrderId!),
                            );
                          } else {
                            context.push(AppRoutes.notifications);
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.55),
                              width: 1.4,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: banner.isOverdue
                                      ? palette.errorSoft
                                      : palette.honeyGoldSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Icon(icon, size: 20, color: accent),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      banner.localizedTitle(locale),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            color: palette.deepInk,
                                            fontWeight: FontWeight.w800,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      banner.localizedBody(locale),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(color: palette.mutedSepia),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                key: const ValueKey('in-app-banner-close-btn'),
                                onPressed: () {
                                  _autoDismissTimer?.cancel();
                                  cubit.dismissBanner();
                                },
                                tooltip: l10n.commonClose,
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  PhosphorIconsRegular.x,
                                  size: 17,
                                  color: palette.mutedSepia,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                    .animate()
                    .fadeIn(duration: const Duration(milliseconds: 240))
                    .slideY(
                      begin: -0.25,
                      end: 0,
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                    ),
          ),
        );
      },
    );
  }
}
