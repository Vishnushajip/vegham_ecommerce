import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../layouts/app_layout_widgets.dart';

class AppLogoReveal extends StatefulWidget {
  const AppLogoReveal({super.key, required this.isReady, required this.child});

  final bool isReady;
  final Widget child;

  @override
  State<AppLogoReveal> createState() => _AppLogoRevealState();
}

class _AppLogoRevealState extends State<AppLogoReveal>
    with TickerProviderStateMixin {
  static bool _hasPlayed = false;

  final GlobalKey _childKey = GlobalKey();
  late final AnimationController _intro;
  late final AnimationController _open;
  bool _configured = false;
  bool _introDone = false;
  bool _showChild = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _open = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_configured) return;
    _configured = true;
    if (_hasPlayed || MediaQuery.disableAnimationsOf(context)) {
      _showChild = true;
      _finished = true;
      return;
    }
    _hasPlayed = true;
    _intro.forward().whenComplete(() {
      _introDone = true;
      _openIfReady();
    });
  }

  @override
  void didUpdateWidget(covariant AppLogoReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isReady && !oldWidget.isReady) _openIfReady();
  }

  @override
  void dispose() {
    _intro.dispose();
    _open.dispose();
    super.dispose();
  }

  void _openIfReady() {
    if (!mounted || !_introDone || _showChild) return;
    if (!widget.isReady) return;
    setState(() => _showChild = true);
    _open.forward().whenComplete(() {
      if (mounted) setState(() => _finished = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_showChild) KeyedSubtree(key: _childKey, child: widget.child),
        if (!_finished)
          Positioned.fill(
            child: AbsorbPointer(
              child: _RevealLayer(intro: _intro, open: _open),
            ),
          ),
      ],
    );
  }
}

double _segment(double value, double start, double end, [Curve? curve]) {
  final raw = ((value - start) / (end - start)).clamp(0.0, 1.0);
  return curve == null ? raw : curve.transform(raw);
}

class _RevealLayer extends StatelessWidget {
  const _RevealLayer({required this.intro, required this.open});

  final Animation<double> intro;
  final Animation<double> open;

  static const double _logoSize = 78;

  static double _logoScale(double t) {
    if (t < 0.12) {
      return 1 - 0.14 * _segment(t, 0, 0.12, Curves.easeIn);
    }
    if (t < 0.26) {
      return 0.86 + 0.30 * _segment(t, 0.12, 0.26, Curves.easeOutCubic);
    }
    if (t < 0.38) {
      return 1.16 - 0.16 * _segment(t, 0.26, 0.38, Curves.easeInOut);
    }
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([intro, open]),
          builder: (context, _) {
            final t = intro.value;
            final o = open.value;
            final exit = _segment(o, 0, 0.5, Curves.easeIn);
            final textIn = _segment(t, 0.55, 0.78, Curves.easeOutCubic);

            return Stack(
              fit: StackFit.expand,
              children: [
                CustomPaint(
                  painter: _RevealPainter(t: t, o: o),
                ),
                Center(
                  child: Opacity(
                    opacity: 1 - exit,
                    child: Transform.scale(
                      scale: _logoScale(t) * (1 - 0.5 * exit),
                      child: const AppBrandMark(
                        size: _logoSize,
                        showTitle: false,
                      ),
                    ),
                  ),
                ),
                Center(
                  child: Opacity(
                    opacity: textIn * (1 - exit),
                    child: Transform.translate(
                      offset: Offset(0, 84 + (1 - textIn) * 10),
                      child: Text(
                        AppConfig.appName,
                        style: AppFonts.style(
                          size: 30,
                          weight: FontWeight.w600,
                          color: AppColors.textOnPrimary,
                          letterSpacing: -0.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.angle,
    required this.reach,
    required this.radius,
    required this.delay,
    required this.color,
  });

  final double angle;
  final double reach;
  final double radius;
  final double delay;
  final Color color;
}

class _RevealPainter extends CustomPainter {
  _RevealPainter({required this.t, required this.o});

  final double t;
  final double o;

  static const List<_Particle> _particles = [
    _Particle(
      angle: 0,
      reach: 1.0,
      radius: 26,
      delay: 0,
      color: AppColors.primary,
    ),
    _Particle(
      angle: math.pi,
      reach: 1.0,
      radius: 26,
      delay: 0.02,
      color: AppColors.primaryLight,
    ),
    _Particle(
      angle: math.pi / 6,
      reach: 0.78,
      radius: 14,
      delay: 0.03,
      color: AppColors.primaryLight,
    ),
    _Particle(
      angle: math.pi * 5 / 6,
      reach: 0.82,
      radius: 16,
      delay: 0.01,
      color: AppColors.primary,
    ),
    _Particle(
      angle: -math.pi / 6,
      reach: 0.86,
      radius: 18,
      delay: 0.04,
      color: AppColors.primaryLight,
    ),
    _Particle(
      angle: -math.pi * 5 / 6,
      reach: 0.74,
      radius: 12,
      delay: 0.02,
      color: AppColors.primaryLight,
    ),
    _Particle(
      angle: math.pi / 2.4,
      reach: 0.9,
      radius: 20,
      delay: 0.05,
      color: AppColors.primaryDark,
    ),
    _Particle(
      angle: -math.pi / 2.4,
      reach: 0.9,
      radius: 22,
      delay: 0.03,
      color: AppColors.primary,
    ),
    _Particle(
      angle: math.pi / 12,
      reach: 0.5,
      radius: 9,
      delay: 0.06,
      color: AppColors.primaryLight,
    ),
    _Particle(
      angle: math.pi * 11 / 12,
      reach: 0.55,
      radius: 10,
      delay: 0.05,
      color: AppColors.primaryLight,
    ),
    _Particle(
      angle: -math.pi / 12,
      reach: 0.6,
      radius: 8,
      delay: 0.07,
      color: AppColors.primary,
    ),
    _Particle(
      angle: -math.pi * 11 / 12,
      reach: 0.48,
      radius: 9,
      delay: 0.06,
      color: AppColors.primaryLight,
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = size.center(Offset.zero);
    final maxRadius = (size.bottomRight(Offset.zero) - center).distance;

    canvas.save();
    if (o > 0) {
      final holeRadius = Curves.easeInOutCubic.transform(o) * maxRadius * 1.04;
      canvas.clipPath(
        Path.combine(
          PathOperation.difference,
          Path()..addRect(rect),
          Path()..addOval(Rect.fromCircle(center: center, radius: holeRadius)),
        ),
      );
    }

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          colors: [AppColors.primarySurface, AppColors.background],
          stops: [0, 0.7],
        ).createShader(Rect.fromCircle(center: center, radius: maxRadius)),
    );

    for (var i = 0; i < 3; i++) {
      final start = 0.26 + 0.06 * i;
      final progress = _segment(t, start, start + 0.4, Curves.easeOutCubic);
      if (progress <= 0 || progress >= 1) continue;
      canvas.drawCircle(
        center,
        progress * maxRadius * 0.6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = AppColors.primary.withValues(alpha: 0.4 * (1 - progress)),
      );
    }

    for (final particle in _particles) {
      final start = 0.26 + particle.delay;
      final progress = _segment(t, start, start + 0.42, Curves.easeOutCubic);
      if (progress <= 0 || progress >= 1) continue;
      final distance = Offset(
        math.cos(particle.angle) * size.width * 0.42 * particle.reach,
        math.sin(particle.angle) * size.height * 0.4 * particle.reach,
      );
      canvas.drawCircle(
        center + distance * progress,
        particle.radius * (1 - 0.6 * progress),
        Paint()
          ..color = particle.color.withValues(alpha: 0.85 * (1 - progress)),
      );
    }

    final fill = _segment(t, 0.38, 0.76, Curves.easeInOutCubic);
    if (fill > 0) {
      canvas.drawCircle(
        center,
        fill * maxRadius * 1.04,
        Paint()..shader = AppColors.brandGradient.createShader(rect),
      );
      canvas.drawCircle(
        center,
        66,
        Paint()
          ..color = AppColors.textOnPrimary.withValues(
            alpha: 0.2 * _segment(t, 0.4, 0.6),
          ),
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RevealPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.o != o;
}
