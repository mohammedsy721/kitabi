import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/data/models/user_model.dart';
import '../../data/models/notification_model.dart';
import '../../data/repositories/notifications_repository.dart';
import 'notifications_state.dart';

/// Manages role-scoped notifications, return-deadline scanning, unread badge
/// counts, in-app alert banners, and mark-as-read state.
class NotificationsCubit extends Cubit<NotificationsState> {
  NotificationsCubit({
    required NotificationsRepository notificationsRepository,
    LocaleCodeProvider? localeProvider,
  }) : _notificationsRepository = notificationsRepository,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode),
       super(const NotificationsInitial());

  final NotificationsRepository _notificationsRepository;
  final LocaleCodeProvider _localeProvider;

  NotificationsFilter _filter = NotificationsFilter.all;
  int _sessionEpoch = 0;

  int get unreadCount => state.unreadCount;

  /// Fetches notifications for [role] and optionally surfaces an in-app banner
  /// for the top urgent unread reminder.
  Future<void> loadNotifications({
    required UserRole role,
    int? userId,
    bool preserveExisting = false,
    bool showBannerOnLoad = false,
  }) async {
    final epoch = _sessionEpoch;
    final previous = state.notifications;

    if (preserveExisting && state is NotificationsLoaded) {
      emit((state as NotificationsLoaded).copyWith(isRefreshing: true));
    } else {
      emit(
        NotificationsLoading(notifications: previous, filter: _filter),
      );
    }

    try {
      final fetched = await _notificationsRepository.getNotifications(
        role: role,
        userId: userId,
      );
      if (isClosed || epoch != _sessionEpoch) return;

      NotificationModel? banner;
      if (showBannerOnLoad) {
        banner = _pickBannerCandidate(fetched);
      }

      emit(
        NotificationsLoaded(
          notifications: List<NotificationModel>.unmodifiable(fetched),
          filter: _filter,
          bannerNotification: banner,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        NotificationsError(
          error.message,
          notifications: previous,
          filter: _filter,
        ),
      );
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        NotificationsError(
          AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
          notifications: previous,
          filter: _filter,
        ),
      );
    }
  }

  /// Refreshes notifications without blanking visible tiles.
  Future<void> refreshNotifications({
    required UserRole role,
    int? userId,
  }) => loadNotifications(
    role: role,
    userId: userId,
    preserveExisting: true,
  );

  /// Scans active return deadlines or incoming alerts on demand and triggers
  /// [InAppNotificationBanner] when an unread alert exists.
  Future<void> checkDeadlines({
    required UserRole role,
    int? userId,
  }) async {
    final epoch = _sessionEpoch;
    final previous = state.notifications;

    if (state is NotificationsLoaded) {
      emit((state as NotificationsLoaded).copyWith(isRefreshing: true));
    }

    try {
      final urgent = await _notificationsRepository.checkDeadlineReminders(
        role: role,
        userId: userId,
      );
      final fullList = await _notificationsRepository.getNotifications(
        role: role,
        userId: userId,
      );
      if (isClosed || epoch != _sessionEpoch) return;

      final banner = urgent.isNotEmpty
          ? urgent.first
          : _pickBannerCandidate(fullList);

      emit(
        NotificationsLoaded(
          notifications: List<NotificationModel>.unmodifiable(fullList),
          filter: _filter,
          bannerNotification: banner,
          actionSuccess: banner == null
              ? AppLocalizations.translateForLocale(
                  _localeProvider(),
                  'notifications_deadline_checked_none',
                )
              : null,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        NotificationsLoaded(
          notifications: previous,
          filter: _filter,
          actionError: error.message,
        ),
      );
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        NotificationsLoaded(
          notifications: previous,
          filter: _filter,
          actionError: AppLocalizations.translateForLocale(
            _localeProvider(),
            'error_unknown',
          ),
        ),
      );
    }
  }

  /// Marks a single notification [id] as read.
  Future<void> markAsRead(String id) async {
    final epoch = _sessionEpoch;
    final currentList = state.notifications;
    final index = currentList.indexWhere((n) => n.id == id);
    if (index == -1 || currentList[index].isRead) return;

    final optimistic = <NotificationModel>[...currentList];
    optimistic[index] = optimistic[index].copyWith(isRead: true);
    final currentBanner = state.bannerNotification;

    emit(
      NotificationsLoaded(
        notifications: List<NotificationModel>.unmodifiable(optimistic),
        filter: _filter,
        bannerNotification: currentBanner?.id == id ? null : currentBanner,
      ),
    );

    try {
      await _notificationsRepository.markAsRead(id);
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        NotificationsLoaded(
          notifications: List<NotificationModel>.unmodifiable(currentList),
          filter: _filter,
          bannerNotification: currentBanner,
        ),
      );
    }
  }

  /// Marks all notifications for [role] as read.
  Future<void> markAllAsRead({required UserRole role}) async {
    final epoch = _sessionEpoch;
    final currentList = state.notifications;
    if (currentList.every((n) => n.isRead)) return;

    final optimistic = currentList
        .map((n) => n.copyWith(isRead: true))
        .toList(growable: false);

    emit(
      NotificationsLoaded(
        notifications: List<NotificationModel>.unmodifiable(optimistic),
        filter: _filter,
        bannerNotification: null,
        actionSuccess: AppLocalizations.translateForLocale(
          _localeProvider(),
          'notifications_all_marked_read',
        ),
      ),
    );

    try {
      await _notificationsRepository.markAllAsRead(role: role);
    } catch (_) {
      if (isClosed || epoch != _sessionEpoch) return;
      emit(
        NotificationsLoaded(
          notifications: List<NotificationModel>.unmodifiable(currentList),
          filter: _filter,
        ),
      );
    }
  }

  void setFilter(NotificationsFilter filter) {
    _filter = filter;
    final current = state;
    if (current is NotificationsLoaded) {
      emit(
        current.copyWith(
          filter: filter,
          clearActionError: true,
          clearActionSuccess: true,
        ),
      );
    }
  }

  void dismissBanner() {
    final current = state;
    if (current is NotificationsLoaded && current.bannerNotification != null) {
      emit(current.copyWith(clearBanner: true));
    }
  }

  void clearActionFeedback() {
    final current = state;
    if (current is NotificationsLoaded &&
        (current.actionError != null || current.actionSuccess != null)) {
      emit(
        current.copyWith(
          clearActionError: true,
          clearActionSuccess: true,
        ),
      );
    }
  }

  void clearSession() {
    _sessionEpoch++;
    _filter = NotificationsFilter.all;
    emit(const NotificationsInitial());
  }

  NotificationModel? _pickBannerCandidate(List<NotificationModel> list) {
    for (final note in list) {
      if (!note.isRead && note.isUrgent) return note;
    }
    for (final note in list) {
      if (!note.isRead) return note;
    }
    return null;
  }
}
