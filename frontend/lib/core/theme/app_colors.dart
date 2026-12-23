import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF0E8A5F);
  static const Color primaryLight = Color(0xFF22B07D);
  static const Color primaryDark = Color(0xFF075F42);
  static const Color primarySurface = Color(0xFFE5F5EE);
  static const Color primarySoft = Color(0xFFCDEEDD);

  static const Color secondary = Color(0xFF0C1F18);
  static const Color secondaryLight = Color(0xFF28423A);
  static const Color accent = Color(0xFFF5A524);

  static const Color background = Color(0xFFF3F7F4);
  static const Color backgroundTint = Color(0xFFE7F4EC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F6F2);
  static const Color surfaceSunken = Color(0xFFF4F8F5);

  static const Color textPrimary = Color(0xFF0F1F18);
  static const Color textSecondary = Color(0xFF4F625A);
  static const Color textMuted = Color(0xFF8A9B93);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  static const Color border = Color(0xFFE2EAE4);
  static const Color borderStrong = Color(0xFFD2DDD5);
  static const Color borderFocus = Color(0xFF0E8A5F);
  static const Color divider = Color(0xFFEAF0EB);

  static const Color success = Color(0xFF059669);
  static const Color successSurface = Color(0xFFE7F8F0);
  static const Color warning = Color(0xFFD97706);
  static const Color warningSurface = Color(0xFFFFF5E1);
  static const Color error = Color(0xFFE11D48);
  static const Color errorSurface = Color(0xFFFFEEF1);
  static const Color errorSurfaceHover = Color(0xFFFCDDE4);
  static const Color info = Color(0xFF2563EB);
  static const Color infoSurface = Color(0xFFEAF2FF);

  static const Color mint = Color(0xFF0E8A5F);
  static const Color mintSurface = Color(0xFFE3F5EC);
  static const Color sky = Color(0xFF2F7BE6);
  static const Color skySurface = Color(0xFFE8F1FD);
  static const Color amber = Color(0xFFD48806);
  static const Color amberSurface = Color(0xFFFFF4DC);
  static const Color rose = Color(0xFFE0436A);
  static const Color roseSurface = Color(0xFFFDECF0);
  static const Color violet = Color(0xFF7A5AE0);
  static const Color violetSurface = Color(0xFFF1ECFE);
  static const Color teal = Color(0xFF0F9488);
  static const Color tealSurface = Color(0xFFE0F5F2);

  static const Color disabled = Color(0xFFC5D2CA);
  static const Color disabledBackground = Color(0xFFEDF2EE);
  static const Color icon = Color(0xFF5E7168);
  static const Color skeletonBase = Color(0xFFE5ECE7);
  static const Color skeletonHighlight = Color(0xFFF8FBF8);
  static const Color hover = Color(0xFFF0F6F2);
  static const Color selected = Color(0xFFE3F4EB);
  static const Color accentSurface = Color(0xFFFFF4DC);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [Color(0xFF075F42), Color(0xFF0E8A5F), Color(0xFF22B07D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [Color(0xFF0B7A54), Color(0xFF13A06E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient dangerGradient = LinearGradient(
    colors: [Color(0xFFD61F4C), Color(0xFFF0506E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient selectedGradient = LinearGradient(
    colors: [Color(0xFFE5F5EE), Color(0xFFEFF8F3)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient dangerSoftGradient = LinearGradient(
    colors: [Color(0xFFFFEEF1), Color(0xFFFFF6F8)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient dangerSoftHoverGradient = LinearGradient(
    colors: [Color(0xFFFCE1E7), Color(0xFFFDEEF1)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF053F2C), Color(0xFF0B6B49), Color(0xFF14A06E)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient amberGradient = LinearGradient(
    colors: [Color(0xFFF59E0B), Color(0xFFFBBF24)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient skyGradient = LinearGradient(
    colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient violetGradient = LinearGradient(
    colors: [Color(0xFF6D4AE0), Color(0xFFA78BFA)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient pageGradient = LinearGradient(
    colors: [Color(0xFFF5F9F6), Color(0xFFEDF6F0)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const List<BoxShadow> softShadow = [
    BoxShadow(color: Color(0x0F0E2A1F), blurRadius: 28, offset: Offset(0, 10)),
    BoxShadow(color: Color(0x0A0E2A1F), blurRadius: 6, offset: Offset(0, 2)),
  ];

  static const List<BoxShadow> raisedShadow = [
    BoxShadow(color: Color(0x1A0E2A1F), blurRadius: 40, offset: Offset(0, 18)),
    BoxShadow(color: Color(0x0D0E2A1F), blurRadius: 10, offset: Offset(0, 4)),
  ];

  static const List<BoxShadow> floatingShadow = [
    BoxShadow(color: Color(0x2E021A11), blurRadius: 30, offset: Offset(0, 14)),
  ];

  static const List<BoxShadow> sheetShadow = [
    BoxShadow(color: Color(0x1A0C1F18), blurRadius: 30, offset: Offset(0, -8)),
  ];

  static const List<BoxShadow> primaryShadow = [
    BoxShadow(color: Color(0x400E8A5F), blurRadius: 18, offset: Offset(0, 8)),
  ];

  static const List<BoxShadow> dangerShadow = [
    BoxShadow(color: Color(0x33E11D48), blurRadius: 18, offset: Offset(0, 8)),
  ];

  static const Color overlay = Color(0x660C1F18);
  static const Color popoverBarrier = Color(0x140C1F18);
  static const Color roseBorder = Color(0xFFF9D3DC);
  static const Color amberBorder = Color(0xFFF7DFA6);
  static const Color onDarkMuted = Color(0xB3FFFFFF);
  static const Color onDarkSubtle = Color(0x1FFFFFFF);
}

enum AppTone { mint, sky, amber, rose, violet, teal, neutral }

extension AppToneColors on AppTone {
  Color get foreground => switch (this) {
    AppTone.mint => AppColors.mint,
    AppTone.sky => AppColors.sky,
    AppTone.amber => AppColors.amber,
    AppTone.rose => AppColors.rose,
    AppTone.violet => AppColors.violet,
    AppTone.teal => AppColors.teal,
    AppTone.neutral => AppColors.textSecondary,
  };

  Color get surface => switch (this) {
    AppTone.mint => AppColors.mintSurface,
    AppTone.sky => AppColors.skySurface,
    AppTone.amber => AppColors.amberSurface,
    AppTone.rose => AppColors.roseSurface,
    AppTone.violet => AppColors.violetSurface,
    AppTone.teal => AppColors.tealSurface,
    AppTone.neutral => AppColors.surfaceMuted,
  };
}
