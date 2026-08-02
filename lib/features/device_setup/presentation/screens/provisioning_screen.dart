import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/service_locator.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../authentication/presentation/cubit/auth_cubit.dart';
import '../../../devices/domain/repositories/device_repository.dart';
import '../../domain/entities/provisioning_models.dart';
import '../cubit/provisioning_cubit.dart';

class ProvisioningScreen extends StatelessWidget {
  const ProvisioningScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthCubit>().state;
    final userId = authState is AuthAuthenticated ? authState.user.id : 'guest';

    return BlocProvider(
      create: (_) => ProvisioningCubit(sl<DeviceRepository>(), userId),
      child: const _ProvisioningView(),
    );
  }
}

class _ProvisioningView extends StatelessWidget {
  const _ProvisioningView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      body: BlocConsumer<ProvisioningCubit, ProvisioningSession>(
        listener: (context, state) {
          if (state.step == ProvisioningStep.completed) {
            Navigator.of(context).pop(); // Setup complete, return to previous screen
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Device added successfully!'),
                backgroundColor: AppColors.statusOnline,
              ),
            );
          }
        },
        builder: (context, state) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.large),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context, state.step),
                const SizedBox(height: AppSpacing.xxl),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _buildStepContent(context, state),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ProvisioningStep step) {
    final textTheme = Theme.of(context).textTheme;
    String title = '';
    String subtitle = '';

    switch (step) {
      case ProvisioningStep.discovering:
      case ProvisioningStep.connectingLocally:
        title = 'Add Hourglass';
        subtitle = 'Ensure your device is plugged in and nearby.';
        break;
      case ProvisioningStep.configuringWifi:
        title = 'Connect to Wi-Fi';
        subtitle = 'Select your 2.4GHz home network.';
        break;
      case ProvisioningStep.verifyingCloud:
        title = 'Connecting...';
        subtitle = 'Registering your device with the cloud.';
        break;
      case ProvisioningStep.claimingOwnership:
        title = 'Name your Device';
        subtitle = 'Give your new Hourglass a name.';
        break;
      default:
        break;
    }

    return Column(
      children: [
        Text(
          title,
          style: textTheme.headlineMedium?.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.small),
        Text(
          subtitle,
          style: textTheme.bodyLarge?.copyWith(
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildStepContent(BuildContext context, ProvisioningSession state) {
    switch (state.step) {
      case ProvisioningStep.discovering:
      case ProvisioningStep.connectingLocally:
        return _ScanningStep(key: const ValueKey('scanning'), state: state);
      case ProvisioningStep.configuringWifi:
        return _WifiSetupStep(key: const ValueKey('wifi'));
      case ProvisioningStep.verifyingCloud:
        return const _ConnectingStep(key: ValueKey('connecting'));
      case ProvisioningStep.claimingOwnership:
        return _OwnershipStep(key: const ValueKey('ownership'), state: state);
      case ProvisioningStep.completed:
        return const SizedBox.shrink();
      case ProvisioningStep.failed:
        return const Center(child: Text('Setup Failed', style: TextStyle(color: AppColors.statusError)));
    }
  }
}

class _ScanningStep extends StatelessWidget {
  const _ScanningStep({super.key, required this.state});
  final ProvisioningSession state;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const CircularProgressIndicator(color: AppColors.primary),
        const SizedBox(height: AppSpacing.xl),
        Text(
          state.step == ProvisioningStep.discovering
              ? 'Scanning for BLE devices...'
              : 'Found ${state.scannedDeviceName}, connecting...',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
              ),
        ),
      ],
    );
  }
}

class _WifiSetupStep extends StatefulWidget {
  const _WifiSetupStep({super.key});

  @override
  State<_WifiSetupStep> createState() => _WifiSetupStepState();
}

class _WifiSetupStepState extends State<_WifiSetupStep> {
  final _ssidCtrl = TextEditingController(text: 'Home_Network');
  final _passCtrl = TextEditingController();

  @override
  void dispose() {
    _ssidCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _ssidCtrl,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            labelText: 'Wi-Fi Name (SSID)',
            filled: true,
            fillColor: AppColors.backgroundCard,
          ),
        ),
        const SizedBox(height: AppSpacing.large),
        TextField(
          controller: _passCtrl,
          obscureText: true,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            labelText: 'Password',
            filled: true,
            fillColor: AppColors.backgroundCard,
          ),
        ),
        const Spacer(),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.background,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.large),
          ),
          onPressed: () {
            context.read<ProvisioningCubit>().submitWifiCredentials(
                  _ssidCtrl.text,
                  _passCtrl.text,
                );
          },
          child: const Text('Next', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}

class _ConnectingStep extends StatelessWidget {
  const _ConnectingStep({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.cloud_sync_rounded, size: 64, color: AppColors.cloud),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'Connecting Hourglass to Wi-Fi...',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
              ),
        ),
        const SizedBox(height: AppSpacing.large),
        const LinearProgressIndicator(color: AppColors.cloud),
      ],
    );
  }
}

class _OwnershipStep extends StatefulWidget {
  const _OwnershipStep({super.key, required this.state});
  final ProvisioningSession state;

  @override
  State<_OwnershipStep> createState() => _OwnershipStepState();
}

class _OwnershipStepState extends State<_OwnershipStep> {
  final _nameCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.state.errorMessage != null)
          Container(
            padding: const EdgeInsets.all(AppSpacing.medium),
            color: AppColors.statusError.withValues(alpha: 0.1),
            child: Text(
              widget.state.errorMessage!,
              style: const TextStyle(color: AppColors.statusError),
            ),
          ),
        const SizedBox(height: AppSpacing.large),
        TextField(
          controller: _nameCtrl,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            labelText: 'Device Name',
            hintText: 'e.g. Office Hourglass',
            filled: true,
            fillColor: AppColors.backgroundCard,
          ),
        ),
        const Spacer(),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.background,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.large),
          ),
          onPressed: () {
            context.read<ProvisioningCubit>().claimDevice(
                  _nameCtrl.text,
                  null,
                );
          },
          child: const Text('Complete Setup', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: AppSpacing.xxl),
      ],
    );
  }
}
