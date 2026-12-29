import 'package:kitabi/core/config/app_config.dart';
import 'package:kitabi/core/localization/app_localizations.dart';
import 'package:kitabi/core/network/api_exception.dart';
import 'package:kitabi/core/network/dio_client.dart';
import 'package:kitabi/features/auth/data/models/user_model.dart';
import 'package:kitabi/features/notifications/data/models/notification_model.dart';
import 'package:kitabi/features/notifications/data/repositories/notifications_repository.dart';

import 'test_memory_store.dart';

/// In-memory mock implementation of [NotificationsRepository] backed by
/// [MockDatabase], dynamically synchronizing Borrower return-deadline reminders
/// and surfacing Owner new-order notifications.
class MockNotificationsRepository implements NotificationsRepository {
  MockNotificationsRepository({
    MockDatabase? database,
    LocaleCodeProvider? localeProvider,
    this.simulatedDelay = const Duration(milliseconds: 220),
  }) : _database = database ?? MockDatabase.instance,
       _localeProvider = localeProvider ?? (() => AppConfig.defaultLocaleCode);

  final MockDatabase _database;
  final LocaleCodeProvider _localeProvider;
  final Duration simulatedDelay;

  @override
  Future<List<NotificationModel>> getNotifications({
    required UserRole role,
    int? userId,
  }) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    if (role == UserRole.borrower) {
      _database.syncBorrowerReturnReminders(borrowerId: userId ?? 1);
    }

    final list = _database.notifications.value
        .map(NotificationModel.fromJson)
        .where((note) => note.targetRole == role)
        .toList();

    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<NotificationModel> markAsRead(String id) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final current = _database.notifications.value
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    final idx = current.indexWhere((item) => '${item['id']}' == id);
    if (idx == -1) {
      throw ApiException(
        type: ApiErrorType.notFound,
        statusCode: 404,
        message: AppLocalizations.translateForLocale(
          _localeProvider(),
          'error_not_found',
        ),
      );
    }

    current[idx]['is_read'] = true;
    _database.notifications.value = current;
    return NotificationModel.fromJson(current[idx]);
  }

  @override
  Future<void> markAllAsRead({required UserRole role}) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    final updated = _database.notifications.value.map((item) {
      final copy = Map<String, dynamic>.from(item);
      if (copy['target_role']?.toString() == role.apiValue) {
        copy['is_read'] = true;
      }
      return copy;
    }).toList();

    _database.notifications.value = updated;
  }

  @override
  Future<List<NotificationModel>> checkDeadlineReminders({
    required UserRole role,
    int? userId,
  }) async {
    await Future<void>.delayed(simulatedDelay);
    _database.ensureSeeded();

    if (role == UserRole.borrower) {
      final newlyAdded = _database
          .syncBorrowerReturnReminders(borrowerId: userId ?? 1)
          .map(NotificationModel.fromJson)
          .toList();
      if (newlyAdded.isNotEmpty) return newlyAdded;

      // Return unread return reminders sorted by urgency so banner demos work cleanly.
      final reminders = _database.notifications.value
          .map(NotificationModel.fromJson)
          .where(
            (n) =>
                n.targetRole == UserRole.borrower &&
                n.type == NotificationType.returnReminder &&
                !n.isRead,
          )
          .toList()
        ..sort(
          (a, b) => (a.remainingDays ?? 999).compareTo(b.remainingDays ?? 999),
        );
      return reminders;
    }

    final unreadOwner = _database.notifications.value
        .map(NotificationModel.fromJson)
        .where((n) => n.targetRole == UserRole.owner && !n.isRead)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return unreadOwner;
  }
}
