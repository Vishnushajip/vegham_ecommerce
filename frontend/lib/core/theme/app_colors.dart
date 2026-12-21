import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF0E8A5F);
  static const Color primaryLight = Color(0xFF22B07D);
  static const Color primaryDark = Color(0xFF075F42);
  static const Color primarySurface = Color(0xFFE5F5EE);

  static const Color secondary = Color(0xFF0C1F18);
  static const Color secondaryLight = Color(0xFF28423A);
  static const Color accent = Color(0xFFF5A524);

  static const Color background = Color(0xFFF4F7F3);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFEEF3EE);

  static const Color textPrimary = Color(0xFF10201A);
  static const Color textSecondary = Color(0xFF4C5F57);
  static const Color textMuted = Color(0xFF8A9B93);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  static const Color border = Color(0xFFDDE6DF);
  static const Color borderFocus = Color(0xFF0E8A5F);
  static const Color divider = Color(0xFFE6ECE7);

  static const Color success = Color(0xFF059669);
  static const Color successSurface = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSurface = Color(0xFFFFFBEB);
  static const Color error = Color(0xFFE11D48);
  static const Color errorSurface = Color(0xFFFFF1F2);
  static const Color info = Color(0xFF2563EB);
  static const Color infoSurface = Color(0xFFEFF6FF);

  static const Color disabled = Color(0xFFC5D2CA);
  static const Color disabledBackground = Color(0xFFEEF3EE);
  static const Color icon = Color(0xFF5E7168);
  static const Color skeletonBase = Color(0xFFE3EBE5);
  static const Color skeletonHighlight = Color(0xFFF7FAF7);
  static const Color hover = Color(0xFFF1F6F2);
  static const Color selected = Color(0xFFE5F5EE);
  static const Color accentSurface = Color(0xFFFFF4DC);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF075F42), Color(0xFF0E8A5F), Color(0xFF22B07D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const List<BoxShadow> softShadow = [
    BoxShadow(color: Color(0x140C1F18), blurRadius: 24, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x0A0C1F18), blurRadius: 4, offset: Offset(0, 1)),
  ];

  static const Color overlay = Color(0x730C1F18);
}
