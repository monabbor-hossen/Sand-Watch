import '../../../../core/result/result.dart';
import '../domain/entities/automation_models.dart';
import '../domain/repositories/automation_repository.dart';

/// Demo-mode automation repository with two example automations.
class FakeAutomationRepository implements AutomationRepository {
  final List<AutomationRule> _automations = [
    AutomationRule(
      id: 'auto-001',
      ownerId: 'demo-user',
      name: 'Morning Focus',
      trigger: const ScheduleTrigger(
        time: (hour: 9, minute: 0),
        weekdays: [1, 2, 3, 4, 5],
      ),
      actions: [const StartTimerAction(durationSeconds: 25 * 60)],
      target: const AutomationTarget(deviceIds: ['HG-000001']),
      isEnabled: true,
      requiresCloud: true,
      createdAt: DateTime(2026, 1, 10),
      updatedAt: DateTime(2026, 1, 10),
      lastExecutedAt: DateTime(2026, 7, 31, 9, 0),
    ),
    AutomationRule(
      id: 'auto-002',
      ownerId: 'demo-user',
      name: 'Night Mode',
      trigger: const ScheduleTrigger(
        time: (hour: 22, minute: 0),
        weekdays: null,
      ),
      actions: [
        const SetBrightnessAction(brightness: 40),
        const SetColorsAction(
          sandColorHex: '8B6CFF',
          movingSandColorHex: '4D7CFE',
        ),
      ],
      target: const AutomationTarget(groupIds: ['grp-001']),
      isEnabled: false,
      requiresCloud: true,
      createdAt: DateTime(2026, 2, 5),
      updatedAt: DateTime(2026, 2, 5),
    ),
  ];

  @override
  Stream<List<AutomationRule>> watchAutomations(String userId) async* {
    yield List.unmodifiable(_automations);
  }

  @override
  Future<Result<AutomationRule>> createAutomation({
    required String userId,
    required String name,
    required AutomationTrigger trigger,
    required List<AutomationAction> actions,
    required AutomationTarget target,
  }) async {
    final rule = AutomationRule(
      id: 'auto-${_automations.length + 1}',
      ownerId: userId,
      name: name,
      trigger: trigger,
      actions: actions,
      target: target,
      isEnabled: true,
      requiresCloud: true,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    _automations.add(rule);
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
    final idx = _automations.indexWhere((a) => a.id == automationId);
    if (idx == -1) return const Success(null);
    final old = _automations[idx];
    _automations[idx] = AutomationRule(
      id: old.id,
      ownerId: old.ownerId,
      name: name ?? old.name,
      trigger: trigger ?? old.trigger,
      actions: actions ?? old.actions,
      target: target ?? old.target,
      isEnabled: isEnabled ?? old.isEnabled,
      requiresCloud: old.requiresCloud,
      createdAt: old.createdAt,
      updatedAt: DateTime.now(),
      lastExecutedAt: old.lastExecutedAt,
    );
    return const Success(null);
  }

  @override
  Future<Result<void>> deleteAutomation({required String automationId}) async {
    _automations.removeWhere((a) => a.id == automationId);
    return const Success(null);
  }

  @override
  Future<Result<void>> setEnabled({
    required String automationId,
    required bool enabled,
  }) async {
    return updateAutomation(automationId: automationId, isEnabled: enabled);
  }
}
