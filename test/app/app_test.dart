import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_hourglass/app/app.dart';
import 'package:smart_hourglass/app/router/app_router.dart';
import 'package:smart_hourglass/core/config/app_environment.dart';

void main() {
  testWidgets('renders the five-destination application shell', (tester) async {
    const environment = AppEnvironment(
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
    final router = createAppRouter(environment);
    addTearDown(router.dispose);

    await tester.pumpWidget(SmartHourglassApp(router: router));
    await tester.pumpAndSettle();

    expect(find.text('Commercial foundation ready'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Devices'), findsOneWidget);
    expect(find.text('Groups'), findsOneWidget);
    expect(find.text('Automation'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
  });
}
