import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../features/devices/domain/entities/device_models.dart';
import '../../../features/devices/presentation/providers/device_providers.dart';
import 'widgets/device_summary_card.dart';
import 'widgets/offline_banner.dart';

/// Main home tab — greeting, device summary, and scrollable device cards.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final devicesAsync = ref.watch(deviceListProvider);
    final textTheme = Theme.of(context).textTheme;
    final now = TimeOfDay.now();
    final greeting = _greeting(now.hour);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── Header ──────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.large,
                AppSpacing.xxl,
                AppSpacing.large,
                AppSpacing.large,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greeting,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Smart Hourglass',
                    style: textTheme.headlineLarge?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Offline banner ───────────────────────────────────────────────
          devicesAsync.when(
            data: (devices) {
              final offlineDevices = devices
                  .where((d) => d.preferredTransport == DeviceTransport.none)
                  .toList();
              if (offlineDevices.isEmpty) {
                return const SliverToBoxAdapter(child: SizedBox.shrink());
              }
              return SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.large,
                  ),
                  child: OfflineBanner(offlineCount: offlineDevices.length),
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
            error: (_, _) => const SliverToBoxAdapter(child: SizedBox.shrink()),
          ),

          // ── Quick stats bar ──────────────────────────────────────────────
          devicesAsync.when(
            data: (devices) => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.large,
                  AppSpacing.large,
                  AppSpacing.large,
                  AppSpacing.small,
                ),
                child: _QuickStatsBar(devices: devices),
              ),
            ),
            loading: () => const SliverToBoxAdapter(child: _StatsShimmer()),
            error: (_, _) => const SliverToBoxAdapter(child: SizedBox.shrink()),
          ),

          // ── Section label ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.large,
                AppSpacing.large,
                AppSpacing.large,
                AppSpacing.small,
              ),
              child: Text(
                'YOUR DEVICES',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textMuted,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

          // ── Device cards ─────────────────────────────────────────────────
          devicesAsync.when(
            data: (devices) {
              if (devices.isEmpty) {
                return const SliverToBoxAdapter(child: _EmptyDeviceState());
              }
              return SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.large,
                ),
                sliver: SliverList.separated(
                  itemCount: devices.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.medium),
                  itemBuilder: (context, index) =>
                      DeviceSummaryCard(device: devices[index]),
                ),
              );
            },
            loading: () => SliverList.builder(
              itemCount: 3,
              itemBuilder: (_, _) => const Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.large,
                  0,
                  AppSpacing.large,
                  AppSpacing.medium,
                ),
                child: _CardShimmer(),
              ),
            ),
            error: (error, _) => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.large),
                child: _ErrorCard(message: error.toString()),
              ),
            ),
          ),

          // ── Bottom padding for navigation bar ────────────────────────────
          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxxl)),
        ],
      ),
    );
  }

  String _greeting(int hour) {
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

// ── Quick stats bar ───────────────────────────────────────────────────────────

class _QuickStatsBar extends StatelessWidget {
  const _QuickStatsBar({required this.devices});

  final List<HourglassDevice> devices;

  @override
  Widget build(BuildContext context) {
    final total = devices.length;
    final online = devices
        .where((d) => d.preferredTransport != DeviceTransport.none)
        .length;
    final offline = total - online;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.glassSurface1,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.large)),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.large,
          vertical: AppSpacing.medium,
        ),
        child: Row(
          children: [
            _StatItem(
              value: '$total',
              label: 'Total',
              color: AppColors.textSecondary,
            ),
            _StatDivider(),
            _StatItem(
              value: '$online',
              label: 'Online',
              color: AppColors.statusOnline,
            ),
            _StatDivider(),
            _StatItem(
              value: '$offline',
              label: 'Offline',
              color: AppColors.statusOffline,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _StatDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 32, color: AppColors.glassBorder);
  }
}

// ── Empty state ──────────────────────────────────────────────────────────────

class _EmptyDeviceState extends StatelessWidget {
  const _EmptyDeviceState();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          const Icon(
            Icons.hourglass_empty_rounded,
            size: 56,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: AppSpacing.medium),
          Text(
            'No devices yet',
            style: textTheme.titleMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          Text(
            'Tap + to add your first Smart Hourglass.',
            style: textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Error card ───────────────────────────────────────────────────────────────

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.glassSurface1,
        border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.large)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.statusError,
            ),
            const SizedBox(width: AppSpacing.medium),
            Expanded(
              child: Text(
                message,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shimmer placeholders ──────────────────────────────────────────────────────

class _StatsShimmer extends StatelessWidget {
  const _StatsShimmer();

  @override
  Widget build(BuildContext context) =>
      _ShimmerBox(height: 64, borderRadius: AppRadius.large);
}

class _CardShimmer extends StatelessWidget {
  const _CardShimmer();

  @override
  Widget build(BuildContext context) =>
      _ShimmerBox(height: 120, borderRadius: AppRadius.large);
}

class _ShimmerBox extends StatelessWidget {
  const _ShimmerBox({required this.height, required this.borderRadius});

  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.glassSurface1,
        borderRadius: BorderRadius.all(Radius.circular(borderRadius)),
      ),
    );
  }
}
