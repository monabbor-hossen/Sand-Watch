import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/service_locator.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../domain/entities/alarm_models.dart';
import '../../domain/services/audio_processing_service.dart';
import '../cubit/alarm_library_cubit.dart';
import '../cubit/alarm_upload_cubit.dart';
import 'alarm_trimmer_screen.dart';

class AlarmLibraryScreen extends StatelessWidget {
  const AlarmLibraryScreen({super.key, required this.deviceId});
  
  final String deviceId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<AlarmLibraryCubit>()),
        BlocProvider(create: (_) => AlarmUploadCubit(sl<AudioProcessingService>())),
      ],
      child: _AlarmLibraryView(deviceId: deviceId),
    );
  }
}

class _AlarmLibraryView extends StatelessWidget {
  const _AlarmLibraryView({required this.deviceId});
  final String deviceId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Alarm Tunes', style: TextStyle(color: AppColors.textPrimary)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: BlocConsumer<AlarmUploadCubit, AlarmUploadTask?>(
        listener: (context, state) {
          if (state?.state == UploadTaskState.trimming) {
            // Navigate to trimmer screen
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BlocProvider.value(
                  value: context.read<AlarmUploadCubit>(),
                  child: const AlarmTrimmerScreen(),
                ),
              ),
            );
          } else if (state?.state == UploadTaskState.failed) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state?.errorMessage ?? 'Upload failed'),
                backgroundColor: AppColors.statusError,
              ),
            );
          }
        },
        builder: (context, uploadState) {
          return Stack(
            children: [
              BlocBuilder<AlarmLibraryCubit, List<AlarmTune>>(
                builder: (context, tunes) {
                  final customTunes = tunes.where((t) => t.isCustom).toList();
                  final defaultTunes = tunes.where((t) => !t.isCustom).toList();

                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.large),
                    children: [
                      _buildSectionTitle('My Uploads', context),
                      const SizedBox(height: AppSpacing.medium),
                      if (customTunes.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(bottom: AppSpacing.large),
                          child: Text(
                            'No custom alarms uploaded yet.',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      else
                        ...customTunes.map((t) => _AlarmTile(tune: t)),
                        
                      const SizedBox(height: AppSpacing.xl),
                      _buildSectionTitle('Built-in Chimes', context),
                      const SizedBox(height: AppSpacing.medium),
                      ...defaultTunes.map((t) => _AlarmTile(tune: t)),
                    ],
                  );
                },
              ),
              if (uploadState?.state == UploadTaskState.processing ||
                  uploadState?.state == UploadTaskState.transferring ||
                  uploadState?.state == UploadTaskState.verifying)
                _buildUploadOverlay(uploadState!),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          context.read<AlarmUploadCubit>().pickFile(deviceId);
        },
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.background,
        icon: const Icon(Icons.upload_file_rounded),
        label: const Text('Upload Custom', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildSectionTitle(String title, BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildUploadOverlay(AlarmUploadTask task) {
    String message = 'Processing...';
    if (task.state == UploadTaskState.transferring) {
      message = 'Transferring to Device... ${(task.progress * 100).toInt()}%';
    } else if (task.state == UploadTaskState.verifying) {
      message = 'Verifying...';
    }

    return Container(
      color: Colors.black87,
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.xl),
          margin: const EdgeInsets.all(AppSpacing.large),
          decoration: BoxDecoration(
            color: AppColors.backgroundCard,
            borderRadius: BorderRadius.circular(AppRadius.large),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: AppSpacing.large),
              Text(
                message,
                style: const TextStyle(color: AppColors.textPrimary),
                textAlign: TextAlign.center,
              ),
              if (task.state == UploadTaskState.transferring) ...[
                const SizedBox(height: AppSpacing.medium),
                LinearProgressIndicator(
                  value: task.progress,
                  backgroundColor: AppColors.backgroundElevated,
                  color: AppColors.primary,
                ),
              ]
            ],
          ),
        ),
      ),
    );
  }
}

class _AlarmTile extends StatelessWidget {
  const _AlarmTile({required this.tune});
  final AlarmTune tune;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.medium),
      decoration: BoxDecoration(
        color: AppColors.backgroundCard,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: ListTile(
        leading: Icon(
          tune.isCustom ? Icons.music_note_rounded : Icons.library_music_rounded,
          color: tune.isCustom ? AppColors.primary : AppColors.textSecondary,
        ),
        title: Text(
          tune.name,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          '${tune.duration.inSeconds} sec',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        trailing: const Icon(Icons.play_circle_fill_rounded, color: AppColors.textSecondary),
        onTap: () {
          // Play preview
        },
      ),
    );
  }
}
