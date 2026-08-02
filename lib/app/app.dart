import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/presentation/cubits/network_cubit.dart';
import '../core/presentation/widgets/offline_banner.dart';
import '../features/authentication/domain/repositories/auth_repository.dart';
import '../features/authentication/presentation/cubit/auth_cubit.dart';
import 'service_locator.dart';
import 'theme/app_theme.dart';

class SmartHourglassApp extends StatelessWidget {
  const SmartHourglassApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    // Only AuthCubit is provided at the application root — it is the single
    // source of truth for the signed-in user and must be accessible by every
    // feature screen (DeviceList, Profile, etc.).
    //
    // Feature-scoped cubits (DeviceListCubit, GroupListCubit, …) are provided
    // at the screen level so they are created and disposed with their screen.
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(create: (_) => AuthCubit(sl<AuthRepository>())),
        BlocProvider<NetworkCubit>(create: (_) => sl<NetworkCubit>()),
      ],
      child: MaterialApp.router(
        title: 'Smart Hourglass',
        debugShowCheckedModeBanner: false,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.dark,
        routerConfig: router,
        builder: (context, child) {
          return OfflineBanner(child: child ?? const SizedBox.shrink());
        },
      ),
    );
  }
}
