import 'package:flutter/widgets.dart';

class AppMotion {
  AppMotion._();

  static const Duration hover = Duration(milliseconds: 120);
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration state = Duration(milliseconds: 200);
  static const Duration dialog = Duration(milliseconds: 220);
  static const Duration page = Duration(milliseconds: 240);
  static const Duration counter = Duration(milliseconds: 700);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve standard = Curves.easeInOutCubic;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration of(BuildContext context, Duration duration) =>
      reduced(context) ? Duration.zero : duration;
}
