import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/service_locator.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../authentication/presentation/cubit/auth_cubit.dart';
import '../domain/entities/device_models.dart';
import '../domain/repositories/device_repository.dart';
import '../presentation/cubit/device_list_cubit.dart';
import 'widgets/device_card.dart';

/// Devices tab — full device list with search, filter, and connection badges.
///
/// Provides its own [DeviceListCubit] at screen level.
class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DeviceListCubit>(
      create: (ctx) => DeviceListCubit(
        deviceRepository: sl<DeviceRepository>(),
        authCubit: ctx.read<AuthCubit>(),
      ),
      child: const _DevicesScreenContent(),
    );
  }
}

class _DevicesScreenContent extends StatefulWidget {
  const _DevicesScreenContent();

  @override
  State<_DevicesScreenContent> createState() => _DevicesScreenContentState();
}

class _DevicesScreenContentState extends State<_DevicesScreenContent> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  DeviceTransport? _filterTransport;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── App bar ──────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.large,
                AppSpacing.xxl,
                AppSpacing.large,
                AppSpacing.medium,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Devices',
                      style: textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  _AddDeviceButton(),
                ],
              ),
            ),
          ),

          // ── Search bar ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.large,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) =>
                    setState(() => _searchQuery = value.toLowerCase()),
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Search devices…',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                ),
              ),
            ),
          ),

          // ── Transport filter chips ─────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.large,
                AppSpacing.medium,
                AppSpacing.large,
                0,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'All',
                      isSelected: _filterTransport == null,
                      onSelected: (_) =>
                          setState(() => _filterTransport = null),
                    ),
                    const SizedBox(width: AppSpacing.small),
                    ...[
                      DeviceTransport.cloud,
                      DeviceTransport.bluetooth,
                      DeviceTransport.hotspot,
                      DeviceTransport.none,
                    ].map(
                      (t) => Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.small),
                        child: _FilterChip(
                          label: _transportLabel(t),
                          isSelected: _filterTransport == t,
                          onSelected: (_) => setState(
                            () => _filterTransport =
                                _filterTransport == t ? null : t,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Device list ───────────────────────────────────────────────
          BlocBuilder<DeviceListCubit, DeviceListState>(
            builder: (context, state) => switch (state) {
              DeviceListLoaded(:final devices) => _buildDeviceList(devices),
              DeviceListLoading() || DeviceListInitial() => SliverList.builder(
                itemCount: 4,
                itemBuilder: (_, _) => const Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.large,
                    AppSpacing.large,
                    AppSpacing.large,
                    0,
                  ),
                  child: _DeviceCardShimmer(),
                ),
              ),
              DeviceListError(:final message) => SliverFillRemaining(
                child: Center(
                  child: Text(
                    'Failed to load devices.\n$message',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
              ),
            },
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxxl)),
        ],
      ),
    );
  }

  Widget _buildDeviceList(List<HourglassDevice> devices) {
    final filtered = devices.where((d) {
      final matchesSearch =
          _searchQuery.isEmpty ||
          d.name.toLowerCase().contains(_searchQuery) ||
          (d.roomName?.toLowerCase().contains(_searchQuery) ?? false);
      final matchesFilter =
          _filterTransport == null ||
          d.preferredTransport == _filterTransport;
      return matchesSearch && matchesFilter;
    }).toList();

    if (filtered.isEmpty) {
      return const SliverFillRemaining(child: _DevicesEmptyState());
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.large,
        AppSpacing.large,
        AppSpacing.large,
        0,
      ),
      sliver: SliverList.separated(
        itemCount: filtered.length,
        separatorBuilder: (_, _) =>
            const SizedBox(height: AppSpacing.medium),
        itemBuilder: (_, i) => DeviceCard(device: filtered[i]),
      ),
    );
  }

  String _transportLabel(DeviceTransport t) => switch (t) {
    DeviceTransport.cloud => 'Cloud',
    DeviceTransport.bluetooth => 'BLE',
    DeviceTransport.hotspot => 'Hotspot',
    DeviceTransport.none => 'Offline',
  };
}

// ── Components ────────────────────────────────────────────────────────────────

class _AddDeviceButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.primaryGlow,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.medium)),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.4)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: const BorderRadius.all(
            Radius.circular(AppRadius.medium),
          ),
          onTap: () => _showAddDeviceSheet(context),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, size: 18, color: AppColors.primary),
                SizedBox(width: 4),
                Text(
                  'Add',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddDeviceSheet(BuildContext context) {
    final nameCtrl = TextEditingController();
    final roomCtrl = TextEditingController();
    final codeCtrl = TextEditingController(text: 'CLAIM-HG-888');

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.large,
          AppSpacing.large,
          AppSpacing.large,
          MediaQuery.of(sheetContext).viewInsets.bottom + AppSpacing.large,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Claim New Hourglass',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            TextField(
              controller: codeCtrl,
              decoration: const InputDecoration(
                labelText: 'Claim Code / Serial',
                hintText: 'e.g. CLAIM-HG-101',
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Device Name',
                hintText: 'e.g. Office Hourglass',
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            TextField(
              controller: roomCtrl,
              decoration: const InputDecoration(
                labelText: 'Room (Optional)',
                hintText: 'e.g. Study Room',
              ),
            ),
            const SizedBox(height: AppSpacing.large),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                  ),
                ),
                onPressed: () async {
                  final code = codeCtrl.text.trim();
                  final name = nameCtrl.text.trim();
                  final room = roomCtrl.text.trim();

                  if (code.isEmpty) return;

                  final repo = sl<DeviceRepository>();
                  final authCubit = context.read<AuthCubit>();
                  final userId = authCubit.state is AuthAuthenticated
                      ? (authCubit.state as AuthAuthenticated).user.id
                      : 'guest_local_user';

                  await repo.addDevice(
                    userId: userId,
                    claimCode: code,
                    name: name.isEmpty ? 'Hourglass $code' : name,
                    roomName: room.isEmpty ? null : room,
                  );

                  if (context.mounted) {
                    Navigator.pop(sheetContext);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Device added successfully!'),
                        backgroundColor: AppColors.statusOnline,
                      ),
                    );
                  }
                },
                child: const Text(
                  'Claim Device',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;
  final bool isSelected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: onSelected,
      selectedColor: AppColors.primaryGlow,
      checkmarkColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 12,
      ),
    );
  }
}

class _DevicesEmptyState extends StatelessWidget {
  const _DevicesEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 48,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: AppSpacing.medium),
          Text(
            'No devices match your search.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _DeviceCardShimmer extends StatelessWidget {
  const _DeviceCardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 130,
      decoration: BoxDecoration(
        color: AppColors.glassSurface1,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.large)),
      ),
    );
  }
}
