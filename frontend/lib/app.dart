import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/loaders/app_logo_reveal.dart';
import 'features/auth/viewmodels/auth_viewmodel.dart';

class VeghamApp extends ConsumerWidget {
  const VeghamApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final isAuthReady = ref.watch(
      authProvider.select((state) => !state.isInitializing),
    );
    return MaterialApp.router(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      builder: (context, child) => AppLogoReveal(
        isReady: isAuthReady,
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
