import '../../../../core/result/result.dart';
import '../domain/entities/scene_models.dart';
import '../domain/repositories/scene_repository.dart';

/// Demo-mode scene repository with preset scenes matching the spec templates.
class FakeSceneRepository implements SceneRepository {
  final List<Scene> _scenes = [
    Scene(
      id: 'scene-focus',
      ownerId: 'demo-user',
      name: 'Focus',
      template: SceneTemplate.focus,
      targetDeviceIds: ['HG-000001'],
      targetGroupIds: [],
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
      timerDurationSeconds: 25 * 60,
      brightness: 200,
      sandColorHex: 'F2B84B',
      movingSandColorHex: 'FFFFFF',
      animationSpeed: 0.5,
      volume: 60,
      description: 'Pomodoro focus session',
      iconName: 'center_focus_strong',
    ),
    Scene(
      id: 'scene-meditation',
      ownerId: 'demo-user',
      name: 'Meditation',
      template: SceneTemplate.meditation,
      targetDeviceIds: ['HG-000002'],
      targetGroupIds: [],
      createdAt: DateTime(2026, 1, 2),
      updatedAt: DateTime(2026, 1, 2),
      timerDurationSeconds: 10 * 60,
      brightness: 80,
      sandColorHex: '8B6CFF',
      movingSandColorHex: '39D9F9',
      animationSpeed: 0.2,
      volume: 30,
      description: 'Calm breathing exercise',
      iconName: 'self_improvement',
    ),
    Scene(
      id: 'scene-morning',
      ownerId: 'demo-user',
      name: 'Morning',
      template: SceneTemplate.morning,
      targetDeviceIds: ['HG-000001', 'HG-000002'],
      targetGroupIds: ['grp-001'],
      createdAt: DateTime(2026, 1, 3),
      updatedAt: DateTime(2026, 1, 3),
      timerDurationSeconds: 5 * 60,
      brightness: 255,
      sandColorHex: 'F2B84B',
      movingSandColorHex: 'F97316',
      animationSpeed: 0.7,
      volume: 80,
      description: 'Start the day',
      iconName: 'wb_sunny',
    ),
  ];

  @override
  Stream<List<Scene>> watchScenes(String userId) async* {
    yield List.unmodifiable(_scenes);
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
    final scene = Scene(
      id: 'scene-${_scenes.length + 1}',
      ownerId: userId,
      name: name,
      template: template,
      targetDeviceIds: targetDeviceIds,
      targetGroupIds: targetGroupIds,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      timerDurationSeconds: timerDurationSeconds,
      brightness: brightness,
      sandColorHex: sandColorHex,
      movingSandColorHex: movingSandColorHex,
      animationSpeed: animationSpeed,
      alarmTuneId: alarmTuneId,
      volume: volume,
    );
    _scenes.add(scene);
    return Success(scene);
  }

  @override
  Future<Result<void>> deleteScene({required String sceneId}) async {
    _scenes.removeWhere((s) => s.id == sceneId);
    return const Success(null);
  }

  @override
  Future<Result<void>> applyScene({required String sceneId}) async {
    // Demo: simulate a short delay then success.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    return const Success(null);
  }
}
