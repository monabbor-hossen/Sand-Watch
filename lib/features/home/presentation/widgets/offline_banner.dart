import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';

/// A dismissible banner shown when one or more devices are offline.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({required this.offlineCount, super.key});

  final int offlineCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = offlineCount == 1
        ? '1 device is offline'
        : '$offlineCount devices are offline';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.statusOffline.withValues(alpha: 0.15),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.medium)),
        border: Border.all(
          color: AppColors.statusOffline.withValues(alpha: 0.35),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.medium,
          vertical: AppSpacing.small,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 18,
              color: AppColors.statusOffline,
            ),
            const SizedBox(width: AppSpacing.small),
            Expanded(
              child: Text(
                label,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
