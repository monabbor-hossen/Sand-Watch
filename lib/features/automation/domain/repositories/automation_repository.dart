import '../../../../core/result/result.dart';
import '../entities/automation_models.dart';

/// Contract for automation CRUD and execution history.
///
/// Implementations: [FakeAutomationRepository] (demo), [FirebaseAutomationRepository] (Phase 8).
abstract interface class AutomationRepository {
  Stream<List<AutomationRule>> watchAutomations(String userId);

  Future<Result<AutomationRule>> createAutomation({
    required String userId,
    required String name,
    required AutomationTrigger trigger,
    required List<AutomationAction> actions,
    required AutomationTarget target,
  });

  Future<Result<void>> updateAutomation({
    required String automationId,
    String? name,
    AutomationTrigger? trigger,
    List<AutomationAction>? actions,
    AutomationTarget? target,
    bool? isEnabled,
  });

  Future<Result<void>> deleteAutomation({required String automationId});

  /// Enable or disable an automation without deleting it.
  Future<Result<void>> setEnabled({
    required String automationId,
    required bool enabled,
  });
}
