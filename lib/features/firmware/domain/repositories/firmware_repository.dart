import '../../../../core/result/result.dart';
import '../entities/firmware_models.dart';

/// Contract for firmware release discovery and update orchestration.
///
/// Implementations: [FakeFirmwareRepository] (demo), [FirebaseFirmwareRepository] (Phase 9).
abstract interface class FirmwareRepository {
  /// Check if a firmware release is available for [deviceId].
  Future<Result<FirmwareRelease?>> checkForUpdate({
    required String deviceId,
    required String currentVersion,
    required String model,
    required String hardwareRevision,
  });

  /// Stream of firmware update progress for [deviceId].
  Stream<FirmwareUpdateTask> watchUpdateProgress(String deviceId);

  /// Instruct the device to download, verify, and install the release.
  ///
  /// The ESP32 downloads the binary from [release.storagePath], verifies the
  /// checksum, and applies it. The Flutter app monitors progress via
  /// [watchUpdateProgress].
  Future<Result<void>> startUpdate({
    required String deviceId,
    required FirmwareRelease release,
  });

  /// Fetch available releases for a model (for the releases list screen).
  Future<Result<List<FirmwareRelease>>> getReleases({
    required String model,
    bool stableOnly = true,
  });
}
