import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/service_locator.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../authentication/presentation/cubit/auth_cubit.dart';
import '../../devices/domain/entities/device_models.dart';
import '../../devices/domain/repositories/device_repository.dart';
import '../domain/entities/group_models.dart';
import '../domain/repositories/group_repository.dart';
import '../presentation/cubit/group_list_cubit.dart';

/// Groups tab — list of device groups with create + real device selection.
class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<GroupListCubit>(
      create: (ctx) => GroupListCubit(
        groupRepository: sl<GroupRepository>(),
        authCubit: ctx.read<AuthCubit>(),
      ),
      child: const _GroupsScreenBody(),
    );
  }
}

class _GroupsScreenBody extends StatelessWidget {
  const _GroupsScreenBody();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.large,
                AppSpacing.xxl,
                AppSpacing.large,
                AppSpacing.large,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Groups',
                      style: textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  _CreateGroupButton(),
                ],
              ),
            ),
          ),

          BlocBuilder<GroupListCubit, GroupListState>(
            builder: (context, state) => switch (state) {
              GroupListLoaded(:final groups) when groups.isEmpty =>
                const SliverFillRemaining(child: _GroupsEmptyState()),
              GroupListLoaded(:final groups) => SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.large,
                ),
                sliver: SliverList.separated(
                  itemCount: groups.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.medium),
                  itemBuilder: (_, i) => _GroupCard(group: groups[i]),
                ),
              ),
              GroupListLoading() || GroupListInitial() =>
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                ),
              GroupListError(:final message) => SliverFillRemaining(
                child: Center(
                  child: Text(
                    message,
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
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.group});

  final DeviceGroup group;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.glassSurface2,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.large)),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.primaryGlow,
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadius.medium),
                ),
              ),
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.small),
                child: Icon(
                  Icons.grid_view_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.medium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.name,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${group.deviceCount} device${group.deviceCount == 1 ? '' : 's'}',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (group.description != null && group.description!.isNotEmpty)
                    Text(
                      group.description!,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 11,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            // Delete button
            IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: AppColors.statusError,
                size: 20,
              ),
              onPressed: () async {
                final repo = sl<GroupRepository>();
                await repo.deleteGroup(groupId: group.id);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateGroupButton extends StatelessWidget {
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
          onTap: () => _showCreateGroupSheet(context),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, size: 18, color: AppColors.primary),
                SizedBox(width: 4),
                Text(
                  'New',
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

  Future<void> _showCreateGroupSheet(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    // Load user's real devices
    final authCubit = context.read<AuthCubit>();
    final userId = authCubit.state is AuthAuthenticated
        ? (authCubit.state as AuthAuthenticated).user.id
        : 'guest_local_user';

    List<HourglassDevice> availableDevices = [];
    try {
      final deviceRepo = sl<DeviceRepository>();
      await for (final devices in deviceRepo.watchDevices(userId).take(1)) {
        availableDevices = devices;
        break;
      }
    } catch (_) {}

    if (!context.mounted) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.large)),
      ),
      builder: (sheetContext) => _CreateGroupSheet(
        nameCtrl: nameCtrl,
        descCtrl: descCtrl,
        availableDevices: availableDevices,
        userId: userId,
      ),
    );
  }
}

class _CreateGroupSheet extends StatefulWidget {
  const _CreateGroupSheet({
    required this.nameCtrl,
    required this.descCtrl,
    required this.availableDevices,
    required this.userId,
  });

  final TextEditingController nameCtrl;
  final TextEditingController descCtrl;
  final List<HourglassDevice> availableDevices;
  final String userId;

  @override
  State<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends State<_CreateGroupSheet> {
  final Set<String> _selectedDeviceIds = {};

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.large,
        AppSpacing.large,
        AppSpacing.large,
        MediaQuery.of(context).viewInsets.bottom + AppSpacing.large,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Create Device Group',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            TextField(
              controller: widget.nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Group Name',
                hintText: 'e.g. Ground Floor Hourglasses',
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            TextField(
              controller: widget.descCtrl,
              decoration: const InputDecoration(
                labelText: 'Description (Optional)',
                hintText: 'e.g. Control all living room devices together',
              ),
            ),

            // Device selection
            if (widget.availableDevices.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.large),
              Text(
                'SELECT DEVICES',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textMuted,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              ...widget.availableDevices.map(
                (device) => CheckboxListTile(
                  value: _selectedDeviceIds.contains(device.id),
                  onChanged: (val) {
                    setState(() {
                      if (val == true) {
                        _selectedDeviceIds.add(device.id);
                      } else {
                        _selectedDeviceIds.remove(device.id);
                      }
                    });
                  },
                  title: Text(
                    device.name,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    device.roomName ?? device.id,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                  activeColor: AppColors.primary,
                  checkColor: Colors.black,
                  tileColor: Colors.transparent,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ] else ...[
              const SizedBox(height: AppSpacing.medium),
              const Text(
                'No devices available. Add devices first.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ],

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
                  final name = widget.nameCtrl.text.trim();
                  final desc = widget.descCtrl.text.trim();
                  if (name.isEmpty) return;

                  final repo = sl<GroupRepository>();
                  await repo.createGroup(
                    userId: widget.userId,
                    name: name,
                    description: desc.isEmpty ? null : desc,
                    deviceIds: _selectedDeviceIds.toList(),
                  );

                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Group created successfully!'),
                        backgroundColor: AppColors.statusOnline,
                      ),
                    );
                  }
                },
                child: const Text(
                  'Create Group',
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

class _GroupsEmptyState extends StatelessWidget {
  const _GroupsEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.grid_view_outlined,
            size: 56,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: AppSpacing.medium),
          Text(
            'No groups yet',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.small),
          Text(
            'Create a group to control multiple\nhourglasses together.',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
