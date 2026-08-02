import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../domain/entities/device_models.dart';

/// A small pill badge showing the active transport with its spec color.
class DeviceConnectionBadge extends StatelessWidget {
  const DeviceConnectionBadge({required this.transport, super.key});

  final DeviceTransport transport;

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = _props(transport);
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.pill)),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.small,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 10,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  (String, Color, IconData) _props(DeviceTransport transport) {
    return switch (transport) {
      DeviceTransport.cloud => ('Cloud', AppColors.cloud, Icons.cloud_rounded),
      DeviceTransport.bluetooth => (
        'BLE',
        AppColors.bluetooth,
        Icons.bluetooth_rounded,
      ),
      DeviceTransport.hotspot => (
          'Hotspot',
          AppColors.hotspot,
          Icons.wifi_tethering_rounded,
        ),
      DeviceTransport.wifi => (
          'Wi-Fi',
          AppColors.homeWifi,
          Icons.wifi_rounded,
        ),
      DeviceTransport.none => (
          'Offline',
          AppColors.statusOffline,
          Icons.cloud_off_rounded,
        ),
    };
  }
}
