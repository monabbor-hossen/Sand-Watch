import 'package:get_it/get_it.dart';

import '../core/config/app_environment.dart';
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

/// Global [GetIt] instance — access repositories anywhere via [sl<T>()].
///
/// Call [setupServiceLocator] once during bootstrap before [runApp].
final GetIt sl = GetIt.instance;

/// Registers all application singletons based on the resolved [AppEnvironment].
///
/// Demo mode → fake in-memory implementations.
/// Production → real Firebase/MQTT implementations (introduced per-phase).
///
/// No global variables are created — all state lives inside [GetIt] and is
/// accessed through typed lookups. One customer's repositories are never
/// shared with another because each user session owns its own registered
/// instances (re-registered on auth state change in Phase 2).
void setupServiceLocator(AppEnvironment env) {
  // Allow re-registration to support hot restart in debug mode.
  sl.allowReassignment = true;

  // ── Environment ────────────────────────────────────────────────────────────
  sl.registerSingleton<AppEnvironment>(env);

  // ── Auth ───────────────────────────────────────────────────────────────────
  sl.registerSingleton<AuthRepository>(
    env.demoMode
        ? FakeAuthRepository()
        : throw UnimplementedError(
            'FirebaseAuthRepository is introduced in Phase 2. '
            'Run with --dart-define=DEMO_MODE=true for Phase 1.',
          ),
  );

  // ── Devices ────────────────────────────────────────────────────────────────
  sl.registerSingleton<DeviceRepository>(
    env.demoMode
        ? FakeDeviceRepository()
        : throw UnimplementedError(
            'FirebaseDeviceRepository is introduced in Phase 10.',
          ),
  );

  // ── Connection manager ────────────────────────────────────────────────────
  sl.registerSingleton<DeviceConnectionManager>(() {
    final repo = sl<DeviceRepository>();
    if (repo is FakeDeviceRepository) {
      return FakeDeviceConnectionManager(repo);
    }
    throw UnimplementedError(
      'Production connection adapters are introduced in Phase 10.',
    );
  }());

  // ── Groups ────────────────────────────────────────────────────────────────
  sl.registerSingleton<GroupRepository>(
    env.demoMode
        ? FakeGroupRepository()
        : throw UnimplementedError(
            'FirebaseGroupRepository is introduced in Phase 7.',
          ),
  );

  // ── Scenes ────────────────────────────────────────────────────────────────
  sl.registerSingleton<SceneRepository>(
    env.demoMode
        ? FakeSceneRepository()
        : throw UnimplementedError(
            'FirebaseSceneRepository is introduced in Phase 7.',
          ),
  );

  // ── Automation ────────────────────────────────────────────────────────────
  sl.registerSingleton<AutomationRepository>(
    env.demoMode
        ? FakeAutomationRepository()
        : throw UnimplementedError(
            'FirebaseAutomationRepository is introduced in Phase 8.',
          ),
  );

  // ── Alarm ─────────────────────────────────────────────────────────────────
  sl.registerSingleton<AlarmRepository>(
    env.demoMode
        ? FakeAlarmRepository()
        : throw UnimplementedError(
            'FirebaseAlarmRepository is introduced in Phase 6.',
          ),
  );

  // ── Firmware ──────────────────────────────────────────────────────────────
  sl.registerSingleton<FirmwareRepository>(
    env.demoMode
        ? FakeFirmwareRepository()
        : throw UnimplementedError(
            'FirebaseFirmwareRepository is introduced in Phase 9.',
          ),
  );

  // ── Notifications ─────────────────────────────────────────────────────────
  sl.registerSingleton<NotificationRepository>(
    env.demoMode
        ? FakeNotificationRepository()
        : throw UnimplementedError(
            'FirebaseNotificationRepository is introduced in Phase 8.',
          ),
  );
}
