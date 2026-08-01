import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_environment.dart';
import '../core/config/device_protocol_config.dart';
import '../features/alarm/data/fake_alarm_repository.dart';
import '../features/alarm/domain/repositories/alarm_repository.dart';
import '../features/authentication/data/repositories/fake_auth_repository.dart';
import '../features/authentication/domain/repositories/auth_repository.dart';
import '../features/automation/data/fake_automation_repository.dart';
import '../features/automation/domain/repositories/automation_repository.dart';
import '../features/devices/data/repositories/fake_device_repository.dart';
import '../features/devices/domain/repositories/device_repository.dart';
import '../features/firmware/data/fake_firmware_repository.dart';
import '../features/firmware/domain/repositories/firmware_repository.dart';
import '../features/groups/data/fake_group_repository.dart';
import '../features/groups/domain/repositories/group_repository.dart';
import '../features/notifications/data/fake_notification_repository.dart';
import '../features/notifications/domain/repositories/notification_repository.dart';
import '../features/scenes/data/fake_scene_repository.dart';
import '../features/scenes/domain/repositories/scene_repository.dart';
import '../infrastructure/transport/connection_manager/device_connection_manager.dart';
import '../infrastructure/transport/connection_manager/fake_device_connection_manager.dart';

// ── Environment ──────────────────────────────────────────────────────────────

/// The resolved [AppEnvironment] — supplied during bootstrap via override.
final environmentProvider = Provider<AppEnvironment>((ref) {
  throw StateError('AppEnvironment must be supplied during bootstrap.');
});

// ── Protocol config ──────────────────────────────────────────────────────────

final deviceProtocolConfigProvider = Provider<DeviceProtocolConfig>((ref) {
  return const DeviceProtocolConfig();
});

// ── Auth ─────────────────────────────────────────────────────────────────────

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final environment = ref.watch(environmentProvider);
  if (environment.demoMode) {
    return FakeAuthRepository();
  }
  throw UnimplementedError(
    'FirebaseAuthRepository is introduced in Phase 2. '
    'Run with --dart-define=DEMO_MODE=true for Phase 1.',
  );
});

// ── Devices ───────────────────────────────────────────────────────────────────

final deviceRepositoryProvider = Provider<DeviceRepository>((ref) {
  final environment = ref.watch(environmentProvider);
  if (environment.demoMode) {
    return FakeDeviceRepository();
  }
  throw UnimplementedError(
    'FirebaseDeviceRepository is introduced in Phase 10.',
  );
});

// ── Connection manager ────────────────────────────────────────────────────────

final connectionManagerProvider = Provider<DeviceConnectionManager>((ref) {
  final repository = ref.watch(deviceRepositoryProvider);
  if (repository is FakeDeviceRepository) {
    return FakeDeviceConnectionManager(repository);
  }
  throw UnimplementedError(
    'Production connection adapters are introduced in Phase 10.',
  );
});

// ── Groups ────────────────────────────────────────────────────────────────────

final groupRepositoryProvider = Provider<GroupRepository>((ref) {
  final environment = ref.watch(environmentProvider);
  if (environment.demoMode) {
    return FakeGroupRepository();
  }
  throw UnimplementedError('FirebaseGroupRepository is introduced in Phase 7.');
});

// ── Scenes ────────────────────────────────────────────────────────────────────

final sceneRepositoryProvider = Provider<SceneRepository>((ref) {
  final environment = ref.watch(environmentProvider);
  if (environment.demoMode) {
    return FakeSceneRepository();
  }
  throw UnimplementedError('FirebaseSceneRepository is introduced in Phase 7.');
});

// ── Automation ────────────────────────────────────────────────────────────────

final automationRepositoryProvider = Provider<AutomationRepository>((ref) {
  final environment = ref.watch(environmentProvider);
  if (environment.demoMode) {
    return FakeAutomationRepository();
  }
  throw UnimplementedError(
    'FirebaseAutomationRepository is introduced in Phase 8.',
  );
});

// ── Alarm ─────────────────────────────────────────────────────────────────────

final alarmRepositoryProvider = Provider<AlarmRepository>((ref) {
  final environment = ref.watch(environmentProvider);
  if (environment.demoMode) {
    return FakeAlarmRepository();
  }
  throw UnimplementedError('FirebaseAlarmRepository is introduced in Phase 6.');
});

// ── Firmware ──────────────────────────────────────────────────────────────────

final firmwareRepositoryProvider = Provider<FirmwareRepository>((ref) {
  final environment = ref.watch(environmentProvider);
  if (environment.demoMode) {
    return FakeFirmwareRepository();
  }
  throw UnimplementedError(
    'FirebaseFirmwareRepository is introduced in Phase 9.',
  );
});

// ── Notifications ─────────────────────────────────────────────────────────────

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final environment = ref.watch(environmentProvider);
  if (environment.demoMode) {
    return FakeNotificationRepository();
  }
  throw UnimplementedError(
    'FirebaseNotificationRepository is introduced in Phase 8.',
  );
});
