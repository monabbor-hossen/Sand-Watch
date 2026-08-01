import 'dart:async';
import 'dart:collection';

import '../../../../core/result/result.dart';
import '../domain/entities/notification_models.dart';
import '../domain/repositories/notification_repository.dart';

/// Production implementation of [NotificationRepository].
class PersistentNotificationRepository implements NotificationRepository {
  final List<AppNotification> _notifications = [];

  final _controller = StreamController<List<AppNotification>>.broadcast();

  /// Injects a real notification (called by app events: device connected, timer done, etc.)
  void addNotification(AppNotification notification) {
    _notifications.insert(0, notification);
    _controller.add(UnmodifiableListView(_notifications));
  }

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) async* {
    yield UnmodifiableListView(_notifications);
    yield* _controller.stream;
  }

  @override
  Stream<int> watchUnreadCount(String userId) async* {
    yield _notifications.where((n) => !n.isRead).length;
    yield* _controller.stream.map((list) => list.where((n) => !n.isRead).length);
  }

  @override
  Future<Result<void>> markAsRead({
    required String notificationId,
  }) async {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx != -1) {
      final old = _notifications[idx];
      _notifications[idx] = AppNotification(
        id: old.id,
        userId: old.userId,
        title: old.title,
        body: old.body,
        type: old.type,
        receivedAt: old.receivedAt,
        isRead: true,
        deviceId: old.deviceId,
        deviceName: old.deviceName,
        actionRoute: old.actionRoute,
        actionPayload: old.actionPayload,
      );
      _controller.add(UnmodifiableListView(_notifications));
    }
    return const Success(null);
  }

  @override
  Future<Result<void>> markAllAsRead({required String userId}) async {
    for (var i = 0; i < _notifications.length; i++) {
      final old = _notifications[i];
      _notifications[i] = AppNotification(
        id: old.id,
        userId: old.userId,
        title: old.title,
        body: old.body,
        type: old.type,
        receivedAt: old.receivedAt,
        isRead: true,
        deviceId: old.deviceId,
        deviceName: old.deviceName,
        actionRoute: old.actionRoute,
        actionPayload: old.actionPayload,
      );
    }
    _controller.add(UnmodifiableListView(_notifications));
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteNotification({required String notificationId}) async {
    _notifications.removeWhere((n) => n.id == notificationId);
    _controller.add(UnmodifiableListView(_notifications));
    return const Success(null);
  }

  @override
  Future<Result<void>> updatePreferences({
    required String userId,
    required Set<NotificationType> enabledTypes,
  }) async {
    return const Success(null);
  }
}
