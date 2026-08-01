import 'package:flutter/widgets.dart';

import '../core/config/app_environment.dart';
import 'app.dart';
import 'router/app_router.dart';
import 'service_locator.dart';

Future<void> bootstrap({AppEnvironment? environment}) async {
  WidgetsFlutterBinding.ensureInitialized();

  // Catch all uncaught errors in the Flutter framework and print them so they
  // appear in the device log even in release mode.
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
  };

  try {
    final resolvedEnvironment = environment ?? AppEnvironment.fromDefines();
    resolvedEnvironment.validate();

    // Register all repository singletons in get_it.
    // In development (default), DEMO_MODE=true so fake repositories are used.
    // Pass --dart-define=DEMO_MODE=false for real backend connections.
    setupServiceLocator(resolvedEnvironment);

    final router = createAppRouter(resolvedEnvironment);

    runApp(SmartHourglassApp(router: router));
  } catch (error, stack) {
    // If setup fails (e.g. missing dart-defines), show an error screen so the
    // developer gets a clear message instead of a stuck splash screen.
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    runApp(
      _BootstrapErrorApp(
        message: error.toString(),
      ),
    );
  }
}

// ── Emergency error widget ────────────────────────────────────────────────────

class _BootstrapErrorApp extends StatelessWidget {
  const _BootstrapErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: const Color(0xFF070B14),
      builder: (_, _) => ColoredBox(
        color: const Color(0xFF070B14),
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                '⚠  Smart Hourglass could not start',
                style: TextStyle(
                  color: Color(0xFFFB7185),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                message,
                style: const TextStyle(
                  color: Color(0xFF7D899D),
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
