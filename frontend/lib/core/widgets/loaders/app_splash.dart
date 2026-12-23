import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';

const String _brandName = 'Vegham Delivery';
const String _logoAsset = 'assets/images/vegham_logo.png';
const String _markAsset = 'assets/images/vegham_mark.png';

class AppSplashView extends StatelessWidget {
  const AppSplashView({super.key});

  static const String tagline = 'Admin & Shop Partner Portal';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Semantics(
          label: 'Loading $_brandName',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: AppColors.raisedShadow,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Image.asset(_logoAsset, width: 76, height: 76),
                ),
              ),
              const SizedBox(height: 22),
              const AppLoadingDots(
                color: AppColors.primary,
                delay: Duration(milliseconds: 400),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AppLaunchReveal extends StatefulWidget {
  const AppLaunchReveal({super.key, required this.ready, required this.child});

  final bool ready;
  final Widget child;

  static bool _played = false;

  @override
  State<AppLaunchReveal> createState() => _AppLaunchRevealState();
}

class _AppLaunchRevealState extends State<AppLaunchReveal>
    with TickerProviderStateMixin {
  late final AnimationController _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  bool _decided = false;
  bool _visible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_decided) return;
    _decided = true;
    if (kIsWeb || AppLaunchReveal._played || AppMotion.reduced(context)) {
      return;
    }
    AppLaunchReveal._played = true;
    _visible = true;
    _enter.forward().whenComplete(_maybeExit);
  }

  @override
  void didUpdateWidget(AppLaunchReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ready && !oldWidget.ready) _maybeExit();
  }

  void _maybeExit() {
    if (!mounted || !_visible || !widget.ready) return;
    if (!_enter.isCompleted || _exit.isAnimating || _exit.isCompleted) return;
    _exit.forward().whenComplete(() {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _enter.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return widget.child;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        AbsorbPointer(
          child: AnimatedBuilder(
            animation: Listenable.merge([_enter, _exit]),
            builder: (context, _) {
              final exit = Curves.easeInOutCubic.transform(_exit.value);
              return ClipPath(
                clipper: _IrisClipper(exit),
                child: AppBrandSplash(progress: _enter.value, exit: exit),
              );
            },
          ),
        ),
      ],
    );
  }
}

class AppBrandSplash extends StatelessWidget {
  const AppBrandSplash({super.key, required this.progress, this.exit = 0});

  final double progress;
  final double exit;

  double _interval(double begin, double end, Curve curve) {
    final t = ((progress - begin) / (end - begin)).clamp(0.0, 1.0);
    return curve.transform(t);
  }

  @override
  Widget build(BuildContext context) {
    final dot = _interval(0, 0.16, Curves.easeOutBack);
    final flood = _interval(0.1, 0.58, Curves.easeInOutCubic);
    final mark = _interval(0.34, 0.72, Curves.easeOutBack);
    final ring = _interval(0.52, 1, Curves.easeOutCubic);
    final name = _interval(0.56, 0.86, Curves.easeOutCubic);
    final tagline = _interval(0.64, 0.94, Curves.easeOutCubic);
    final fade = (1 - exit * 1.8).clamp(0.0, 1.0);

    return Semantics(
      label: 'Loading $_brandName',
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.background),
            CustomPaint(
              painter: _FloodPainter(dot: dot, flood: flood),
            ),
            Opacity(
              opacity: fade,
              child: Transform.scale(
                scale: 1 + exit * 0.12,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox.square(
                        dimension: 112,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.center,
                          children: [
                            if (ring > 0 && ring < 1)
                              Container(
                                width: 112 + ring * 120,
                                height: 112 + ring * 120,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.textOnPrimary.withValues(
                                      alpha: 0.45 * (1 - ring),
                                    ),
                                    width: 2,
                                  ),
                                ),
                              ),
                            Transform.scale(
                              scale: mark,
                              child: Image.asset(
                                _markAsset,
                                width: 104,
                                height: 104,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 26),
                      _Rise(
                        value: name,
                        child: Text(
                          _brandName,
                          style: AppFonts.title.copyWith(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            color: AppColors.textOnPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      _Rise(
                        value: tagline,
                        child: Text(
                          AppSplashView.tagline,
                          style: AppFonts.note.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.4,
                            color: AppColors.onDarkMuted,
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                      const AppLoadingDots(
                        color: AppColors.textOnPrimary,
                        delay: Duration(milliseconds: 1500),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloodPainter extends CustomPainter {
  _FloodPainter({required this.dot, required this.flood});

  final double dot;
  final double flood;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final cover = math.sqrt(
      size.width * size.width + size.height * size.height,
    );
    final radius = math.max(dot * 22, flood * (cover / 2 + 2));
    if (radius <= 0) return;
    final paint = Paint()
      ..shader = const RadialGradient(
        colors: [
          AppColors.primaryLight,
          AppColors.primary,
          AppColors.primaryDark,
        ],
        stops: [0, 0.55, 1],
      ).createShader(Rect.fromCircle(center: center, radius: cover / 2));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_FloodPainter old) => old.dot != dot || old.flood != flood;
}

class _IrisClipper extends CustomClipper<Path> {
  _IrisClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final path = Path()..addRect(Offset.zero & size);
    if (progress <= 0) return path;
    final cover = math.sqrt(
      size.width * size.width + size.height * size.height,
    );
    return path
      ..addOval(
        Rect.fromCircle(
          center: size.center(Offset.zero),
          radius: progress * (cover / 2 + 2),
        ),
      )
      ..fillType = PathFillType.evenOdd;
  }

  @override
  bool shouldReclip(_IrisClipper old) => old.progress != progress;
}

class _Rise extends StatelessWidget {
  const _Rise({required this.value, required this.child});

  final double value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: value,
      child: Transform.translate(
        offset: Offset(0, 12 * (1 - value)),
        child: child,
      ),
    );
  }
}

class AppLoadingDots extends StatefulWidget {
  const AppLoadingDots({
    super.key,
    this.color = AppColors.primary,
    this.size = 8,
    this.delay = Duration.zero,
  });

  final Color color;
  final double size;
  final Duration delay;

  @override
  State<AppLoadingDots> createState() => _AppLoadingDotsState();
}

class _AppLoadingDotsState extends State<AppLoadingDots>
    with TickerProviderStateMixin {
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  static const _fadeMs = 260;

  late final AnimationController _appear = AnimationController(
    vsync: this,
    duration: widget.delay + const Duration(milliseconds: _fadeMs),
  )..forward();

  late final Animation<double> _opacity = CurvedAnimation(
    parent: _appear,
    curve: Interval(
      widget.delay.inMilliseconds / (widget.delay.inMilliseconds + _fadeMs),
      1,
      curve: Curves.easeOut,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _bounce
        ..stop()
        ..value = 0.25;
    } else if (!_bounce.isAnimating) {
      _bounce.repeat();
    }
  }

  @override
  void dispose() {
    _bounce.dispose();
    _appear.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return FadeTransition(
      opacity: _opacity,
      child: SizedBox(
        height: size * 2.2,
        child: AnimatedBuilder(
          animation: _bounce,
          builder: (context, _) => Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) SizedBox(width: size * 0.9),
                _dot(i, size),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _dot(int index, double size) {
    final phase = (_bounce.value - index * 0.16) % 1;
    final lift = phase < 0.5 ? math.sin(phase * 2 * math.pi) : 0.0;
    return Transform.translate(
      offset: Offset(0, -lift.clamp(0, 1) * size * 0.9),
      child: Opacity(
        opacity: 0.45 + 0.55 * lift.clamp(0, 1),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: widget.color,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}
