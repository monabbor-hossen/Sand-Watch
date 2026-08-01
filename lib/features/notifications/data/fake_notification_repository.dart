import 'dart:async';

import '../../../../core/result/result.dart';
import '../domain/entities/notification_models.dart';
import '../domain/repositories/notification_repository.dart';

/// Demo-mode notification repository with realistic sample notifications.
class FakeNotificationRepository implements NotificationRepository {
  final List<AppNotification> _notifications = [
    AppNotification(
      id: 'notif-001',
      userId: 'demo-user',
      type: NotificationType.timerCompleted,
      title: 'Timer Finished',
      body: 'Your 10-minute Living Room timer has completed.',
      receivedAt: DateTime.now().subtract(const Duration(minutes: 5)),
      isRead: false,
      deviceId: 'HG-000001',
      deviceName: 'Living Room',
    ),
    AppNotification(
      id: 'notif-002',
      userId: 'demo-user',
      type: NotificationType.firmwareAvailable,
      title: 'Firmware Update Available',
      body: 'Smart Hourglass v1.0.0 is ready for Office.',
      receivedAt: DateTime.now().subtract(const Duration(hours: 2)),
      isRead: false,
      deviceId: 'HG-000003',
      deviceName: 'Office',
    ),
    AppNotification(
      id: 'notif-003',
      userId: 'demo-user',
      type: NotificationType.deviceOffline,
      title: 'Device Offline',
      body: 'Office has gone offline.',
      receivedAt: DateTime.now().subtract(const Duration(hours: 3)),
      isRead: true,
      deviceId: 'HG-000003',
      deviceName: 'Office',
    ),
  ];

  // ignore: unused_field
  Set<NotificationType> _enabledTypes = NotificationType.values.toSet();

  @override
  Stream<List<AppNotification>> watchNotifications(String userId) async* {
    yield List.unmodifiable(_notifications);
  }

  @override
  Stream<int> watchUnreadCount(String userId) async* {
    yield _notifications.where((n) => !n.isRead).length;
  }

  @override
  Future<Result<void>> markAsRead({required String notificationId}) async {
    final idx = _notifications.indexWhere((n) => n.id == notificationId);
    if (idx != -1) {
      final old = _notifications[idx];
      _notifications[idx] = AppNotification(
        id: old.id,
        userId: old.userId,
        type: old.type,
        title: old.title,
        body: old.body,
        receivedAt: old.receivedAt,
        isRead: true,
        deviceId: old.deviceId,
        deviceName: old.deviceName,
        actionRoute: old.actionRoute,
        actionPayload: old.actionPayload,
      );
    }
    return const Success(null);
  }

  @override
  Future<Result<void>> markAllAsRead({required String userId}) async {
    for (var i = 0; i < _notifications.length; i++) {
      final old = _notifications[i];
      if (!old.isRead) {
        _notifications[i] = AppNotification(
          id: old.id,
          userId: old.userId,
          type: old.type,
          title: old.title,
          body: old.body,
          receivedAt: old.receivedAt,
          isRead: true,
          deviceId: old.deviceId,
          deviceName: old.deviceName,
        );
      }
    }
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteNotification({
    required String notificationId,
  }) async {
    _notifications.removeWhere((n) => n.id == notificationId);
    return const Success(null);
  }

  @override
  Future<Result<void>> updatePreferences({
    required String userId,
    required Set<NotificationType> enabledTypes,
  }) async {
    _enabledTypes = enabledTypes;
    return const Success(null);
  }
}
