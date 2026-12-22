import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_tokens.dart';

enum AppLoadingMode { inline, container, fullScreen, button, pagination }

class AppLoading extends StatefulWidget {
  const AppLoading({
    super.key,
    this.mode = AppLoadingMode.container,
    this.size,
    this.color,
    this.label,
  });

  final AppLoadingMode mode;
  final double? size;
  final Color? color;
  final String? label;

  @override
  State<AppLoading> createState() => _AppLoadingState();
}

class _AppLoadingState extends State<AppLoading>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isCompact =>
      widget.mode == AppLoadingMode.button ||
      widget.mode == AppLoadingMode.inline;

  @override
  Widget build(BuildContext context) {
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final height =
        widget.size ??
        switch (widget.mode) {
          AppLoadingMode.button => 18.0,
          AppLoadingMode.inline => 20.0,
          AppLoadingMode.pagination => 44.0,
          AppLoadingMode.container => 84.0,
          AppLoadingMode.fullScreen => 120.0,
        };
    final onDark = widget.mode == AppLoadingMode.button;
    final primary =
        widget.color ?? (onDark ? AppColors.textOnPrimary : AppColors.primary);
    final accent = onDark ? AppColors.textOnPrimary : AppColors.accent;

    Widget graphic(double progress) => _isCompact
        ? CustomPaint(
            size: Size(height * 1.5, height),
            painter: _PulseDotsPainter(progress: progress, color: primary),
          )
        : CustomPaint(
            size: Size(height * 2, height),
            painter: _DeliveryScenePainter(
              progress: progress,
              primary: primary,
              accent: accent,
            ),
          );

    final animated = reducedMotion
        ? graphic(0.2)
        : RepaintBoundary(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, _) => graphic(_controller.value),
            ),
          );

    if (_isCompact) return animated;

    final label = widget.label;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        animated,
        if (label != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            label,
            style: AppFonts.note.copyWith(fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );

    if (widget.mode == AppLoadingMode.pagination) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Center(child: content),
      );
    }
    if (widget.mode == AppLoadingMode.fullScreen) {
      return ColoredBox(
        color: AppColors.background,
        child: Center(child: content),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: content,
      ),
    );
  }
}

class _PulseDotsPainter extends CustomPainter {
  _PulseDotsPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.height * 0.2;
    final gap = size.width / 3;
    for (var i = 0; i < 3; i++) {
      final phase = (progress * 2 * math.pi) - i * 0.9;
      final lift = (math.sin(phase) + 1) / 2;
      final center = Offset(gap * (i + 0.5), size.height / 2 - lift * radius);
      canvas.drawCircle(
        center,
        radius * (0.8 + 0.3 * lift),
        Paint()..color = color.withValues(alpha: 0.45 + 0.55 * lift),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PulseDotsPainter old) =>
      old.progress != progress || old.color != color;
}

class _DeliveryScenePainter extends CustomPainter {
  _DeliveryScenePainter({
    required this.progress,
    required this.primary,
    required this.accent,
  });

  final double progress;
  final Color primary;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.height / 100;
    canvas.save();
    canvas.scale(unit, unit);
    final width = size.width / unit;

    final road = Paint()
      ..color = primary.withValues(alpha: 0.25)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    const roadY = 90.0;
    for (var i = -1; i < 7; i++) {
      final x = i * 40 - progress * 40;
      canvas.drawLine(Offset(x, roadY), Offset(x + 18, roadY), road);
    }

    final speed = Paint()
      ..color = primary.withValues(alpha: 0.35)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 3; k++) {
      final t = (progress + k / 3) % 1;
      final y = 44.0 + k * 12;
      final x = 56 - t * 56;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + 10 + 6.0 * (1 - t), y),
        speed..color = primary.withValues(alpha: 0.4 * (1 - t)),
      );
    }

    final bob = math.sin(progress * math.pi * 4) * 1.3;
    canvas.translate(width / 2 - 100 + 8, bob);

    final body = Paint()..color = primary;
    final dark = Paint()..color = AppColors.secondary;

    final box = RRect.fromRectAndRadius(
      const Rect.fromLTWH(34, 28, 32, 28),
      const Radius.circular(5),
    );
    canvas.drawRRect(box, Paint()..color = accent);
    canvas.drawRect(
      const Rect.fromLTWH(48, 28, 5, 28),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );

    final deck = Path()
      ..moveTo(56, 58)
      ..lineTo(122, 58)
      ..quadraticBezierTo(132, 58, 136, 48)
      ..lineTo(142, 34)
      ..lineTo(150, 34)
      ..lineTo(144, 52)
      ..quadraticBezierTo(140, 66, 124, 66)
      ..lineTo(56, 66)
      ..quadraticBezierTo(48, 66, 48, 62)
      ..quadraticBezierTo(48, 58, 56, 58)
      ..close();
    canvas.drawPath(deck, body);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(68, 50, 32, 8),
        const Radius.circular(4),
      ),
      dark,
    );
    canvas.drawLine(
      const Offset(142, 34),
      const Offset(154, 32),
      Paint()
        ..color = AppColors.secondary
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      const Offset(150, 49),
      3,
      Paint()..color = AppColors.accent,
    );

    for (final cx in [64.0, 134.0]) {
      _wheel(canvas, Offset(cx, 78), 12, progress * math.pi * 4);
    }
    canvas.restore();
  }

  void _wheel(Canvas canvas, Offset c, double r, double angle) {
    canvas.drawCircle(c, r, Paint()..color = AppColors.secondary);
    canvas.drawCircle(c, r * 0.55, Paint()..color = Colors.white);
    final spoke = Paint()
      ..color = AppColors.secondary
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final a = angle + i * math.pi / 1.5;
      canvas.drawLine(c, c + Offset(math.cos(a), math.sin(a)) * r * 0.5, spoke);
    }
    canvas.drawCircle(c, 2.2, Paint()..color = AppColors.accent);
  }

  @override
  bool shouldRepaint(covariant _DeliveryScenePainter old) =>
      old.progress != progress ||
      old.primary != primary ||
      old.accent != accent;
}

class AppSkeleton extends StatefulWidget {
  const AppSkeleton({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius,
  });

  final double width;
  final double height;
  final BorderRadius? borderRadius;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) {
        final color = Color.lerp(
          AppColors.skeletonBase,
          AppColors.skeletonHighlight,
          _controller.value,
        );
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: widget.borderRadius ?? AppRadius.smAll,
          ),
        );
      },
    );
  }
}

class AppSkeletonCards extends StatelessWidget {
  const AppSkeletonCards({
    super.key,
    this.count = 4,
    this.height = 112,
    this.minItemWidth = 200,
    this.spacing = 16,
  });

  final int count;
  final double height;
  final double minItemWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = (constraints.maxWidth / minItemWidth).floor().clamp(
          1,
          count,
        );
        final width =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (var i = 0; i < count; i++)
              AppSkeleton(
                width: width,
                height: height,
                borderRadius: BorderRadius.circular(16),
              ),
          ],
        );
      },
    );
  }
}
