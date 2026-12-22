import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/layouts/app_glass_container.dart';

class AuthHeroPanel extends StatefulWidget {
  const AuthHeroPanel({super.key, this.compact = false});

  final bool compact;

  @override
  State<AuthHeroPanel> createState() => _AuthHeroPanelState();
}

class _AuthHeroPanelState extends State<AuthHeroPanel>
    with TickerProviderStateMixin {
  late final AnimationController _ambient;
  late final AnimationController _intro;
  bool _configured = false;

  @override
  void initState() {
    super.initState();
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    );
    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_configured) return;
    _configured = true;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    if (reducedMotion) {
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
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          const _HeroImage(),
          const _HeroOverlay(),
          _GlowBlobs(animation: _ambient),
          LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Padding(
                  padding: EdgeInsets.all(
                    widget.compact ? AppSpacing.lg : AppSpacing.xxl,
                  ),
                  child: widget.compact
                      ? _CompactContent(intro: _intro)
                      : _FullContent(intro: _intro, ambient: _ambient),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroImage extends StatelessWidget {
  const _HeroImage();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/splash_hero.jpg',
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const DecoratedBox(
        decoration: BoxDecoration(gradient: AppColors.brandGradient),
      ),
    );
  }
}

class _HeroOverlay extends StatelessWidget {
  const _HeroOverlay();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.secondary.withValues(alpha: 0.82),
            AppColors.primaryDark.withValues(alpha: 0.62),
            AppColors.secondary.withValues(alpha: 0.9),
          ],
          stops: const [0, 0.5, 1],
        ),
      ),
    );
  }
}

class _GlowBlobs extends StatelessWidget {
  const _GlowBlobs({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final wave = math.sin(animation.value * 2 * math.pi);
          final cosWave = math.cos(animation.value * 2 * math.pi);
          return Stack(
            children: [
              Positioned(
                top: -120 + 30 * wave,
                right: -100 + 24 * cosWave,
                child: const _Glow(size: 380, color: AppColors.primaryLight),
              ),
              Positioned(
                bottom: -140 - 24 * wave,
                left: -90 + 30 * cosWave,
                child: const _Glow(size: 360, color: AppColors.accent),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: 0.34), color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

class _Entrance extends StatelessWidget {
  const _Entrance({
    required this.animation,
    required this.index,
    required this.child,
  });

  final Animation<double> animation;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = (index * 0.12).clamp(0.0, 0.6);
    final curve = Interval(
      start,
      (start + 0.5).clamp(0.0, 1.0),
      curve: Curves.easeOutCubic,
    );
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final value = curve.transform(animation.value);
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(-24 * (1 - value), 0),
            child: child,
          ),
        );
      },
      child: child,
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
        ClipRRect(
          borderRadius: AppRadius.mdAll,
          child: Image.asset(
            'assets/images/vegham_logo.png',
            width: 44,
            height: 44,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const SizedBox(width: 44, height: 44),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          'Vegham Delivery',
          style: AppFonts.style(
            size: 19,
            weight: FontWeight.w700,
            color: AppColors.textOnPrimary,
            letterSpacing: -0.3,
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
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Entrance(animation: intro, index: 0, child: const _BrandRow()),
        const SizedBox(height: AppSpacing.md),
        _Entrance(
          animation: intro,
          index: 1,
          child: Text(
            'Local stores,\ndelivered fast.',
            style: AppFonts.style(
              size: 28,
              weight: FontWeight.w800,
              color: AppColors.textOnPrimary,
              height: 1.15,
              letterSpacing: -0.8,
            ),
          ),
        ),
      ],
    );
  }
}

class _FullContent extends StatelessWidget {
  const _FullContent({required this.intro, required this.ambient});

  final Animation<double> intro;
  final Animation<double> ambient;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Entrance(animation: intro, index: 0, child: const _BrandRow()),
        const SizedBox(height: AppSpacing.xl),
        _Entrance(
          animation: intro,
          index: 1,
          child: AppGlassContainer(
            radius: 32,
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.24),
                    borderRadius: AppRadius.pillAll,
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    'FAST LOCAL COMMERCE',
                    style: AppFonts.style(
                      size: 11,
                      weight: FontWeight.w700,
                      color: AppColors.textOnPrimary,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Fresh stores.\nOne powerful portal.',
                  style: AppFonts.style(
                    size: 42,
                    weight: FontWeight.w800,
                    color: AppColors.textOnPrimary,
                    height: 1.1,
                    letterSpacing: -1.4,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Review partner shops, keep catalogs accurate and manage delivery-zone inventory in real time.',
                  style: AppFonts.style(
                    size: 15,
                    color: AppColors.textOnPrimary.withValues(alpha: 0.88),
                    height: 1.55,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AnimatedBuilder(
          animation: ambient,
          builder: (context, _) {
            final phase = ambient.value * 2 * math.pi;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FloatingCard(
                  intro: intro,
                  index: 2,
                  offset: 6 * math.sin(phase),
                  indent: 0,
                  title: 'Shop approvals',
                  description: 'Verify and activate partner stores',
                ),
                const SizedBox(height: AppSpacing.sm),
                _FloatingCard(
                  intro: intro,
                  index: 3,
                  offset: 6 * math.sin(phase + 2.1),
                  indent: 44,
                  title: 'Live catalog',
                  description: 'Products and availability in real time',
                ),
                const SizedBox(height: AppSpacing.sm),
                _FloatingCard(
                  intro: intro,
                  index: 4,
                  offset: 6 * math.sin(phase + 4.2),
                  indent: 16,
                  title: 'Staff roles',
                  description: 'Owners decide what each employee sees',
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _FloatingCard extends StatelessWidget {
  const _FloatingCard({
    required this.intro,
    required this.index,
    required this.offset,
    required this.indent,
    required this.title,
    required this.description,
  });

  final Animation<double> intro;
  final int index;
  final double offset;
  final double indent;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return _Entrance(
      animation: intro,
      index: index,
      child: Padding(
        padding: EdgeInsets.only(left: indent),
        child: Transform.translate(
          offset: Offset(0, offset),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: AppGlassContainer(
              radius: 24,
              blur: 14,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          style: AppFonts.style(
                            size: 14,
                            weight: FontWeight.w700,
                            color: AppColors.textOnPrimary,
                          ),
                        ),
                        Text(
                          description,
                          style: AppFonts.style(
                            size: 12,
                            color: AppColors.textOnPrimary.withValues(
                              alpha: 0.8,
                            ),
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
