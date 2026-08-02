import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_radius.dart';
import '../cubit/alarm_upload_cubit.dart';

class AlarmTrimmerScreen extends StatefulWidget {
  const AlarmTrimmerScreen({super.key});

  @override
  State<AlarmTrimmerScreen> createState() => _AlarmTrimmerScreenState();
}

class _AlarmTrimmerScreenState extends State<AlarmTrimmerScreen> {
  // Normally we would use PlayerController from audio_waveforms
  // and manage the trimming state here.
  // For this scaffold, we simulate a selected 30s window.
  final Duration _startTime = Duration.zero;
  final Duration _duration = const Duration(seconds: 30);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Trim Audio', style: TextStyle(color: AppColors.textPrimary)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 150,
              decoration: BoxDecoration(
                color: AppColors.backgroundCard,
                borderRadius: BorderRadius.circular(AppRadius.large),
              ),
              child: const Center(
                child: Text(
                  'Waveform Visualization\n(Requires Native audio_waveforms setup)',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const Text(
              'Max duration: 30s',
              style: TextStyle(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.background,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.large),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.medium),
                ),
              ),
              onPressed: () {
                context.read<AlarmUploadCubit>().processAndUpload(
                  _startTime,
                  _startTime + _duration,
                );
                Navigator.of(context).pop(); // Return to library
              },
              child: const Text('Upload to Device', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }
}
