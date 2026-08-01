import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_environment.dart';
import '../../features/automation/presentation/automation_screen.dart';
import '../../features/devices/presentation/device_detail_screen.dart';
import '../../features/devices/presentation/devices_screen.dart';
import '../../features/groups/presentation/groups_screen.dart';
import '../../features/home/presentation/app_shell.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import 'route_names.dart';

// ── Router factory ────────────────────────────────────────────────────────────

GoRouter createAppRouter(AppEnvironment environment) {
  return GoRouter(
    initialLocation: RoutePaths.home,
    debugLogDiagnostics: environment.name == EnvironmentName.development,
    routes: [
      // ── Main shell with 5-tab navigation ──────────────────────────────
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.home,
                name: RouteNames.home,
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.devices,
                name: RouteNames.devices,
                builder: (context, state) => const DevicesScreen(),
                routes: [
                  GoRoute(
                    path: 'device/:deviceId',
                    name: RouteNames.deviceDetail,
                    builder: (context, state) => DeviceDetailScreen(
                      deviceId: state.pathParameters['deviceId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.groups,
                name: RouteNames.groups,
                builder: (context, state) => const GroupsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.automation,
                name: RouteNames.automation,
                builder: (context, state) => const AutomationScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RoutePaths.profile,
                name: RouteNames.profile,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),

      // ── Initialization error ───────────────────────────────────────────
      GoRoute(
        path: RoutePaths.initializationError,
        name: RouteNames.initializationError,
        builder: (context, state) => InitializationErrorScreen(
          message: state.uri.queryParameters['message'],
        ),
      ),
    ],

    // ── Global error fallback ─────────────────────────────────────────────
    errorBuilder: (context, state) =>
        InitializationErrorScreen(message: state.error?.toString()),
  );
}

// ── Initialization error screen ───────────────────────────────────────────────

class InitializationErrorScreen extends StatelessWidget {
  const InitializationErrorScreen({this.message, super.key});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: const Color(0xFF070B14),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Color(0xFFFB7185),
                  size: 52,
                ),
                const SizedBox(height: 16),
                Text(
                  'Smart Hourglass could not start',
                  style: textTheme.headlineSmall?.copyWith(
                    color: Color(0xFFF7F9FC),
                  ),
                  textAlign: TextAlign.center,
                ),
                if (message != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    message!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: Color(0xFF7D899D),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
