import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/service_locator.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../authentication/domain/entities/app_user.dart';
import '../../authentication/domain/repositories/auth_repository.dart';
import '../../authentication/presentation/cubit/auth_cubit.dart';
import '../../devices/domain/repositories/device_repository.dart';
import '../../devices/presentation/cubit/device_list_cubit.dart';

/// Profile tab — account info, device summary, and settings stubs.
///
/// Provides its own [DeviceListCubit] for the device count stat.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DeviceListCubit>(
      create: (ctx) => DeviceListCubit(
        deviceRepository: sl<DeviceRepository>(),
        authCubit: ctx.read<AuthCubit>(),
      ),
      child: const _ProfileScreenBody(),
    );
  }
}

class _ProfileScreenBody extends StatelessWidget {
  const _ProfileScreenBody();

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
              child: Text(
                'Profile',
                style: textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ),

          // ── User card ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.large,
              ),
              child: BlocBuilder<AuthCubit, AuthState>(
                builder: (context, state) => switch (state) {
                  AuthAuthenticated(:final user) => _UserCard(user: user),
                  AuthInitial() => const _UserCardShimmer(),
                  _ => const _SignedOutCard(),
                },
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.large)),

          // ── Device count ─────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.large,
              ),
              child: BlocBuilder<DeviceListCubit, DeviceListState>(
                builder: (context, state) => switch (state) {
                  DeviceListLoaded(:final devices) => _StatRow(
                    label: 'My Devices',
                    value: '${devices.length}',
                  ),
                  _ => const SizedBox.shrink(),
                },
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.large)),

          // ── Settings list ─────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
            sliver: SliverList.list(
              children: [
                _SettingsSection(
                  title: 'PREFERENCES',
                  items: [
                    _SettingsRow(
                      icon: Icons.notifications_outlined,
                      label: 'Notifications',
                      onTap: () {/* TODO Phase 8 */},
                    ),
                    _SettingsRow(
                      icon: Icons.security_rounded,
                      label: 'Security',
                      onTap: () {/* TODO */},
                    ),
                    _SettingsRow(
                      icon: Icons.privacy_tip_outlined,
                      label: 'Privacy',
                      onTap: () {/* TODO */},
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.medium),
                _SettingsSection(
                  title: 'SUPPORT',
                  items: [
                    _SettingsRow(
                      icon: Icons.help_outline_rounded,
                      label: 'Help & Support',
                      onTap: () {/* TODO */},
                    ),
                    _SettingsRow(
                      icon: Icons.info_outline_rounded,
                      label: 'About Smart Hourglass',
                      onTap: () {/* TODO */},
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.medium),
                _SettingsSection(
                  title: 'ACCOUNT',
                  items: [
                    _SettingsRow(
                      icon: Icons.logout_rounded,
                      label: 'Sign Out',
                      labelColor: AppColors.statusError,
                      onTap: () => sl<AuthRepository>().signOut(),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxxl)),
        ],
      ),
    );
  }
}

// ── User card ─────────────────────────────────────────────────────────────────

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.glassSurface2,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.xl)),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.primaryGlow,
              child: Text(
                user.displayName.isNotEmpty
                    ? user.displayName[0].toUpperCase()
                    : '?',
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.medium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.displayName,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    user.email,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (user.isEmailVerified) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          size: 12,
                          color: AppColors.statusOnline,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Verified',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.statusOnline,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignedOutCard extends StatelessWidget {
  const _SignedOutCard();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.glassSurface1,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.xl)),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: const Padding(
        padding: EdgeInsets.all(AppSpacing.large),
        child: Text(
          'Not signed in',
          style: TextStyle(color: AppColors.textMuted),
        ),
      ),
    );
  }
}

class _UserCardShimmer extends StatelessWidget {
  const _UserCardShimmer();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: AppColors.glassSurface1,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.xl)),
      ),
    );
  }
}

// ── Stats row ─────────────────────────────────────────────────────────────────

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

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
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            Text(
              value,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Settings section / row ────────────────────────────────────────────────────

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.items});

  final String title;
  final List<Widget> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.small,
            bottom: AppSpacing.small,
          ),
          child: Text(
            title,
            style: textTheme.labelSmall?.copyWith(
              color: AppColors.textMuted,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.glassSurface1,
            borderRadius: const BorderRadius.all(
              Radius.circular(AppRadius.large),
            ),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Column(
            children: List.generate(items.length, (i) {
              return Column(
                children: [
                  items[i],
                  if (i < items.length - 1) const Divider(height: 1, indent: 52),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.labelColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.large)),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.large,
            vertical: AppSpacing.medium,
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: labelColor ?? AppColors.textMuted),
              const SizedBox(width: AppSpacing.medium),
              Expanded(
                child: Text(
                  label,
                  style: textTheme.bodyMedium?.copyWith(
                    color: labelColor ?? AppColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
