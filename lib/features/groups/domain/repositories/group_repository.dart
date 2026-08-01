import '../../../../core/result/result.dart';
import '../entities/group_models.dart';

/// Contract for group CRUD and group command dispatch.
///
/// Implementations: [FakeGroupRepository] (demo), [FirebaseGroupRepository] (Phase 7).
abstract interface class GroupRepository {
  Stream<List<DeviceGroup>> watchGroups(String userId);

  Future<Result<DeviceGroup>> createGroup({
    required String userId,
    required String name,
    required List<String> deviceIds,
    String? description,
  });

  Future<Result<DeviceGroup>> updateGroup({
    required String groupId,
    String? name,
    List<String>? deviceIds,
    String? description,
  });

  Future<Result<void>> deleteGroup({required String groupId});

  /// Send [commandType] with [payload] to all devices in the group.
  ///
  /// Returns a [GroupCommandResult] showing per-device outcomes.
  /// Never returns a single global success when individual devices may have failed.
  Future<Result<GroupCommandResult>> sendGroupCommand({
    required String groupId,
    required String commandType,
    required Map<String, Object?> payload,
  });
}
