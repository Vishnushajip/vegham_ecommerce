import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../layouts/app_layout_widgets.dart';

class AppSplashView extends StatelessWidget {
  const AppSplashView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            radius: 0.65,
            colors: [AppColors.primarySurface, AppColors.background],
          ),
        ),
        child: Center(
          child: Semantics(
            label: 'Loading Vegham',
            child: const AppBrandMark(size: 78, showTitle: false),
          ),
        ),
      ),
    );
  }
}
