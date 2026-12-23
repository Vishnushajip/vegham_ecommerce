import 'dart:math' as math;

import 'package:flutter/material.dart';

class AppBreakpoints {
  AppBreakpoints._();

  static const double mobileMax = 599;
  static const double tabletMin = 600;
  static const double tabletMax = 1023;
  static const double desktopMin = 1024;
  static const double largeDesktopMin = 1440;

  static const double authFormMaxWidth = 440;
  static const double formMaxWidth = 720;
  static const double dialogMaxWidth = 560;
  static const double searchFieldMaxWidth = 360;
  static const double dropdownMaxWidth = 280;
  static const double buttonMaxWidthDesktop = 260;
  static const double contentMaxWidth = 1360;
  static const double dataTableMinWidth = 960;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < tabletMin;

  static bool isTablet(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return w >= tabletMin && w < desktopMin;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopMin;

  static bool isLargeDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= largeDesktopMin;

  static double horizontalPadding(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= largeDesktopMin) return 32;
    if (w >= desktopMin) return 24;
    if (w >= tabletMin) return 20;
    return 16;
  }

  static bool canShowDataTable(BuildContext context, double availableWidth) {
    if (!isDesktop(context)) return false;
    final contentWidth =
        math.min(availableWidth, contentMaxWidth) -
        horizontalPadding(context) * 2;
    return contentWidth >= dataTableMinWidth;
  }
}
