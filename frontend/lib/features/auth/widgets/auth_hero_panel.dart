import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/icons/app_icon.dart';
import '../../../core/widgets/loaders/app_splash.dart';

const String _markAsset = 'assets/images/vegham_mark.png';
const String _brandName = 'Vegham Delivery';

class AuthHeroHighlight {
  const AuthHeroHighlight({
    required this.icon,
    required this.title,
    required this.message,
    required this.tone,
  });

  final AppIconData icon;
  final String title;
  final String message;
  final AppTone tone;
}

class AuthHeroContent {
  const AuthHeroContent({
    required this.title,
    required this.message,
    required this.highlights,
    this.numbered = false,
  });

  final String title;
  final String message;
  final List<AuthHeroHighlight> highlights;
  final bool numbered;

  static const shop = AuthHeroContent(
    title: 'Your shop,\nalways within reach.',
    message: 'Update products, follow every purchase and choose what each employee can see.',
    highlights: [
      AuthHeroHighlight(
        icon: AppIcons.products,
        title: 'Live catalogue',
        message: 'Show or hide products in one tap',
        tone: AppTone.mint,
      ),
      AuthHeroHighlight(
        icon: AppIcons.purchases,
        title: 'Purchases',
        message: 'Every order with its customer',
        tone: AppTone.amber,
      ),
      AuthHeroHighlight(
        icon: AppIcons.staff,
        title: 'Staff roles',
        message: 'Pick the pages each employee sees',
        tone: AppTone.violet,
      ),
    ],
  );

  static const admin = AuthHeroContent(
    title: 'Every partner shop,\nat a glance.',
    message: 'Approve new shops, follow sales across the platform and decide who on your team sees what.',
    highlights: [
      AuthHeroHighlight(
        icon: AppIcons.verified,
        title: 'Shop approvals',
        message: 'Review and activate partner stores',
        tone: AppTone.mint,
      ),
      AuthHeroHighlight(
        icon: AppIcons.analytics,
        title: 'Sales analytics',
        message: 'Totals, top shops and customers',
        tone: AppTone.sky,
      ),
      AuthHeroHighlight(
        icon: AppIcons.roles,
        title: 'Team access',
        message: 'Roles built from simple checkboxes',
        tone: AppTone.violet,
      ),
    ],
  );

  static const register = AuthHeroContent(
    title: 'Bring your shop\nonline in three steps.',
    message: 'Sign up, tell us about your shop and start selling as soon as it is approved.',
    numbered: true,
    highlights: [
      AuthHeroHighlight(
        icon: AppIcons.addUser,
        title: 'Sign up as an owner',
        message: 'Your name, email and mobile number',
        tone: AppTone.mint,
      ),
      AuthHeroHighlight(
        icon: AppIcons.shop,
        title: 'Add your shop details',
        message: 'Address, location and a shop photo',
        tone: AppTone.amber,
      ),
      AuthHeroHighlight(
        icon: AppIcons.verified,
        title: 'Get approved',
        message: 'Then add products and start selling',
        tone: AppTone.sky,
      ),
    ],
  );
}

class AuthHeroPanel extends StatefulWidget {
  const AuthHeroPanel({
    super.key,
    required this.content,
    this.compact = false,
    this.bottomInset = 0,
  });

  final AuthHeroContent content;
  final bool compact;
  final double bottomInset;

  @override
  State<AuthHeroPanel> createState() => _AuthHeroPanelState();
}

class _AuthHeroPanelState extends State<AuthHeroPanel>
    with TickerProviderStateMixin {
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _configured = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_configured) return;
    _configured = true;
    if (AppMotion.reduced(context)) {
      _intro.value = 1;
    } else {
      _intro.forward();
      _ambient.repeat();
    }
  }

  @override
  void dispose() {
    _ambient.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppColors.heroGradient),
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(
              painter: _OrbitPainter(
                animation: _ambient,
                compact: widget.compact,
              ),
            ),
          ),
          if (widget.compact)
            SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.lg + widget.bottomInset,
                ),
                child: _CompactContent(intro: _intro),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl + AppSpacing.xs),
              child: _FullContent(
                content: widget.content,
                intro: _intro,
                ambient: _ambient,
              ),
            ),
        ],
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter({required this.animation, required this.compact})
    : super(repaint: animation);

  final Animation<double> animation;
  final bool compact;

  @override
  void paint(Canvas canvas, Size size) {
    final glowCenter = Offset(size.width * 0.12, size.height * 0.08);
    final glowRadius = size.longestSide * 0.62;
    canvas.drawCircle(
      glowCenter,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.primaryLight.withValues(alpha: 0.42),
            AppColors.primaryLight.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius)),
    );

    final center = compact
        ? Offset(size.width * 0.9, size.height * 0.12)
        : Offset(size.width * 0.96, size.height * 0.9);
    final unit = compact ? size.longestSide * 0.32 : size.shortestSide * 0.34;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.textOnPrimary.withValues(alpha: 0.12);
    const radii = [1.0, 1.6, 2.25];
    for (final factor in radii) {
      canvas.drawCircle(center, unit * factor, ring);
    }

    final turn = animation.value * 2 * math.pi;
    final satellites = [
      (
        radius: radii[0],
        speed: 1.0,
        phase: 3.6,
        size: 5.0,
        color: AppColors.accent,
      ),
      (
        radius: radii[1],
        speed: -0.6,
        phase: 2.4,
        size: 4.0,
        color: AppColors.textOnPrimary,
      ),
      (
        radius: radii[2],
        speed: 0.4,
        phase: 4.1,
        size: 6.0,
        color: AppColors.primaryLight,
      ),
    ];
    for (final satellite in satellites) {
      final angle = satellite.phase + turn * satellite.speed;
      final position =
          center +
          Offset(math.cos(angle), math.sin(angle)) * unit * satellite.radius;
      canvas.drawCircle(
        position,
        satellite.size * 2.4,
        Paint()..color = satellite.color.withValues(alpha: 0.16),
      );
      canvas.drawCircle(
        position,
        satellite.size,
        Paint()..color = satellite.color.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) =>
      oldDelegate.compact != compact || oldDelegate.animation != animation;
}

class _Entrance extends StatelessWidget {
  const _Entrance({
    required this.animation,
    required this.index,
    required this.child,
    this.offset = const Offset(-24, 0),
  });

  final Animation<double> animation;
  final int index;
  final Widget child;
  final Offset offset;

  @override
  Widget build(BuildContext context) {
    final start = math.min(index * 0.1, 0.6);
    final curve = Interval(
      start,
      math.min(start + 0.45, 1),
      curve: AppMotion.enter,
    );
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final value = curve.transform(animation.value);
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: offset * (1 - value),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _MarkTile extends StatelessWidget {
  const _MarkTile({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.18),
      decoration: BoxDecoration(
        color: AppColors.onDarkSubtle,
        borderRadius: BorderRadius.circular(size * 0.32),
        border: Border.all(
          color: AppColors.textOnPrimary.withValues(alpha: 0.2),
        ),
      ),
      child: Image.asset(
        _markAsset,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

class _BrandRow extends StatelessWidget {
  const _BrandRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _MarkTile(size: 46),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _brandName,
                style: AppFonts.style(
                  size: 18,
                  weight: FontWeight.w700,
                  color: AppColors.textOnPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                AppSplashView.tagline,
                style: AppFonts.style(size: 12.5, color: AppColors.onDarkMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CompactContent extends StatelessWidget {
  const _CompactContent({required this.intro});

  final Animation<double> intro;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Entrance(
              animation: intro,
              index: 0,
              offset: const Offset(0, 14),
              child: const _MarkTile(size: 60),
            ),
            const SizedBox(height: AppSpacing.sm),
            _Entrance(
              animation: intro,
              index: 1,
              offset: const Offset(0, 14),
              child: Text(
                _brandName,
                textAlign: TextAlign.center,
                style: AppFonts.style(
                  size: 23,
                  weight: FontWeight.w700,
                  color: AppColors.textOnPrimary,
                  letterSpacing: -0.4,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            _Entrance(
              animation: intro,
              index: 2,
              offset: const Offset(0, 14),
              child: Text(
                AppSplashView.tagline,
                textAlign: TextAlign.center,
                style: AppFonts.style(
                  size: 13.5,
                  color: AppColors.onDarkMuted,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FullContent extends StatelessWidget {
  const _FullContent({
    required this.content,
    required this.intro,
    required this.ambient,
  });

  final AuthHeroContent content;
  final Animation<double> intro;
  final Animation<double> ambient;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final titleSize = (constraints.maxWidth / 11.5).clamp(30.0, 42.0);
        final cardCount = constraints.maxHeight >= 600
            ? content.highlights.length
            : constraints.maxHeight >= 500
            ? math.min(2, content.highlights.length)
            : 0;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Entrance(animation: intro, index: 0, child: const _BrandRow()),
            const Spacer(),
            _Entrance(
              animation: intro,
              index: 1,
              child: Text(
                content.title,
                style: AppFonts.style(
                  size: titleSize,
                  weight: FontWeight.w800,
                  color: AppColors.textOnPrimary,
                  height: 1.08,
                  letterSpacing: -1.2,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _Entrance(
              animation: intro,
              index: 2,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Text(
                  content.message,
                  style: AppFonts.style(
                    size: 15.5,
                    color: AppColors.onDarkMuted,
                    height: 1.55,
                  ),
                ),
              ),
            ),
            if (cardCount > 0) ...[
              const SizedBox(height: AppSpacing.xl),
              for (var i = 0; i < cardCount; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                _Entrance(
                  animation: intro,
                  index: 3 + i,
                  child: _FloatingHighlight(
                    highlight: content.highlights[i],
                    step: content.numbered ? i + 1 : null,
                    ambient: ambient,
                    phase: i * 2.1,
                    indent: const [0.0, 36.0, 14.0][i % 3],
                  ),
                ),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _FloatingHighlight extends StatelessWidget {
  const _FloatingHighlight({
    required this.highlight,
    required this.ambient,
    required this.phase,
    required this.indent,
    this.step,
  });

  final AuthHeroHighlight highlight;
  final Animation<double> ambient;
  final double phase;
  final double indent;
  final int? step;

  @override
  Widget build(BuildContext context) {
    final card = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.lgAll,
          boxShadow: AppColors.floatingShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIconBubble(icon: highlight.icon, tone: highlight.tone, size: 42),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (step != null)
                    Text(
                      'STEP $step',
                      style: AppFonts.style(
                        size: 10.5,
                        weight: FontWeight.w700,
                        color: highlight.tone.foreground,
                        letterSpacing: 1,
                      ),
                    ),
                  Text(
                    highlight.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.style(
                      size: 14.5,
                      weight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    highlight.message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.style(
                      size: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: AnimatedBuilder(
        animation: ambient,
        builder: (context, child) => Transform.translate(
          offset: Offset(
            0,
            5 * math.sin(ambient.value * 2 * math.pi * 3 + phase),
          ),
          child: child,
        ),
        child: card,
      ),
    );
  }
}
