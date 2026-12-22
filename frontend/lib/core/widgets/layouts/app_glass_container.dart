import 'dart:ui';

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AppGlassContainer extends StatelessWidget {
  const AppGlassContainer({
    super.key,
    required this.child,
    this.radius = 28,
    this.blur = 18,
    this.padding = const EdgeInsets.all(20),
    this.tintOpacity = 0.14,
  });

  final Widget child;
  final double radius;
  final double blur;
  final EdgeInsetsGeometry padding;
  final double tintOpacity;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(
              color: AppColors.textOnPrimary.withValues(alpha: 0.26),
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.textOnPrimary.withValues(alpha: tintOpacity + 0.08),
                AppColors.textOnPrimary.withValues(alpha: tintOpacity - 0.06),
              ],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
