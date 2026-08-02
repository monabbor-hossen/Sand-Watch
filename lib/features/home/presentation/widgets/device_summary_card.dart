import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/service_locator.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../devices/domain/entities/device_models.dart';
import '../../../devices/domain/repositories/device_repository.dart';
import '../../../devices/presentation/cubit/device_telemetry_cubit.dart';
import '../../../devices/presentation/widgets/device_connection_badge.dart';

/// A compact device card shown on the home dashboard.
///
/// Wraps itself in a [BlocProvider<DeviceTelemetryCubit>] so each card owns
/// its own telemetry stream. This mirrors [StreamProvider.family] isolation:
/// changing one card's state never triggers a rebuild on another card.
class DeviceSummaryCard extends StatelessWidget {
  const DeviceSummaryCard({required this.device, super.key});

  final HourglassDevice device;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DeviceTelemetryCubit>(
      create: (_) => DeviceTelemetryCubit(
        deviceId: device.id,
        deviceRepository: sl<DeviceRepository>(),
      ),
      child: _DeviceSummaryCardBody(device: device),
    );
  }
}

class _DeviceSummaryCardBody extends StatelessWidget {
  const _DeviceSummaryCardBody({required this.device});

  final HourglassDevice device;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isOffline = device.preferredTransport == DeviceTransport.none;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.glassSurface1,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.large)),
        border: Border.all(
          color: isOffline
              ? AppColors.glassBorder
              : _transportColor(device.preferredTransport).withValues(
                  alpha: 0.35,
                ),
        ),
        boxShadow: isOffline
            ? null
            : [
                BoxShadow(
                  color: _transportColor(
                    device.preferredTransport,
                  ).withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.large)),
        child: InkWell(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.large),
          ),
          onTap: () {
            context.goNamed(
              RouteNames.deviceDetail,
              pathParameters: {'deviceId': device.id},
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.large),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Top row: name + badge ──────────────────────────────────
                Row(
                  children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        device.name,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (device.roomName != null)
                        Text(
                          device.roomName!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                DeviceConnectionBadge(transport: device.preferredTransport),
              ],
            ),

            const SizedBox(height: AppSpacing.medium),
            const Divider(height: 1),
            const SizedBox(height: AppSpacing.medium),

            // ── Bottom row: timer + sensors ────────────────────────────
            BlocBuilder<DeviceTelemetryCubit, DeviceTelemetryState>(
              builder: (context, state) => switch (state) {
                DeviceTelemetryLoaded(:final telemetry) =>
                  _TelemetryRow(telemetry: telemetry),
                DeviceTelemetryError() => _TelemetryError(),
                DeviceTelemetryInitial() => _TelemetryLoading(),
              },
            ),
          ],
        ),
      ),
    ),
  ),
);
}

  Color _transportColor(DeviceTransport transport) {
    return switch (transport) {
      DeviceTransport.cloud => AppColors.cloud,
      DeviceTransport.bluetooth => AppColors.bluetooth,
      DeviceTransport.hotspot => AppColors.hotspot,
      DeviceTransport.wifi => AppColors.homeWifi,
      DeviceTransport.none => AppColors.statusOffline,
    };
  }
}

// ── Telemetry row ─────────────────────────────────────────────────────────────

class _TelemetryRow extends StatelessWidget {
  const _TelemetryRow({required this.telemetry});

  final DeviceTelemetry telemetry;

  @override
  Widget build(BuildContext context) {
    final timer = telemetry.timer;

    return Row(
      children: [
        // Timer state
        Expanded(
          child: _InfoCell(
            icon: Icons.timer_outlined,
            iconColor: _timerStatusColor(timer.status),
            label: _timerLabel(timer),
            sublabel: _timerDuration(timer),
          ),
        ),
        // Temperature
        Expanded(
          child: _InfoCell(
            icon: Icons.thermostat_rounded,
            iconColor: AppColors.cyan,
            label: '${telemetry.temperatureCelsius.toStringAsFixed(1)}°C',
            sublabel: telemetry.isCached ? 'cached' : 'live',
          ),
        ),
        // Humidity
        Expanded(
          child: _InfoCell(
            icon: Icons.water_drop_outlined,
            iconColor: AppColors.premiumBlue,
            label: '${telemetry.humidityPercent.toStringAsFixed(0)}%',
            sublabel: 'humidity',
          ),
        ),
      ],
    );
  }

  String _timerLabel(DeviceTimerState timer) {
    return switch (timer.status) {
      DeviceTimerStatus.running => 'Running',
      DeviceTimerStatus.paused => 'Paused',
      DeviceTimerStatus.completed => 'Done',
      DeviceTimerStatus.idle => 'Idle',
    };
  }

  String _timerDuration(DeviceTimerState timer) {
    if (timer.status == DeviceTimerStatus.idle) return '—';
    final r = timer.remaining;
    final m = r.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = r.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${r.inHours > 0 ? '${r.inHours}:' : ''}$m:$s';
  }

  Color _timerStatusColor(DeviceTimerStatus status) {
    return switch (status) {
      DeviceTimerStatus.running => AppColors.statusRunning,
      DeviceTimerStatus.paused => AppColors.statusPaused,
      DeviceTimerStatus.completed => AppColors.statusOnline,
      DeviceTimerStatus.idle => AppColors.textMuted,
    };
  }
}

class _InfoCell extends StatelessWidget {
  const _InfoCell({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.sublabel,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String sublabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(height: 4),
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          sublabel,
          style: textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _TelemetryLoading extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(
        3,
        (_) => const Expanded(child: SizedBox(height: 40)),
      ),
    );
  }
}

class _TelemetryError extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Text(
      'Could not load data',
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
    );
  }
}
