import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/data/models/user_model.dart';
import '../models/notification_model.dart';
import 'notifications_repository.dart';

/// Production Laravel Sanctum REST API implementation of [NotificationsRepository].
class RemoteNotificationsRepository implements NotificationsRepository {
  RemoteNotificationsRepository({required DioClient dioClient})
    : _dioClient = dioClient;

  final DioClient _dioClient;

  @override
  Future<List<NotificationModel>> getNotifications({
    required UserRole role,
    int? userId,
  }) async {
    final response = await _dioClient.get<dynamic>(ApiEndpoints.notifications);
    final rawList = extractList(response.data, fallbackKey: 'notifications');
    return rawList.map(NotificationModel.fromJson).toList();
  }

  @override
  Future<NotificationModel> markAsRead(String id) async {
    final response = await _dioClient.patch<dynamic>(
      ApiEndpoints.markNotificationRead(id),
    );
    return NotificationModel.fromJson(
      extractData(response.data, fallbackKey: 'notification'),
    );
  }

  @override
  Future<void> markAllAsRead({required UserRole role}) async {
    await _dioClient.patch<dynamic>(ApiEndpoints.markAllNotificationsRead);
  }

  @override
  Future<List<NotificationModel>> checkDeadlineReminders({
    required UserRole role,
    int? userId,
  }) async {
    final response = await _dioClient.post<dynamic>(
      ApiEndpoints.checkNotificationDeadlines,
    );
    final rawList = extractList(response.data, fallbackKey: 'notifications');
    return rawList.map(NotificationModel.fromJson).toList();
  }
}
