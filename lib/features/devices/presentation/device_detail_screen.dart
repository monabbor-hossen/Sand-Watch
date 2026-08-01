import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/service_locator.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../infrastructure/transport/connection_manager/device_connection_manager.dart';
import '../../device_control/domain/entities/device_command.dart';
import '../domain/entities/device_models.dart';
import '../domain/repositories/device_repository.dart';
import 'cubit/device_detail_cubit.dart';

// ── Public entry-point ────────────────────────────────────────────────────────

/// Device Detail Screen — live telemetry, timer controls, visual settings.
///
/// Provides its own [DeviceDetailCubit] keyed on [deviceId].
class DeviceDetailScreen extends StatelessWidget {
  const DeviceDetailScreen({required this.deviceId, super.key});

  final String deviceId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DeviceDetailCubit>(
      key: ValueKey(deviceId),
      create: (_) => DeviceDetailCubit(
        deviceId: deviceId,
        deviceRepository: sl<DeviceRepository>(),
        connectionManager: sl<DeviceConnectionManager>(),
      ),
      child: const _DeviceDetailBody(),
    );
  }
}

// ── Body ──────────────────────────────────────────────────────────────────────

class _DeviceDetailBody extends StatelessWidget {
  const _DeviceDetailBody();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DeviceDetailCubit, DeviceDetailState>(
      builder: (context, state) {
        return switch (state) {
          DeviceDetailLoading() => _buildLoading(),
          DeviceDetailError(:final message) => _buildError(context, message),
          DeviceDetailLoaded() => _buildLoaded(context, state),
          DeviceDetailInitial() => _buildLoading(),
        };
      },
    );
  }

  Widget _buildLoading() {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );
  }

  Widget _buildError(BuildContext context, String message) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        leading: const BackButton(color: AppColors.textPrimary),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.large),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.statusError,
                size: 52,
              ),
              const SizedBox(height: AppSpacing.medium),
              Text(
                'Could not load device',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textMuted,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoaded(BuildContext context, DeviceDetailLoaded state) {
    return Scaffold(
      backgroundColor: AppColors.background,
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(context, state.device),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // Top safe-area buffer
          const SliverToBoxAdapter(child: SizedBox(height: 100)),

          // ── Timer Hero ─────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: _TimerRingHero(state: state),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.large)),

          // ── Timer control buttons ──────────────────────────────────────
          SliverToBoxAdapter(
            child: _TimerControls(state: state),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.large)),

          // ── Sensor readings ────────────────────────────────────────────
          SliverToBoxAdapter(
            child: _SensorRow(telemetry: state.telemetry),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.large)),

          // ── Visual settings ────────────────────────────────────────────
          SliverToBoxAdapter(
            child: _VisualSettings(state: state),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.large)),

          // ── Device info panel ──────────────────────────────────────────
          SliverToBoxAdapter(
            child: _DeviceInfoPanel(device: state.device),
          ),

          // Bottom safe-area
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxxl)),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    HourglassDevice device,
  ) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      leading: GestureDetector(
        onTap: () => Navigator.of(context).pop(),
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            device.name,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (device.roomName != null)
            Text(
              device.roomName!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
              ),
            ),
        ],
      ),
      actions: [
        // Connection status dot
        Container(
          margin: const EdgeInsets.only(right: AppSpacing.medium),
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: device.preferredTransport == DeviceTransport.none
                ? AppColors.statusOffline
                : AppColors.statusOnline,
            boxShadow: [
              if (device.preferredTransport != DeviceTransport.none)
                BoxShadow(
                  color: AppColors.statusOnline.withValues(alpha: 0.5),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Timer Ring Hero ───────────────────────────────────────────────────────────

class _TimerRingHero extends StatelessWidget {
  const _TimerRingHero({required this.state});

  final DeviceDetailLoaded state;

  @override
  Widget build(BuildContext context) {
    final timer = state.telemetry.timer;
    final progress = _timerProgress(timer);
    final color = _timerColor(timer.status);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
      child: Center(
        child: SizedBox(
          width: 240,
          height: 240,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outer glow ring
              CustomPaint(
                size: const Size(240, 240),
                painter: _RingPainter(
                  progress: progress,
                  trackColor: AppColors.glassSurface2,
                  fillColor: color,
                  glowColor: color.withValues(alpha: 0.4),
                  strokeWidth: 12,
                ),
              ),

              // Centre content
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatDuration(timer.remaining),
                    style: Theme.of(context).textTheme.displayMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1,
                      fontFeatures: [const FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 4),
                  _TimerStatusChip(status: timer.status),
                  if (state.isCommandPending) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: color,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _timerProgress(DeviceTimerState timer) {
    if (timer.configuredDuration.inSeconds == 0) return 0;
    return 1 -
        (timer.remaining.inSeconds / timer.configuredDuration.inSeconds)
            .clamp(0.0, 1.0);
  }

  Color _timerColor(DeviceTimerStatus status) => switch (status) {
    DeviceTimerStatus.running => AppColors.statusRunning,
    DeviceTimerStatus.paused => AppColors.statusPaused,
    DeviceTimerStatus.completed => AppColors.statusOnline,
    DeviceTimerStatus.idle => AppColors.textMuted,
  };

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
}

class _TimerStatusChip extends StatelessWidget {
  const _TimerStatusChip({required this.status});

  final DeviceTimerStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      DeviceTimerStatus.running => ('RUNNING', AppColors.statusRunning),
      DeviceTimerStatus.paused => ('PAUSED', AppColors.statusPaused),
      DeviceTimerStatus.completed => ('DONE', AppColors.statusOnline),
      DeviceTimerStatus.idle => ('IDLE', AppColors.textMuted),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}

// ── Timer Controls ────────────────────────────────────────────────────────────

class _TimerControls extends StatelessWidget {
  const _TimerControls({required this.state});

  final DeviceDetailLoaded state;

  @override
  Widget build(BuildContext context) {
    final status = state.telemetry.timer.status;
    final cubit = context.read<DeviceDetailCubit>();
    final busy = state.isCommandPending;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
      child: Row(
        children: [
          // ── Reset ──────────────────────────────────────────────────────
          _ControlButton(
            icon: Icons.refresh_rounded,
            label: 'Reset',
            color: AppColors.textMuted,
            onTap: busy
                ? null
                : () => cubit.sendCommand(const ResetTimerCommand()),
          ),

          const SizedBox(width: AppSpacing.small),

          // ── Play / Pause (primary) ─────────────────────────────────────
          Expanded(
            child: _PrimaryActionButton(
              status: status,
              busy: busy,
              onTap: () {
                if (status == DeviceTimerStatus.running) {
                  cubit.sendCommand(const PauseTimerCommand());
                } else if (status == DeviceTimerStatus.paused) {
                  cubit.sendCommand(const ResumeTimerCommand());
                } else {
                  cubit.sendCommand(const StartTimerCommand());
                }
              },
            ),
          ),

          const SizedBox(width: AppSpacing.small),

          // ── Add +5 min ─────────────────────────────────────────────────
          _ControlButton(
            icon: Icons.add_circle_outline_rounded,
            label: '+5 min',
            color: AppColors.primary,
            onTap: busy
                ? null
                : () => cubit.sendCommand(
                    const AddTimeCommand(
                      additionalDuration: Duration(minutes: 5),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PrimaryActionButton extends StatelessWidget {
  const _PrimaryActionButton({
    required this.status,
    required this.busy,
    required this.onTap,
  });

  final DeviceTimerStatus status;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (status) {
      DeviceTimerStatus.running => (
        Icons.pause_rounded,
        AppColors.statusPaused,
      ),
      DeviceTimerStatus.paused => (
        Icons.play_arrow_rounded,
        AppColors.statusRunning,
      ),
      _ => (Icons.play_arrow_rounded, AppColors.statusRunning),
    };

    return GestureDetector(
      onTap: busy ? null : onTap,
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color, color.withValues(alpha: 0.6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppRadius.large),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: busy
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Icon(icon, color: Colors.white, size: 28),
        ),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.4 : 1.0,
        child: Container(
          width: 72,
          height: 56,
          decoration: BoxDecoration(
            color: AppColors.glassSurface2,
            borderRadius: BorderRadius.circular(AppRadius.large),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Sensor Row ────────────────────────────────────────────────────────────────

class _SensorRow extends StatelessWidget {
  const _SensorRow({required this.telemetry});

  final DeviceTelemetry telemetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
      child: Row(
        children: [
          Expanded(
            child: _SensorCard(
              icon: Icons.thermostat_rounded,
              label: 'Temperature',
              value: '${telemetry.temperatureCelsius.toStringAsFixed(1)}°C',
              color: AppColors.statusError,
            ),
          ),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: _SensorCard(
              icon: Icons.water_drop_rounded,
              label: 'Humidity',
              value: '${telemetry.humidityPercent.toStringAsFixed(0)}%',
              color: AppColors.cyan,
            ),
          ),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: _SensorCard(
              icon: Icons.wifi_rounded,
              label: 'Signal',
              value: '${telemetry.signalStrength} dBm',
              color: _signalColor(telemetry.signalStrength),
            ),
          ),
        ],
      ),
    );
  }

  Color _signalColor(int dbm) {
    if (dbm >= -60) return AppColors.statusOnline;
    if (dbm >= -75) return AppColors.statusPaused;
    return AppColors.statusError;
  }
}

class _SensorCard extends StatelessWidget {
  const _SensorCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.medium),
      decoration: BoxDecoration(
        color: AppColors.glassSurface1,
        borderRadius: BorderRadius.circular(AppRadius.large),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Visual Settings ───────────────────────────────────────────────────────────

class _VisualSettings extends StatefulWidget {
  const _VisualSettings({required this.state});

  final DeviceDetailLoaded state;

  @override
  State<_VisualSettings> createState() => _VisualSettingsState();
}

class _VisualSettingsState extends State<_VisualSettings> {
  // Local slider state — committed to device on drag-end only.
  late double _brightness;

  @override
  void initState() {
    super.initState();
    _brightness = 128; // default mid-point until real value arrives
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DeviceDetailCubit>();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.large),
        decoration: BoxDecoration(
          color: AppColors.glassSurface1,
          borderRadius: BorderRadius.circular(AppRadius.large),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Visual Settings',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),

            const SizedBox(height: AppSpacing.medium),

            // ── Brightness slider ────────────────────────────────────────
            Row(
              children: [
                const Icon(
                  Icons.brightness_4_rounded,
                  color: AppColors.textMuted,
                  size: 18,
                ),
                const SizedBox(width: AppSpacing.small),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 8,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 18,
                      ),
                      activeTrackColor: AppColors.primary,
                      inactiveTrackColor: AppColors.glassSurface2,
                      thumbColor: AppColors.primary,
                      overlayColor: AppColors.primaryGlow,
                    ),
                    child: Slider(
                      value: _brightness,
                      min: 0,
                      max: 255,
                      onChanged: (v) => setState(() => _brightness = v),
                      onChangeEnd: (v) {
                        cubit.sendCommand(
                          SetBrightnessCommand(brightness: v.round()),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.small),
                const Icon(
                  Icons.brightness_7_rounded,
                  color: AppColors.primary,
                  size: 18,
                ),
              ],
            ),

            const SizedBox(height: AppSpacing.medium),

            // ── Quick action row ─────────────────────────────────────────
            Row(
              children: [
                _QuickActionChip(
                  icon: Icons.volume_up_rounded,
                  label: 'Test Sound',
                  onTap: () =>
                      cubit.sendCommand(const PreviewAlarmCommand()),
                ),
                const SizedBox(width: AppSpacing.small),
                _QuickActionChip(
                  icon: Icons.lightbulb_outline_rounded,
                  label: 'Test LEDs',
                  onTap: () => cubit.sendCommand(const TestLedsCommand()),
                ),
                const SizedBox(width: AppSpacing.small),
                _QuickActionChip(
                  icon: Icons.restart_alt_rounded,
                  label: 'Restart',
                  onTap: () => _confirmRestart(context, cubit),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmRestart(
    BuildContext context,
    DeviceDetailCubit cubit,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.backgroundElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.large),
          side: const BorderSide(color: AppColors.glassBorder),
        ),
        title: const Text(
          'Restart device?',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: const Text(
          'The device will disconnect briefly during restart.',
          style: TextStyle(color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Restart',
              style: TextStyle(color: AppColors.statusError),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      cubit.sendCommand(const RestartCommand());
    }
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
          decoration: BoxDecoration(
            color: AppColors.glassSurface2,
            borderRadius: BorderRadius.circular(AppRadius.medium),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Column(
            children: [
              Icon(icon, color: AppColors.textSecondary, size: 18),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Device Info Panel ─────────────────────────────────────────────────────────

class _DeviceInfoPanel extends StatelessWidget {
  const _DeviceInfoPanel({required this.device});

  final HourglassDevice device;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.large),
        decoration: BoxDecoration(
          color: AppColors.glassSurface1,
          borderRadius: BorderRadius.circular(AppRadius.large),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Device Info',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            _InfoRow(label: 'Serial', value: device.serialNumber),
            _InfoRow(label: 'Model', value: device.model),
            _InfoRow(label: 'Firmware', value: device.firmwareVersion),
            _InfoRow(label: 'Hardware', value: device.hardwareRevision),
            _InfoRow(
              label: 'Transport',
              value: device.preferredTransport.name.toUpperCase(),
            ),
            if (device.lastSeenAt != null)
              _InfoRow(
                label: 'Last seen',
                value: _relativeTime(device.lastSeenAt!),
              ),
          ],
        ),
      ),
    );
  }

  String _relativeTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Timer ring painter ────────────────────────────────────────────────────────

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.trackColor,
    required this.fillColor,
    required this.glowColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color fillColor;
  final Color glowColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    const startAngle = -math.pi / 2; // 12 o'clock
    final sweepAngle = 2 * math.pi * progress;

    // Track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress <= 0) return;

    // Glow pass
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..color = glowColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth + 8
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Fill arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.fillColor != fillColor;
}
