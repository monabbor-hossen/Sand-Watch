import '../../../../core/result/result.dart';
import '../entities/scene_models.dart';

/// Contract for scene CRUD and scene application.
///
/// Implementations: [FakeSceneRepository] (demo), [FirebaseSceneRepository] (Phase 7).
abstract interface class SceneRepository {
  Stream<List<Scene>> watchScenes(String userId);

  Future<Result<Scene>> createScene({
    required String userId,
    required String name,
    required SceneTemplate template,
    required List<String> targetDeviceIds,
    List<String> targetGroupIds,
    int? timerDurationSeconds,
    int? brightness,
    String? sandColorHex,
    String? movingSandColorHex,
    double? animationSpeed,
    String? alarmTuneId,
    int? volume,
  });

  Future<Result<void>> deleteScene({required String sceneId});

  /// Apply a scene to all of its target devices/groups.
  Future<Result<void>> applyScene({required String sceneId});
}
