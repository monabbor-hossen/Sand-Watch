import 'package:equatable/equatable.dart';

class AlarmTune extends Equatable {
  const AlarmTune({
    required this.id,
    required this.name,
    required this.duration,
    required this.isCustom,
    this.sourcePath,
    this.uploadedAt,
  });

  final String id;
  final String name;
  final Duration duration;
  
  /// True if uploaded by the user. False if it's a built-in firmware alarm.
  final bool isCustom;
  
  /// The local path or URL to preview the file. Null if it's only on the device.
  final String? sourcePath;
  
  final DateTime? uploadedAt;

  @override
  List<Object?> get props => [id, name, duration, isCustom, sourcePath, uploadedAt];
}

enum UploadTaskState {
  picking,
  trimming,
  processing,
  transferring,
  verifying,
  completed,
  failed
}

class AlarmUploadTask extends Equatable {
  const AlarmUploadTask({
    required this.taskId,
    required this.deviceId,
    required this.state,
    this.sourceFilePath,
    this.processedFilePath,
    this.errorMessage,
    this.progress = 0.0,
  });

  final String taskId;
  final String deviceId;
  final UploadTaskState state;
  final String? sourceFilePath;
  final String? processedFilePath;
  final String? errorMessage;
  
  /// Progress from 0.0 to 1.0 (used mainly during 'transferring' phase)
  final double progress;

  AlarmUploadTask copyWith({
    UploadTaskState? state,
    String? sourceFilePath,
    String? processedFilePath,
    String? errorMessage,
    double? progress,
  }) {
    return AlarmUploadTask(
      taskId: taskId,
      deviceId: deviceId,
      state: state ?? this.state,
      sourceFilePath: sourceFilePath ?? this.sourceFilePath,
      processedFilePath: processedFilePath ?? this.processedFilePath,
      errorMessage: errorMessage ?? this.errorMessage,
      progress: progress ?? this.progress,
    );
  }

  @override
  List<Object?> get props => [
        taskId,
        deviceId,
        state,
        sourceFilePath,
        processedFilePath,
        errorMessage,
        progress,
      ];
}
