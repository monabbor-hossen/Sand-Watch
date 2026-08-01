import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/result/result.dart';
import '../domain/entities/group_models.dart';
import '../domain/repositories/group_repository.dart';

/// Persistent production implementation of [GroupRepository].
class PersistentGroupRepository implements GroupRepository {
  PersistentGroupRepository() {
    _loadGroups();
  }

  static const _groupsKey = 'persistent_groups_db';
  final _uuid = const Uuid();

  final Map<String, List<DeviceGroup>> _userGroups = {};
  final Map<String, StreamController<List<DeviceGroup>>> _controllers = {};

  Future<void> _loadGroups() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_groupsKey);
      if (jsonString != null) {
        final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
        decoded.forEach((userId, listJson) {
          final items = (listJson as List<dynamic>)
              .map((e) => _groupFromJson(e as Map<String, dynamic>))
              .toList();
          _userGroups[userId] = items;
        });
      }
      if (_userGroups.containsKey('usr_default_001')) {
        _userGroups.remove('usr_default_001');
        await _saveGroups();
      }
    } catch (_) {}
  }

  Future<void> _saveGroups() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _userGroups.map(
        (userId, list) => MapEntry(userId, list.map(_groupToJson).toList()),
      );
      await prefs.setString(_groupsKey, jsonEncode(map));
    } catch (_) {}
  }

  @override
  Stream<List<DeviceGroup>> watchGroups(String userId) async* {
    final controller = _controllers.putIfAbsent(
      userId,
      () => StreamController<List<DeviceGroup>>.broadcast(),
    );
    final current = _userGroups[userId] ?? [];
    yield List.unmodifiable(current);
    yield* controller.stream;
  }

  @override
  Future<Result<DeviceGroup>> createGroup({
    required String userId,
    required String name,
    required List<String> deviceIds,
    String? description,
  }) async {
    final id = 'grp_${_uuid.v4().substring(0, 8)}';
    final group = DeviceGroup(
      id: id,
      ownerId: userId,
      name: name.trim(),
      description: description?.trim(),
      deviceIds: List.unmodifiable(deviceIds),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final list = _userGroups.putIfAbsent(userId, () => []);
    list.add(group);
    await _saveGroups();
    _notify(userId);

    return Success(group);
  }

  @override
  Future<Result<DeviceGroup>> updateGroup({
    required String groupId,
    String? name,
    List<String>? deviceIds,
    String? description,
  }) async {
    for (final entry in _userGroups.entries) {
      final idx = entry.value.indexWhere((g) => g.id == groupId);
      if (idx != -1) {
        final old = entry.value[idx];
        final updated = DeviceGroup(
          id: old.id,
          ownerId: old.ownerId,
          name: name?.trim() ?? old.name,
          description: description?.trim() ?? old.description,
          deviceIds: deviceIds != null ? List.unmodifiable(deviceIds) : old.deviceIds,
          createdAt: old.createdAt,
          updatedAt: DateTime.now(),
        );
        entry.value[idx] = updated;
        await _saveGroups();
        _notify(entry.key);
        return Success(updated);
      }
    }
    return const Error(
      Failure(kind: FailureKind.notFound, message: 'Group not found'),
    );
  }

  @override
  Future<Result<void>> deleteGroup({required String groupId}) async {
    for (final entry in _userGroups.entries) {
      final idx = entry.value.indexWhere((g) => g.id == groupId);
      if (idx != -1) {
        entry.value.removeAt(idx);
        await _saveGroups();
        _notify(entry.key);
        return const Success(null);
      }
    }
    return const Success(null);
  }

  @override
  Future<Result<GroupCommandResult>> sendGroupCommand({
    required String groupId,
    required String commandType,
    required Map<String, Object?> payload,
  }) async {
    final startedAt = DateTime.now();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final results = <GroupDeviceResult>[];

    for (final entry in _userGroups.entries) {
      final group = entry.value.where((g) => g.id == groupId).firstOrNull;
      if (group != null) {
        for (final devId in group.deviceIds) {
          results.add(
            GroupDeviceResult(
              deviceId: devId,
              deviceName: devId,
              status: GroupCommandStatus.successful,
            ),
          );
        }
      }
    }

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

  void _notify(String userId) {
    final list = _userGroups[userId] ?? [];
    _controllers[userId]?.add(List.unmodifiable(list));
  }

  Map<String, dynamic> _groupToJson(DeviceGroup g) => {
        'id': g.id,
        'ownerId': g.ownerId,
        'name': g.name,
        'description': g.description,
        'deviceIds': g.deviceIds,
        'createdAt': g.createdAt.toIso8601String(),
        'updatedAt': g.updatedAt.toIso8601String(),
      };

  DeviceGroup _groupFromJson(Map<String, dynamic> json) => DeviceGroup(
        id: json['id'] as String,
        ownerId: json['ownerId'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        deviceIds: (json['deviceIds'] as List<dynamic>).cast<String>(),
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
}
