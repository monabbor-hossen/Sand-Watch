/// Barrel export for all demo-mode fake repository implementations.
///
/// Import this file in providers.dart to select fake repositories
/// when [AppEnvironment.demoMode] is true.
library;

export '../../features/alarm/data/fake_alarm_repository.dart';
export '../../features/authentication/data/repositories/fake_auth_repository.dart';
export '../../features/automation/data/fake_automation_repository.dart';
export '../../features/devices/data/repositories/fake_device_repository.dart';
export '../../features/firmware/data/fake_firmware_repository.dart';
export '../../features/groups/data/fake_group_repository.dart';
export '../../features/notifications/data/fake_notification_repository.dart';
export '../../features/scenes/data/fake_scene_repository.dart';
