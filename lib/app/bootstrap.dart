import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_environment.dart';
import 'app.dart';
import 'providers.dart';
import 'router/app_router.dart';

Future<void> bootstrap({AppEnvironment? environment}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final resolvedEnvironment = environment ?? AppEnvironment.fromDefines();
  resolvedEnvironment.validate();
  final router = createAppRouter(resolvedEnvironment);

  runApp(
    ProviderScope(
      overrides: [environmentProvider.overrideWithValue(resolvedEnvironment)],
      child: SmartHourglassApp(router: router),
    ),
  );
}
