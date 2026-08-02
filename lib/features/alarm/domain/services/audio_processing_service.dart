import '../../../../core/result/result.dart';

/// Abstraction for compressing and transcoding audio files to meet hardware limits.
/// 
/// The ESP32 requires compressed audio (preferably MP3 or OPUS) under ~150 KB
/// for the 30-second maximum duration.
abstract interface class AudioProcessingService {
  
  /// Takes a raw audio file path, a start and end time (from the trimmer), 
  /// and outputs a compressed file suitable for device transfer.
  Future<Result<String>> trimAndCompress({
    required String sourcePath,
    required Duration startTime,
    required Duration endTime,
  });

  /// Deletes temporary files created during processing.
  Future<void> cleanup(String filePath);
}

/// A placeholder implementation that just returns the original file path.
/// In production, this needs FFMPEG or native iOS/Android transcoding tools.
class MockAudioProcessingService implements AudioProcessingService {
  @override
  Future<Result<String>> trimAndCompress({
    required String sourcePath,
    required Duration startTime,
    required Duration endTime,
  }) async {
    // Simulate processing delay
    await Future<void>.delayed(const Duration(seconds: 2));
    
    // In a real app, this would use a package like ffmpeg_kit_flutter
    // to output an MP3 file at ~32kbps to ensure it fits the 150KB limit.
    return Success(sourcePath);
  }

  @override
  Future<void> cleanup(String filePath) async {
    // No-op for mock
  }
}
