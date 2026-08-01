/// Domain models for automations.
library;

// ── Triggers ─────────────────────────────────────────────────────────────────

sealed class AutomationTrigger {
  const AutomationTrigger();
}

final class ScheduleTrigger extends AutomationTrigger {
  const ScheduleTrigger({required this.time, this.weekdays});

  /// Wall-clock time of day (hour and minute).
  final ({int hour, int minute}) time;

  /// If null, fires every day. Values: 1 = Monday … 7 = Sunday.
  final List<int>? weekdays;
}

final class TimerCompletedTrigger extends AutomationTrigger {
  const TimerCompletedTrigger({required this.deviceId});

  final String deviceId;
}

final class DeviceOnlineTrigger extends AutomationTrigger {
  const DeviceOnlineTrigger({required this.deviceId});

  final String deviceId;
}

final class DeviceOfflineTrigger extends AutomationTrigger {
  const DeviceOfflineTrigger({required this.deviceId});

  final String deviceId;
}

final class TemperatureThresholdTrigger extends AutomationTrigger {
  const TemperatureThresholdTrigger({
    required this.deviceId,
    required this.thresholdCelsius,
    required this.above,
  });

  final String deviceId;
  final double thresholdCelsius;

  /// If true, fires when temp rises above threshold; false = falls below.
  final bool above;
}

// ── Actions ──────────────────────────────────────────────────────────────────

sealed class AutomationAction {
  const AutomationAction();
}

final class StartTimerAction extends AutomationAction {
  const StartTimerAction({required this.durationSeconds});

  final int durationSeconds;
}

final class PauseTimerAction extends AutomationAction {
  const PauseTimerAction();
}

final class ResetTimerAction extends AutomationAction {
  const ResetTimerAction();
}

final class AddTimeAction extends AutomationAction {
  const AddTimeAction({required this.additionalSeconds});

  final int additionalSeconds;
}

final class SetBrightnessAction extends AutomationAction {
  const SetBrightnessAction({required this.brightness});

  /// 0–255
  final int brightness;
}

final class SetColorsAction extends AutomationAction {
  const SetColorsAction({this.sandColorHex, this.movingSandColorHex});

  final String? sandColorHex;
  final String? movingSandColorHex;
}

final class ApplySceneAction extends AutomationAction {
  const ApplySceneAction({required this.sceneId});

  final String sceneId;
}

final class SendNotificationAction extends AutomationAction {
  const SendNotificationAction({required this.title, required this.body});

  final String title;
  final String body;
}

// ── Automation target ─────────────────────────────────────────────────────────

class AutomationTarget {
  const AutomationTarget({this.deviceIds = const [], this.groupIds = const []});

  final List<String> deviceIds;
  final List<String> groupIds;

  bool get isEmpty => deviceIds.isEmpty && groupIds.isEmpty;
}

// ── Automation rule ───────────────────────────────────────────────────────────

class AutomationRule {
  const AutomationRule({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.trigger,
    required this.actions,
    required this.target,
    required this.isEnabled,
    required this.requiresCloud,
    required this.createdAt,
    required this.updatedAt,
    this.lastExecutedAt,
    this.lastErrorMessage,
  });

  final String id;
  final String ownerId;
  final String name;
  final AutomationTrigger trigger;
  final List<AutomationAction> actions;
  final AutomationTarget target;
  final bool isEnabled;

  /// If true, this automation requires cloud connectivity to execute.
  /// Future: local automations may run directly on the ESP32.
  final bool requiresCloud;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastExecutedAt;
  final String? lastErrorMessage;
}
