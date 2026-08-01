/// Domain models for scenes.
library;

// ── Scene template identifiers ──────────────────────────────────────────────

enum SceneTemplate {
  focus,
  study,
  meditation,
  meeting,
  morning,
  night,
  workout,
  custom,
}

// ── Scene ────────────────────────────────────────────────────────────────────

/// A named configuration of device settings that can be applied at once.
///
/// Any field that is null means "do not change that setting" when the scene
/// is applied to a device.
class Scene {
  const Scene({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.template,
    required this.targetDeviceIds,
    required this.targetGroupIds,
    required this.createdAt,
    required this.updatedAt,
    this.timerDurationSeconds,
    this.brightness,
    this.sandColorHex,
    this.movingSandColorHex,
    this.animationSpeed,
    this.alarmTuneId,
    this.volume,
    this.description,
    this.iconName,
  });

  final String id;
  final String ownerId;
  final String name;
  final SceneTemplate template;
  final List<String> targetDeviceIds;
  final List<String> targetGroupIds;
  final DateTime createdAt;
  final DateTime updatedAt;

  // ── Scene parameters ─────────────────────────────────────────────────
  final int? timerDurationSeconds;

  /// 0–255
  final int? brightness;
  final String? sandColorHex;
  final String? movingSandColorHex;

  /// 0.0–1.0 (normalized)
  final double? animationSpeed;
  final String? alarmTuneId;

  /// 0–100
  final int? volume;
  final String? description;
  final String? iconName;
}
