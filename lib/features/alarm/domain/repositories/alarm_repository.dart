import '../../../../core/result/result.dart';
import '../entities/alarm_models.dart';

/// Contract for alarm tune library and upload orchestration.
///
/// Implementations: [FakeAlarmRepository] (demo), [FirebaseAlarmRepository] (Phase 6).
abstract interface class AlarmRepository {
  /// Stream of all alarm tunes owned by [userId].
  Stream<List<AlarmTune>> watchAlarmTunes(String userId);

  /// Begin an upload flow to one or more devices.
  ///
  /// Returns a stream of [AlarmUploadTask] updates for each target device.
  /// Each device gets an independent upload task; one device failing does not
  /// cancel other devices.
  Stream<AlarmUploadTask> uploadAlarmTune({
    required String userId,
    required String localFilePath,
    required String tuneName,
    required List<String> targetDeviceIds,
  });

  Future<Result<void>> deleteAlarmTune({required String tuneId});

  /// Cancel an in-progress upload task.
  Future<Result<void>> cancelUpload({required String taskId});
}
