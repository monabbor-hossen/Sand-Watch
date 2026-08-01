import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/service_locator.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_radius.dart';
import '../../../app/theme/app_spacing.dart';
import '../../authentication/presentation/cubit/auth_cubit.dart';
import '../domain/entities/automation_models.dart';
import '../domain/repositories/automation_repository.dart';
import '../presentation/cubit/automation_list_cubit.dart';

/// Automation tab — lists existing automations with enable/disable toggle.
///
/// Provides its own [AutomationListCubit] at screen level.
class AutomationScreen extends StatelessWidget {
  const AutomationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AutomationListCubit>(
      create: (ctx) => AutomationListCubit(
        automationRepository: sl<AutomationRepository>(),
        authCubit: ctx.read<AuthCubit>(),
      ),
      child: const _AutomationScreenBody(),
    );
  }
}

class _AutomationScreenBody extends StatelessWidget {
  const _AutomationScreenBody();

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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Automation',
                          style: textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.5,
                          ),
                        ),
                        Text(
                          'Schedule actions for your devices',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _NewAutomationButton(),
                ],
              ),
            ),
          ),

          BlocBuilder<AutomationListCubit, AutomationListState>(
            builder: (context, state) => switch (state) {
              AutomationListLoaded(:final automations)
                  when automations.isEmpty =>
                const SliverFillRemaining(child: _AutomationEmptyState()),
              AutomationListLoaded(:final automations) => SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.large,
                ),
                sliver: SliverList.separated(
                  itemCount: automations.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.medium),
                  itemBuilder: (_, i) =>
                      _AutomationCard(automation: automations[i]),
                ),
              ),
              AutomationListLoading() || AutomationListInitial() =>
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator()),
                ),
              AutomationListError(:final message) => SliverFillRemaining(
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

class _AutomationCard extends StatelessWidget {
  const _AutomationCard({required this.automation});

  final AutomationRule automation;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final triggerLabel = _triggerLabel(automation.trigger);
    final actionsLabel =
        '${automation.actions.length} action${automation.actions.length == 1 ? '' : 's'}';

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.glassSurface2,
        borderRadius: const BorderRadius.all(Radius.circular(AppRadius.large)),
        border: Border.all(
          color: automation.isEnabled
              ? AppColors.primary.withValues(alpha: 0.25)
              : AppColors.glassBorder,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: automation.isEnabled
                    ? AppColors.primaryGlow
                    : AppColors.glassSurface1,
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadius.medium),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.small),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  size: 20,
                  color: automation.isEnabled
                      ? AppColors.primary
                      : AppColors.textMuted,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.medium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    automation.name,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '$triggerLabel · $actionsLabel',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  if (automation.requiresCloud)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.cloud_outlined,
                            size: 11,
                            color: AppColors.cloud,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'Requires cloud',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.cloud,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Switch(
              value: automation.isEnabled,
              onChanged: (_) {
                // TODO(Phase 8): toggle via AutomationListCubit
              },
            ),
          ],
        ),
      ),
    );
  }

  String _triggerLabel(AutomationTrigger trigger) {
    return switch (trigger) {
      ScheduleTrigger(:final time, :final weekdays) =>
        weekdays == null
            ? 'Daily ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'
            : 'Weekdays ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
      TimerCompletedTrigger() => 'On timer complete',
      DeviceOnlineTrigger() => 'When device online',
      DeviceOfflineTrigger() => 'When device offline',
      TemperatureThresholdTrigger(:final thresholdCelsius, :final above) =>
        '${above ? 'Above' : 'Below'} ${thresholdCelsius.toStringAsFixed(0)}°C',
    };
  }
}

class _NewAutomationButton extends StatelessWidget {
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
            // TODO(Phase 8): open create automation sheet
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

class _AutomationEmptyState extends StatelessWidget {
  const _AutomationEmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            size: 56,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: AppSpacing.medium),
          Text(
            'No automations',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.small),
          Text(
            'Create an automation to schedule\nactions for your devices.',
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
