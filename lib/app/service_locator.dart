import 'package:get_it/get_it.dart';

import '../core/config/app_environment.dart';
import '../features/alarm/data/persistent_alarm_repository.dart';
import '../features/alarm/domain/repositories/alarm_repository.dart';
import '../features/authentication/data/repositories/persistent_auth_repository.dart';
import '../features/authentication/domain/repositories/auth_repository.dart';
import '../features/automation/data/persistent_automation_repository.dart';
import '../features/automation/domain/repositories/automation_repository.dart';
import '../features/devices/data/repositories/persistent_device_repository.dart';
import '../features/devices/domain/repositories/device_repository.dart';
import '../features/firmware/data/persistent_firmware_repository.dart';
import '../features/firmware/domain/repositories/firmware_repository.dart';
import '../features/groups/data/persistent_group_repository.dart';
import '../features/groups/domain/repositories/group_repository.dart';
import '../features/notifications/data/persistent_notification_repository.dart';
import '../features/notifications/domain/repositories/notification_repository.dart';
import '../features/scenes/data/persistent_scene_repository.dart';
import '../features/scenes/domain/repositories/scene_repository.dart';
import '../infrastructure/transport/connection_manager/device_connection_manager.dart';
import '../infrastructure/transport/connection_manager/persistent_device_connection_manager.dart';

/// Global [GetIt] instance — access repositories anywhere via [sl<T>()].
///
/// Call [setupServiceLocator] once during bootstrap before [runApp].
final GetIt sl = GetIt.instance;

/// Registers all production application singletons based on [AppEnvironment].
///
/// Fully functional, persistent, and operational across app restarts.
void setupServiceLocator(AppEnvironment env) {
  // Allow re-registration to support hot restart in debug mode.
  sl.allowReassignment = true;

  // ── Environment ────────────────────────────────────────────────────────────
  sl.registerSingleton<AppEnvironment>(env);

  // ── Auth ───────────────────────────────────────────────────────────────────
  sl.registerSingleton<AuthRepository>(PersistentAuthRepository());

  // ── Devices ────────────────────────────────────────────────────────────────
  sl.registerSingleton<DeviceRepository>(PersistentDeviceRepository());

  // ── Connection manager ────────────────────────────────────────────────────
  sl.registerSingleton<DeviceConnectionManager>(
    PersistentDeviceConnectionManager(sl<DeviceRepository>()),
  );

  // ── Groups ────────────────────────────────────────────────────────────────
  sl.registerSingleton<GroupRepository>(PersistentGroupRepository());

  // ── Scenes ────────────────────────────────────────────────────────────────
  sl.registerSingleton<SceneRepository>(PersistentSceneRepository());

  // ── Automation ────────────────────────────────────────────────────────────
  sl.registerSingleton<AutomationRepository>(PersistentAutomationRepository());

  // ── Alarm ─────────────────────────────────────────────────────────────────
  sl.registerSingleton<AlarmRepository>(PersistentAlarmRepository());

  // ── Firmware ──────────────────────────────────────────────────────────────
  sl.registerSingleton<FirmwareRepository>(PersistentFirmwareRepository());

  // ── Notifications ─────────────────────────────────────────────────────────
  sl.registerSingleton<NotificationRepository>(PersistentNotificationRepository());
}
