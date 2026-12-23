import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';

class AppSplashView extends StatefulWidget {
  const AppSplashView({super.key});

  static const String tagline = 'Admin & Shop Partner Portal';

  @override
  State<AppSplashView> createState() => _AppSplashViewState();
}

class _AppSplashViewState extends State<AppSplashView>
    with TickerProviderStateMixin {
  static bool _revealPlayed = false;

  static const _markSize = 96.0;
  static const _revealDuration = Duration(milliseconds: 1250);

  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: _revealDuration,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reveal.isAnimating || _reveal.isCompleted) return;
    if (_revealPlayed || AppMotion.reduced(context)) {
      _reveal.value = 1;
    } else {
      _revealPlayed = true;
      _reveal.forward();
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  Animation<double> _interval(double begin, double end, Curve curve) =>
      CurvedAnimation(
        parent: _reveal,
        curve: Interval(begin, end, curve: curve),
      );

  @override
  Widget build(BuildContext context) {
    final pop = _interval(0, 0.42, Curves.easeOutBack);
    final shape = _interval(0.34, 0.62, Curves.easeOut);
    final ripple = _interval(0.14, 0.86, Curves.easeOutCubic);
    final logo = _interval(0.3, 0.64, Curves.easeOutCubic);
    final name = _interval(0.5, 0.85, Curves.easeOutCubic);
    final tagline = _interval(0.58, 0.93, Curves.easeOutCubic);
    final progress = _interval(0.72, 1, Curves.easeOut);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Semantics(
          label: 'Loading Vegham Delivery',
          child: AnimatedBuilder(
            animation: _reveal,
            builder: (context, _) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: _markSize,
                  height: _markSize,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      if (ripple.value > 0 && ripple.value < 1)
                        Transform.scale(
                          scale: 0.9 + ripple.value,
                          child: Container(
                            width: _markSize,
                            height: _markSize,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.primary.withValues(
                                  alpha: 0.55 * (1 - ripple.value),
                                ),
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                      Transform.scale(
                        scale: pop.value,
                        child: Container(
                          width: _markSize,
                          height: _markSize,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(
                              _markSize / 2 -
                                  (_markSize / 2 - 24) * shape.value,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withValues(
                                  alpha: 0.25,
                                ),
                                blurRadius: 30,
                                offset: const Offset(0, 14),
                              ),
                            ],
                          ),
                          child: Opacity(
                            opacity: logo.value,
                            child: Transform.rotate(
                              angle: -0.14 * (1 - logo.value),
                              child: Transform.scale(
                                scale: 0.6 + 0.4 * logo.value,
                                child: Image.asset(
                                  'assets/images/vegham_logo.png',
                                  width: _markSize,
                                  height: _markSize,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                _Rise(
                  value: name.value,
                  child: Text.rich(
                    const TextSpan(
                      text: 'Vegham ',
                      children: [
                        TextSpan(
                          text: 'Delivery',
                          style: TextStyle(color: AppColors.primary),
                        ),
                      ],
                    ),
                    style: AppFonts.title.copyWith(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                _Rise(
                  value: tagline.value,
                  child: Text(
                    AppSplashView.tagline,
                    style: AppFonts.note.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Opacity(
                  opacity: progress.value,
                  child: const _SplashProgress(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
        offset: Offset(0, 10 * (1 - value)),
        child: child,
      ),
    );
  }
}

class _SplashProgress extends StatefulWidget {
  const _SplashProgress();

  @override
  State<_SplashProgress> createState() => _SplashProgressState();
}

class _SplashProgressState extends State<_SplashProgress>
    with SingleTickerProviderStateMixin {
  static const _trackWidth = 132.0;
  static const _barWidth = _trackWidth * 0.4;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1150),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller
        ..stop()
        ..value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Container(
        width: _trackWidth,
        height: 3,
        color: AppColors.primarySurface,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final t = Curves.easeInOut.transform(_controller.value);
            return Stack(
              children: [
                Positioned(
                  left: -_barWidth + t * (_trackWidth + _barWidth),
                  top: 0,
                  bottom: 0,
                  width: _barWidth,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.all(Radius.circular(3)),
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
