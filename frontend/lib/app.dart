import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/platform/web_loader.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/loaders/app_splash.dart';
import 'features/auth/viewmodels/auth_viewmodel.dart';

class VeghamApp extends ConsumerWidget {
  const VeghamApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final initializing = ref.watch(
      authProvider.select((state) => state.isInitializing),
    );
    if (!initializing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => hideWebLoader());
    }
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      builder: (context, child) => AppLaunchReveal(
        ready: !initializing,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
