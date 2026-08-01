import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_hourglass/app/app.dart';
import 'package:smart_hourglass/app/router/app_router.dart';
import 'package:smart_hourglass/app/service_locator.dart';
import 'package:smart_hourglass/core/config/app_environment.dart';
import 'package:smart_hourglass/features/authentication/presentation/cubit/auth_cubit.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

const _demoEnvironment = AppEnvironment(
  name: EnvironmentName.development,
  backendType: BackendType.firebase,
  demoMode: true,
  useFirebaseEmulators: false,
  apiBaseUrl: '',
  mqttHost: '',
  mqttTlsPort: 8883,
  mqttWebSocketUrl: '',
  featureFlags: {},
);

void _setupTestServiceLocator() {
  if (!GetIt.instance.isRegistered<AppEnvironment>()) {
    setupServiceLocator(_demoEnvironment);
  }
}

Widget buildTestApp(GoRouter router) {
  _setupTestServiceLocator();
  return SmartHourglassApp(router: router);
}

// ── Tests ─────────────────────────────────────────────────────────────────────
//
// NOTE on Stream.periodic and widget tests:
//
// FakeDeviceRepository.watchTelemetry uses Stream.periodic (2 s interval).
// Flutter's testWidgets framework treats any pending Timer as a test failure.
//
// With the new BLoC architecture, DeviceListCubit and DeviceTelemetryCubit are
// provided at SCREEN level (not root). This means they are only created when
// a screen is navigated to and built. The smoke tests below only test the
// nav-shell and root AuthCubit, which have no periodic timers.
//
// Rendering the home screen body (which builds DeviceSummaryCards) would start
// Stream.periodic — avoid that in widget tests. Full screen rendering is
// covered at the integration-test level (Phase 11).

void main() {
  setUp(_setupTestServiceLocator);

  tearDown(() async {
    await GetIt.instance.reset();
  });

  testWidgets('renders the five-tab navigation shell', (tester) async {
    final router = createAppRouter(_demoEnvironment);
    addTearDown(router.dispose);

    await tester.pumpWidget(buildTestApp(router));

    // Drain one microtask cycle without advancing fake timers.
    await tester.pump(Duration.zero);

    // All five navigation tab labels must be present.
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Devices'), findsOneWidget);
    expect(find.text('Groups'), findsOneWidget);
    expect(find.text('Automation'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('AuthCubit is provided at the root', (tester) async {
    final router = createAppRouter(_demoEnvironment);
    addTearDown(router.dispose);

    await tester.pumpWidget(buildTestApp(router));
    await tester.pump(Duration.zero);

    // BlocProvider<AuthCubit> is inside SmartHourglassApp.build().
    // Scaffold is rendered by AppShell and is a reliable descendant of the
    // BlocProvider — BlocProvider.of traverses up the element tree.
    final element = tester.element(find.byType(Scaffold).first);
    expect(
      () => BlocProvider.of<AuthCubit>(element, listen: false),
      returnsNormally,
    );
  });
}
