import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_tokens.dart';
import 'auth_hero_panel.dart';

class AuthScaffold extends StatefulWidget {
  const AuthScaffold({super.key, required this.hero, required this.child});

  final AuthHeroContent hero;
  final Widget child;

  static const double splitMinWidth = 960;

  @override
  State<AuthScaffold> createState() => _AuthScaffoldState();
}

class _AuthScaffoldState extends State<AuthScaffold>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (AppMotion.reduced(context)) {
      _entrance.value = 1;
    } else {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final Widget body;
    if (width >= AuthScaffold.splitMinWidth) {
      body = _SplitLayout(hero: widget.hero, child: widget.child);
    } else if (width >= AppBreakpoints.tabletMin) {
      body = _StackedLayout(hero: widget.hero, child: widget.child);
    } else {
      body = _SheetLayout(hero: widget.hero, child: widget.child);
    }
    return _AuthEntranceScope(animation: _entrance, child: body);
  }
}

class _AuthEntranceScope extends InheritedWidget {
  const _AuthEntranceScope({required this.animation, required super.child});

  final Animation<double> animation;

  static Animation<double> of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_AuthEntranceScope>()
          ?.animation ??
      kAlwaysCompleteAnimation;

  @override
  bool updateShouldNotify(_AuthEntranceScope oldWidget) =>
      oldWidget.animation != animation;
}

class AuthReveal extends StatelessWidget {
  const AuthReveal({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = _AuthEntranceScope.of(context);
    final start = math.min(0.24 + index * 0.06, 0.64);
    final curve = Interval(
      start,
      math.min(start + 0.36, 1),
      curve: AppMotion.enter,
    );
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final value = curve.transform(animation.value);
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _Rise extends StatelessWidget {
  const _Rise({required this.distance, required this.child});

  final double distance;
  final Widget child;

  static const Curve _curve = Interval(0, 0.55, curve: AppMotion.emphasized);

  @override
  Widget build(BuildContext context) {
    final animation = _AuthEntranceScope.of(context);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final value = _curve.transform(animation.value);
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, distance * (1 - value)),
            child: Transform.scale(scale: 0.985 + 0.015 * value, child: child),
          ),
        );
      },
      child: child,
    );
  }
}

class _AuthBackdrop extends StatelessWidget {
  const _AuthBackdrop();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _BackdropPainter(), size: Size.infinite),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter();

  static const double _gap = 26;

  @override
  void paint(Canvas canvas, Size size) {
    final dots = <Offset>[
      for (var y = _gap / 2; y < size.height; y += _gap)
        for (var x = _gap / 2; x < size.width; x += _gap) Offset(x, y),
    ];
    canvas.drawPoints(
      ui.PointMode.points,
      dots,
      Paint()
        ..color = AppColors.primary.withValues(alpha: 0.09)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );

    void blob(Offset center, double radius, Color color) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    blob(
      Offset(size.width * 0.06, size.height * 0.04),
      size.longestSide * 0.42,
      AppColors.primarySoft.withValues(alpha: 0.7),
    );
    blob(
      Offset(size.width * 0.98, size.height),
      size.longestSide * 0.36,
      AppColors.accentSurface,
    );
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter oldDelegate) => false;
}

class _AuthCard extends StatelessWidget {
  const _AuthCard({required this.child, this.height});

  final Widget child;
  final double? height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xxlAll,
        boxShadow: AppColors.raisedShadow,
      ),
      child: child,
    );
  }
}

class _SplitLayout extends StatelessWidget {
  const _SplitLayout({required this.hero, required this.child});

  final AuthHeroContent hero;
  final Widget child;

  static const double _outerPadding = AppSpacing.xl;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _AuthBackdrop(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final available = constraints.maxHeight - _outerPadding * 2;
                final cardHeight = available.clamp(600.0, 780.0);
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(_outerPadding),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(0, available),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1180),
                        child: _Rise(
                          distance: 28,
                          child: _AuthCard(
                            height: cardHeight,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: 11,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.xxl - AppSpacing.sm + 2,
                                    ),
                                    child: AuthHeroPanel(content: hero),
                                  ),
                                ),
                                Expanded(
                                  flex: 10,
                                  child: Center(
                                    child: SingleChildScrollView(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.xxl,
                                        vertical: AppSpacing.xl,
                                      ),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 400,
                                        ),
                                        child: child,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _StackedLayout extends StatelessWidget {
  const _StackedLayout({required this.hero, required this.child});

  final AuthHeroContent hero;
  final Widget child;

  static const double _outerPadding = AppSpacing.lg;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _AuthBackdrop(),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.all(_outerPadding),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(
                      0,
                      constraints.maxHeight - _outerPadding * 2,
                    ),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: _Rise(
                        distance: 28,
                        child: _AuthCard(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                height: 208,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.xxl - AppSpacing.sm + 2,
                                  ),
                                  child: AuthHeroPanel(
                                    content: hero,
                                    compact: true,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.lg + AppSpacing.xxs,
                                  AppSpacing.xl,
                                  AppSpacing.lg + AppSpacing.xxs,
                                  AppSpacing.lg,
                                ),
                                child: child,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetLayout extends StatelessWidget {
  const _SheetLayout({required this.hero, required this.child});

  final AuthHeroContent hero;
  final Widget child;

  static const double _overlap = 30;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final heroHeight = padding.top + 238;
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: heroHeight,
                  child: AuthHeroPanel(
                    content: hero,
                    compact: true,
                    bottomInset: _overlap,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.only(top: heroHeight - _overlap),
                  child: _Rise(
                    distance: 56,
                    child: Container(
                      width: double.infinity,
                      constraints: BoxConstraints(
                        minHeight: math.max(
                          0,
                          constraints.maxHeight - heroHeight + _overlap,
                        ),
                      ),
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(AppRadius.xxl),
                        ),
                        boxShadow: AppColors.sheetShadow,
                      ),
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.lg - AppSpacing.xxs,
                        AppSpacing.xl - AppSpacing.xxs,
                        AppSpacing.lg - AppSpacing.xxs,
                        AppSpacing.lg + padding.bottom,
                      ),
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: AppBreakpoints.authFormMaxWidth,
                        ),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
