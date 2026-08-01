import 'package:flutter/widgets.dart';

import '../core/config/app_environment.dart';
import 'app.dart';
import 'router/app_router.dart';
import 'service_locator.dart';

Future<void> bootstrap({AppEnvironment? environment}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final resolvedEnvironment = environment ?? AppEnvironment.fromDefines();
  resolvedEnvironment.validate();

  // Register all repository singletons in get_it.
  setupServiceLocator(resolvedEnvironment);

  final router = createAppRouter(resolvedEnvironment);

  runApp(SmartHourglassApp(router: router));
}
