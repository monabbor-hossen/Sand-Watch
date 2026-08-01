import '../../../../core/errors/failure.dart';
import '../../../../core/result/result.dart';
import '../domain/entities/group_models.dart';
import '../domain/repositories/group_repository.dart';

/// Demo-mode group repository.
class FakeGroupRepository implements GroupRepository {
  final List<DeviceGroup> _groups = [
    DeviceGroup(
      id: 'grp-001',
      ownerId: 'demo-user',
      name: 'Home',
      deviceIds: ['HG-000001', 'HG-000002'],
      createdAt: DateTime(2026, 1, 15),
      updatedAt: DateTime(2026, 1, 15),
      description: 'All home hourglasses',
      iconName: 'home',
    ),
    DeviceGroup(
      id: 'grp-002',
      ownerId: 'demo-user',
      name: 'Work',
      deviceIds: ['HG-000003', 'HG-000004'],
      createdAt: DateTime(2026, 2, 1),
      updatedAt: DateTime(2026, 2, 1),
      description: 'Office and study',
      iconName: 'work',
    ),
  ];

  @override
  Stream<List<DeviceGroup>> watchGroups(String userId) async* {
    yield List.unmodifiable(_groups);
  }

  @override
  Future<Result<DeviceGroup>> createGroup({
    required String userId,
    required String name,
    required List<String> deviceIds,
    String? description,
  }) async {
    final group = DeviceGroup(
      id: 'grp-${_groups.length + 1}',
      ownerId: userId,
      name: name,
      deviceIds: deviceIds,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      description: description,
    );
    _groups.add(group);
    return Success(group);
  }

  @override
  Future<Result<DeviceGroup>> updateGroup({
    required String groupId,
    String? name,
    List<String>? deviceIds,
    String? description,
  }) async {
    final idx = _groups.indexWhere((g) => g.id == groupId);
    if (idx == -1) {
      return Error(
        const Failure(kind: FailureKind.notFound, message: 'Group not found.'),
      );
    }
    final updated = DeviceGroup(
      id: _groups[idx].id,
      ownerId: _groups[idx].ownerId,
      name: name ?? _groups[idx].name,
      deviceIds: deviceIds ?? _groups[idx].deviceIds,
      createdAt: _groups[idx].createdAt,
      updatedAt: DateTime.now(),
      description: description ?? _groups[idx].description,
      iconName: _groups[idx].iconName,
    );
    _groups[idx] = updated;
    return Success(updated);
  }

  @override
  Future<Result<void>> deleteGroup({required String groupId}) async {
    _groups.removeWhere((g) => g.id == groupId);
    return const Success(null);
  }

  @override
  Future<Result<GroupCommandResult>> sendGroupCommand({
    required String groupId,
    required String commandType,
    required Map<String, Object?> payload,
  }) async {
    final group = _groups.firstWhere((g) => g.id == groupId);
    final startedAt = DateTime.now();
    await Future<void>.delayed(const Duration(milliseconds: 400));
    // Simulate HG-000003 (offline) failing and others succeeding.
    final results = group.deviceIds.map((id) {
      final isOffline = id == 'HG-000003';
      return GroupDeviceResult(
        deviceId: id,
        deviceName: id,
        status: isOffline
            ? GroupCommandStatus.offline
            : GroupCommandStatus.successful,
      );
    }).toList();

    return Success(
      GroupCommandResult(
        groupId: groupId,
        commandType: commandType,
        deviceResults: results,
        startedAt: startedAt,
        completedAt: DateTime.now(),
      ),
    );
  }
}
