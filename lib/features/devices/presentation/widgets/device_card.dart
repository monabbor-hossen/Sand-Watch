import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/service_locator.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../domain/entities/device_models.dart';
import '../../domain/repositories/device_repository.dart';
import '../cubit/device_telemetry_cubit.dart';
import 'device_connection_badge.dart';

/// Full device card for the Devices tab.
///
/// Wraps itself in a [BlocProvider<DeviceTelemetryCubit>] keyed to [device.id]
/// so each card owns an independent stream — no cross-device state contamination.
class DeviceCard extends StatelessWidget {
  const DeviceCard({required this.device, super.key});

  final HourglassDevice device;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DeviceTelemetryCubit>(
      key: ValueKey(device.id),
      create: (_) => DeviceTelemetryCubit(
        deviceId: device.id,
        deviceRepository: sl<DeviceRepository>(),
      ),
      child: _DeviceCardBody(device: device),
    );
  }
}

class _DeviceCardBody extends StatelessWidget {
  const _DeviceCardBody({required this.device});

  final HourglassDevice device;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isOffline = device.preferredTransport == DeviceTransport.none;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.glassSurface2,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.large)),
        border: Border.all(
          color: isOffline
              ? AppColors.glassBorder
              : _transportColor(device.preferredTransport).withValues(
                  alpha: 0.3,
                ),
        ),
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
                // ── Header ────────────────────────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _TransportIcon(transport: device.preferredTransport),
                    const SizedBox(width: AppSpacing.medium),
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
                          Text(
                            device.roomName ?? 'No room assigned',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    DeviceConnectionBadge(
                      transport: device.preferredTransport,
                    ),
                  ],
                ),

                const SizedBox(height: AppSpacing.medium),

                // ── Telemetry / offline state ──────────────────────────
                if (isOffline)
                  _OfflineRow(device: device)
                else
                  BlocBuilder<DeviceTelemetryCubit, DeviceTelemetryState>(
                    builder: (context, state) => switch (state) {
                      DeviceTelemetryLoaded(:final telemetry) =>
                        _LiveTelemetryRow(telemetry: telemetry),
                      _ => const _TelemetryPlaceholder(),
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _transportColor(DeviceTransport transport) => switch (transport) {
    DeviceTransport.cloud => AppColors.cloud,
    DeviceTransport.bluetooth => AppColors.bluetooth,
    DeviceTransport.hotspot => AppColors.hotspot,
    DeviceTransport.wifi => AppColors.homeWifi,
    DeviceTransport.none => AppColors.statusOffline,
  };
}

// ── Transport icon ────────────────────────────────────────────────────────────

class _TransportIcon extends StatelessWidget {
  const _TransportIcon({required this.transport});

  final DeviceTransport transport;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (transport) {
      DeviceTransport.cloud => (Icons.cloud_rounded, AppColors.cloud),
      DeviceTransport.bluetooth => (
        Icons.bluetooth_rounded,
        AppColors.bluetooth,
      ),
      DeviceTransport.hotspot => (
          Icons.wifi_tethering_rounded,
          AppColors.hotspot,
        ),
      DeviceTransport.wifi => (
          Icons.wifi_rounded,
          AppColors.homeWifi,
        ),
      DeviceTransport.none => (
          Icons.cloud_off_rounded,
          AppColors.textSecondary,
        ),
    };

    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.medium)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.small),
        child: Icon(icon, size: 20, color: color),
      ),
    );
  }
}

// ── Live telemetry row ────────────────────────────────────────────────────────

class _LiveTelemetryRow extends StatelessWidget {
  const _LiveTelemetryRow({required this.telemetry});

  final DeviceTelemetry telemetry;

  @override
  Widget build(BuildContext context) {
    final t = telemetry.timer;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        _Chip(
          icon: Icons.timer_outlined,
          label: _timerText(t),
          color: _timerColor(t.status),
        ),
        const SizedBox(width: AppSpacing.small),
        _Chip(
          icon: Icons.thermostat_rounded,
          label: '${telemetry.temperatureCelsius.toStringAsFixed(1)}°',
          color: AppColors.cyan,
        ),
        const SizedBox(width: AppSpacing.small),
        _Chip(
          icon: Icons.water_drop_outlined,
          label: '${telemetry.humidityPercent.toStringAsFixed(0)}%',
          color: AppColors.premiumBlue,
        ),
        const Spacer(),
        Text(
          telemetry.orientation,
          style: textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }

  String _timerText(DeviceTimerState t) {
    if (t.status == DeviceTimerStatus.idle) return 'Ready';
    final r = t.remaining;
    final m = r.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = r.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${r.inHours > 0 ? '${r.inHours}:' : ''}$m:$s';
  }

  Color _timerColor(DeviceTimerStatus s) => switch (s) {
    DeviceTimerStatus.running => AppColors.statusRunning,
    DeviceTimerStatus.paused => AppColors.statusPaused,
    DeviceTimerStatus.completed => AppColors.statusOnline,
    DeviceTimerStatus.idle => AppColors.textMuted,
  };
}

// ── Offline row ───────────────────────────────────────────────────────────────

class _OfflineRow extends StatelessWidget {
  const _OfflineRow({required this.device});

  final HourglassDevice device;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final lastSeen = device.lastSeenAt;
    final ago = lastSeen != null ? _ago(lastSeen) : 'Unknown';

    return Row(
      children: [
        const Icon(
          Icons.cloud_off_rounded,
          size: 14,
          color: AppColors.statusOffline,
        ),
        const SizedBox(width: AppSpacing.xs),
        Text(
          'Last seen $ago',
          style: textTheme.bodySmall?.copyWith(
            color: AppColors.statusOffline,
          ),
        ),
      ],
    );
  }

  String _ago(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes} min ago';
    if (diff.inDays < 1) return '${diff.inHours} hr ago';
    return DateFormat.MMMd().format(dt);
  }
}

// ── Small chip ────────────────────────────────────────────────────────────────

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.small)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 11, color: color),
            const SizedBox(width: 3),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Placeholder ───────────────────────────────────────────────────────────────

class _TelemetryPlaceholder extends StatelessWidget {
  const _TelemetryPlaceholder();

  @override
  Widget build(BuildContext context) => const SizedBox(height: 22);
}
