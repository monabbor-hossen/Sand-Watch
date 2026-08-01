import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/result/result.dart';
import '../domain/entities/automation_models.dart';
import '../domain/repositories/automation_repository.dart';

/// Persistent production implementation of [AutomationRepository].
class PersistentAutomationRepository implements AutomationRepository {
  PersistentAutomationRepository() {
    _loadAutomations();
  }

  static const _automationsKey = 'persistent_automations_db';
  final _uuid = const Uuid();

  final Map<String, List<AutomationRule>> _userRules = {};
  final Map<String, StreamController<List<AutomationRule>>> _controllers = {};

  Future<void> _loadAutomations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_automationsKey);
      if (jsonString != null) {
        final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
        decoded.forEach((userId, listJson) {
          final items = (listJson as List<dynamic>)
              .map((e) => _ruleFromJson(e as Map<String, dynamic>))
              .toList();
          _userRules[userId] = items;
        });
      }
      if (_userRules.containsKey('usr_default_001')) {
        _userRules.remove('usr_default_001');
        await _saveAutomations();
      }
    } catch (_) {}
  }

  Future<void> _saveAutomations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _userRules.map(
        (userId, list) => MapEntry(userId, list.map(_ruleToJson).toList()),
      );
      await prefs.setString(_automationsKey, jsonEncode(map));
    } catch (_) {}
  }

  @override
  Stream<List<AutomationRule>> watchAutomations(String userId) async* {
    final controller = _controllers.putIfAbsent(
      userId,
      () => StreamController<List<AutomationRule>>.broadcast(),
    );
    final current = _userRules[userId] ?? [];
    yield List.unmodifiable(current);
    yield* controller.stream;
  }

  @override
  Future<Result<AutomationRule>> createAutomation({
    required String userId,
    required String name,
    required AutomationTrigger trigger,
    required List<AutomationAction> actions,
    required AutomationTarget target,
  }) async {
    final id = 'rule_${_uuid.v4().substring(0, 8)}';
    final rule = AutomationRule(
      id: id,
      ownerId: userId,
      name: name.trim(),
      trigger: trigger,
      actions: List.unmodifiable(actions),
      target: target,
      isEnabled: true,
      requiresCloud: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final list = _userRules.putIfAbsent(userId, () => []);
    list.add(rule);
    await _saveAutomations();
    _notify(userId);

    return Success(rule);
  }

  @override
  Future<Result<void>> updateAutomation({
    required String automationId,
    String? name,
    AutomationTrigger? trigger,
    List<AutomationAction>? actions,
    AutomationTarget? target,
    bool? isEnabled,
  }) async {
    for (final entry in _userRules.entries) {
      final idx = entry.value.indexWhere((r) => r.id == automationId);
      if (idx != -1) {
        final old = entry.value[idx];
        final updated = AutomationRule(
          id: old.id,
          ownerId: old.ownerId,
          name: name?.trim() ?? old.name,
          trigger: trigger ?? old.trigger,
          actions: actions != null ? List.unmodifiable(actions) : old.actions,
          target: target ?? old.target,
          isEnabled: isEnabled ?? old.isEnabled,
          requiresCloud: old.requiresCloud,
          createdAt: old.createdAt,
          updatedAt: DateTime.now(),
        );
        entry.value[idx] = updated;
        await _saveAutomations();
        _notify(entry.key);
        return const Success(null);
      }
    }
    return const Error(
      Failure(kind: FailureKind.notFound, message: 'Automation not found'),
    );
  }

  @override
  Future<Result<void>> deleteAutomation({required String automationId}) async {
    for (final entry in _userRules.entries) {
      final idx = entry.value.indexWhere((r) => r.id == automationId);
      if (idx != -1) {
        entry.value.removeAt(idx);
        await _saveAutomations();
        _notify(entry.key);
        return const Success(null);
      }
    }
    return const Success(null);
  }

  @override
  Future<Result<void>> setEnabled({
    required String automationId,
    required bool enabled,
  }) async {
    return updateAutomation(automationId: automationId, isEnabled: enabled);
  }

  void _notify(String userId) {
    final list = _userRules[userId] ?? [];
    _controllers[userId]?.add(List.unmodifiable(list));
  }

  Map<String, dynamic> _ruleToJson(AutomationRule r) => {
        'id': r.id,
        'ownerId': r.ownerId,
        'name': r.name,
        'isEnabled': r.isEnabled,
        'requiresCloud': r.requiresCloud,
        'triggerType': _triggerType(r.trigger),
        'triggerData': _triggerToJson(r.trigger),
        'createdAt': r.createdAt.toIso8601String(),
        'updatedAt': r.updatedAt.toIso8601String(),
      };

  String _triggerType(AutomationTrigger t) => switch (t) {
        ScheduleTrigger() => 'schedule',
        TimerCompletedTrigger() => 'timer_completed',
        DeviceOnlineTrigger() => 'device_online',
        DeviceOfflineTrigger() => 'device_offline',
        TemperatureThresholdTrigger() => 'temperature',
      };

  Map<String, dynamic> _triggerToJson(AutomationTrigger t) => switch (t) {
        ScheduleTrigger(:final time, :final weekdays) => {
            'hour': time.hour,
            'minute': time.minute,
            'weekdays': weekdays,
          },
        TimerCompletedTrigger(:final deviceId) => {'deviceId': deviceId},
        DeviceOnlineTrigger(:final deviceId) => {'deviceId': deviceId},
        DeviceOfflineTrigger(:final deviceId) => {'deviceId': deviceId},
        TemperatureThresholdTrigger(:final deviceId, :final thresholdCelsius, :final above) => {
            'deviceId': deviceId,
            'threshold': thresholdCelsius,
            'above': above,
          },
      };

  AutomationRule _ruleFromJson(Map<String, dynamic> json) {
    final triggerType = json['triggerType'] as String? ?? 'schedule';
    final triggerData = json['triggerData'] as Map<String, dynamic>? ?? {};

    AutomationTrigger trigger;
    switch (triggerType) {
      case 'timer_completed':
        trigger = TimerCompletedTrigger(
          deviceId: triggerData['deviceId'] as String? ?? '',
        );
      case 'device_online':
        trigger = DeviceOnlineTrigger(
          deviceId: triggerData['deviceId'] as String? ?? '',
        );
      case 'device_offline':
        trigger = DeviceOfflineTrigger(
          deviceId: triggerData['deviceId'] as String? ?? '',
        );
      case 'temperature':
        trigger = TemperatureThresholdTrigger(
          deviceId: triggerData['deviceId'] as String? ?? '',
          thresholdCelsius: (triggerData['threshold'] as num?)?.toDouble() ?? 30.0,
          above: triggerData['above'] as bool? ?? true,
        );
      default: // 'schedule'
        trigger = ScheduleTrigger(
          time: (
            hour: (triggerData['hour'] as int?) ?? 8,
            minute: (triggerData['minute'] as int?) ?? 0,
          ),
          weekdays: (triggerData['weekdays'] as List<dynamic>?)
              ?.map((e) => e as int)
              .toList(),
        );
    }

    return AutomationRule(
      id: json['id'] as String,
      ownerId: json['ownerId'] as String,
      name: json['name'] as String,
      trigger: trigger,
      actions: const [StartTimerAction(durationSeconds: 600)],
      target: const AutomationTarget(),
      isEnabled: json['isEnabled'] as bool? ?? true,
      requiresCloud: json['requiresCloud'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }
}
