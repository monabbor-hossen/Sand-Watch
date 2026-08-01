import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/service_locator.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../authentication/presentation/cubit/auth_cubit.dart';
import '../domain/entities/group_models.dart';
import '../domain/repositories/group_repository.dart';
import '../presentation/cubit/group_list_cubit.dart';

/// Groups tab — list of device groups with create placeholder.
///
/// Provides its own [GroupListCubit] at screen level.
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
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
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
          onTap: () {
            // TODO(Phase 7): open create group sheet
          },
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
