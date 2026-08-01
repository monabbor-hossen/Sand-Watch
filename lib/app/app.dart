import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'theme/app_theme.dart';

class SmartHourglassApp extends StatelessWidget {
  const SmartHourglassApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Smart Hourglass',
      debugShowCheckedModeBanner: false,
      // Dark-first product — no light theme needed.
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: router,
    );
  }
}
