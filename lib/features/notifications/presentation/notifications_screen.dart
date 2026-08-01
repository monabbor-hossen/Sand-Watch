import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/service_locator.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../authentication/presentation/cubit/auth_cubit.dart';
import '../domain/entities/notification_models.dart';
import '../domain/repositories/notification_repository.dart';

/// Full notifications screen — lists all app notifications with swipe to dismiss.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _NotificationsBody();
  }
}

class _NotificationsBody extends StatefulWidget {
  const _NotificationsBody();

  @override
  State<_NotificationsBody> createState() => _NotificationsBodyState();
}

class _NotificationsBodyState extends State<_NotificationsBody> {
  List<AppNotification> _notifications = [];
  bool _loading = true;
  String _userId = 'guest_local_user';

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  void _loadNotifications() {
    final authCubit = context.read<AuthCubit>();
    _userId = authCubit.state is AuthAuthenticated
        ? (authCubit.state as AuthAuthenticated).user.id
        : 'guest_local_user';

    sl<NotificationRepository>().watchNotifications(_userId).listen((list) {
      if (mounted) {
        setState(() {
          _notifications = list.toList();
          _loading = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: const Padding(
            padding: EdgeInsets.all(12),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColors.textPrimary,
              size: 20,
            ),
          ),
        ),
        title: Text(
          'Notifications',
          style: textTheme.titleMedium?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (_notifications.any((n) => !n.isRead))
            TextButton(
              onPressed: () async {
                await sl<NotificationRepository>()
                    .markAllAsRead(userId: _userId);
              },
              child: const Text(
                'Mark All Read',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _notifications.isEmpty
          ? _buildEmptyState(context)
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.large),
              itemCount: _notifications.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppSpacing.small),
              itemBuilder: (ctx, i) {
                final notif = _notifications[i];
                return Dismissible(
                  key: Key(notif.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: AppSpacing.large),
                    decoration: BoxDecoration(
                      color: AppColors.statusError.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppRadius.large),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.statusError,
                    ),
                  ),
                  onDismissed: (_) {
                    sl<NotificationRepository>().deleteNotification(
                      notificationId: notif.id,
                    );
                  },
                  child: _NotificationCard(
                    notification: notif,
                    onTap: () {
                      if (!notif.isRead) {
                        sl<NotificationRepository>().markAsRead(
                          notificationId: notif.id,
                        );
                      }
                    },
                  ),
                );
              },
            ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            size: 64,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: AppSpacing.medium),
          Text(
            'No notifications',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          Text(
            'You\'re all caught up!\nActivity from your devices will appear here.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (icon, color) = _iconAndColor(notification.type);
    final isUnread = !notification.isRead;
    final timeAgo = _timeAgo(notification.receivedAt);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: isUnread ? 1.0 : 0.65,
        duration: const Duration(milliseconds: 200),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.medium),
          decoration: BoxDecoration(
            color: isUnread
                ? AppColors.glassSurface2
                : AppColors.glassSurface1,
            borderRadius: BorderRadius.circular(AppRadius.large),
            border: Border.all(
              color: isUnread
                  ? AppColors.primary.withValues(alpha: 0.2)
                  : AppColors.glassBorder,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon badge
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(width: AppSpacing.medium),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: isUnread
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (isUnread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      notification.body,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      timeAgo,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  (IconData, Color) _iconAndColor(NotificationType type) => switch (type) {
    NotificationType.timerCompleted => (
      Icons.timer_rounded,
      AppColors.statusOnline,
    ),
    NotificationType.deviceOnline => (
      Icons.sensors_rounded,
      AppColors.statusOnline,
    ),
    NotificationType.deviceOffline => (
      Icons.sensors_off_rounded,
      AppColors.statusOffline,
    ),
    NotificationType.firmwareAvailable => (
      Icons.system_update_alt_rounded,
      AppColors.cyan,
    ),
    NotificationType.automationFailed => (
      Icons.auto_awesome_rounded,
      AppColors.statusError,
    ),
    NotificationType.securityAlert => (
      Icons.security_rounded,
      AppColors.statusError,
    ),
    NotificationType.alarmUploadCompleted => (
      Icons.music_note_rounded,
      AppColors.primary,
    ),
    NotificationType.alarmUploadFailed => (
      Icons.music_off_rounded,
      AppColors.statusError,
    ),
    NotificationType.generic => (
      Icons.notifications_rounded,
      AppColors.textSecondary,
    ),
  };

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
