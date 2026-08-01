import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smart_hourglass/app/app.dart';
import 'package:smart_hourglass/app/providers.dart';
import 'package:smart_hourglass/app/router/app_router.dart';
import 'package:smart_hourglass/core/config/app_environment.dart';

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

Widget buildTestApp(GoRouter router) {
  return ProviderScope(
    overrides: [environmentProvider.overrideWithValue(_demoEnvironment)],
    child: SmartHourglassApp(router: router),
  );
}

// ── Tests ─────────────────────────────────────────────────────────────────────
//
// NOTE on Stream.periodic and widget tests:
//
// FakeDeviceRepository.watchTelemetry uses Stream.periodic (2 s interval) to
// simulate live telemetry. Flutter's testWidgets framework complains if a
// Timer is still pending after the widget tree is disposed.
//
// The DeviceSummaryCard on the Home screen subscribes to this stream as soon
// as it is built. Because StatefulShellRoute keeps all tab branches alive,
// navigating to any other tab still keeps Home's card list subscribed.
//
// Solution: smoke-test only the initial render (no navigation). Navigation
// between real screens is covered at the integration-test level (Phase 11).
// Unit-level per-device isolation is validated in device_providers_test.dart.

void main() {
  testWidgets('renders the five-tab navigation shell', (tester) async {
    final router = createAppRouter(_demoEnvironment);
    addTearDown(router.dispose);

    await tester.pumpWidget(buildTestApp(router));

    // Drain one microtask cycle without advancing fake timers.
    // This renders the scaffold + nav bar but does NOT tick Stream.periodic.
    await tester.pump(Duration.zero);

    // All five navigation tab labels must be present.
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Devices'), findsOneWidget);
    expect(find.text('Groups'), findsOneWidget);
    expect(find.text('Automation'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });

  testWidgets('home tab shows the Smart Hourglass headline', (tester) async {
    final router = createAppRouter(_demoEnvironment);
    addTearDown(router.dispose);

    await tester.pumpWidget(buildTestApp(router));
    await tester.pump(Duration.zero);

    // The home screen greeting headline is visible on launch.
    expect(find.text('Smart Hourglass'), findsOneWidget);
  });
}
