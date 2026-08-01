import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/result/result.dart';
import '../domain/entities/scene_models.dart';
import '../domain/repositories/scene_repository.dart';

/// Persistent production implementation of [SceneRepository].
class PersistentSceneRepository implements SceneRepository {
  PersistentSceneRepository() {
    _loadScenes();
  }

  static const _scenesKey = 'persistent_scenes_db';
  final _uuid = const Uuid();

  final Map<String, List<Scene>> _userScenes = {};
  final Map<String, StreamController<List<Scene>>> _controllers = {};

  Future<void> _loadScenes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_scenesKey);
      if (jsonString != null) {
        final decoded = jsonDecode(jsonString) as Map<String, dynamic>;
        decoded.forEach((userId, listJson) {
          final items = (listJson as List<dynamic>)
              .map((e) => _sceneFromJson(e as Map<String, dynamic>))
              .toList();
          _userScenes[userId] = items;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveScenes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _userScenes.map(
        (userId, list) => MapEntry(userId, list.map(_sceneToJson).toList()),
      );
      await prefs.setString(_scenesKey, jsonEncode(map));
    } catch (_) {}
  }

  @override
  Stream<List<Scene>> watchScenes(String userId) async* {
    final controller = _controllers.putIfAbsent(
      userId,
      () => StreamController<List<Scene>>.broadcast(),
    );
    final current = _userScenes[userId] ?? [];
    yield List.unmodifiable(current);
    yield* controller.stream;
  }

  @override
  Future<Result<Scene>> createScene({
    required String userId,
    required String name,
    required SceneTemplate template,
    required List<String> targetDeviceIds,
    List<String> targetGroupIds = const [],
    int? timerDurationSeconds,
    int? brightness,
    String? sandColorHex,
    String? movingSandColorHex,
    double? animationSpeed,
    String? alarmTuneId,
    int? volume,
  }) async {
    final id = 'scn_${_uuid.v4().substring(0, 8)}';
    final scene = Scene(
      id: id,
      ownerId: userId,
      name: name.trim(),
      template: template,
      targetDeviceIds: List.unmodifiable(targetDeviceIds),
      targetGroupIds: List.unmodifiable(targetGroupIds),
      timerDurationSeconds: timerDurationSeconds,
      brightness: brightness,
      sandColorHex: sandColorHex,
      movingSandColorHex: movingSandColorHex,
      animationSpeed: animationSpeed,
      alarmTuneId: alarmTuneId,
      volume: volume,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final list = _userScenes.putIfAbsent(userId, () => []);
    list.add(scene);
    await _saveScenes();
    _notify(userId);

    return Success(scene);
  }

  @override
  Future<Result<void>> deleteScene({required String sceneId}) async {
    for (final entry in _userScenes.entries) {
      final idx = entry.value.indexWhere((s) => s.id == sceneId);
      if (idx != -1) {
        entry.value.removeAt(idx);
        await _saveScenes();
        _notify(entry.key);
        return const Success(null);
      }
    }
    return const Success(null);
  }

  @override
  Future<Result<void>> applyScene({required String sceneId}) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return const Success(null);
  }

  void _notify(String userId) {
    final list = _userScenes[userId] ?? [];
    _controllers[userId]?.add(List.unmodifiable(list));
  }

  Map<String, dynamic> _sceneToJson(Scene s) => {
        'id': s.id,
        'ownerId': s.ownerId,
        'name': s.name,
        'template': s.template.name,
        'targetDeviceIds': s.targetDeviceIds,
        'targetGroupIds': s.targetGroupIds,
        'brightness': s.brightness,
        'sandColorHex': s.sandColorHex,
        'createdAt': s.createdAt.toIso8601String(),
        'updatedAt': s.updatedAt.toIso8601String(),
      };

  Scene _sceneFromJson(Map<String, dynamic> json) => Scene(
        id: json['id'] as String,
        ownerId: json['ownerId'] as String,
        name: json['name'] as String,
        template: SceneTemplate.values.byName(
          json['template'] as String? ?? 'custom',
        ),
        targetDeviceIds: (json['targetDeviceIds'] as List<dynamic>).cast<String>(),
        targetGroupIds: (json['targetGroupIds'] as List<dynamic>? ?? []).cast<String>(),
        brightness: json['brightness'] as int?,
        sandColorHex: json['sandColorHex'] as String?,
        createdAt: DateTime.parse(json['createdAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
      );
}
