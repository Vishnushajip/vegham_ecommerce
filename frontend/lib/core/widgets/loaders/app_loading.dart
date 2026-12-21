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
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final defaultSize = switch (widget.mode) {
      AppLoadingMode.button => 18.0,
      AppLoadingMode.inline => 20.0,
      AppLoadingMode.pagination => 28.0,
      AppLoadingMode.container => 44.0,
      AppLoadingMode.fullScreen => 52.0,
    };
    final effectiveSize = widget.size ?? defaultSize;
    final effectiveColor = widget.color ??
        (widget.mode == AppLoadingMode.button
            ? AppColors.textOnPrimary
            : AppColors.primary);

    final painterWidget = SizedBox(
      width: effectiveSize,
      height: effectiveSize,
      child: reducedMotion
          ? CustomPaint(
              painter: _VeghamLoaderPainter(
                progress: 0.35,
                color: effectiveColor,
              ),
            )
          : AnimatedBuilder(
              animation: _controller,
              builder: (_, __) => CustomPaint(
                painter: _VeghamLoaderPainter(
                  progress: _controller.value,
                  color: effectiveColor,
                ),
              ),
            ),
    );

    if (widget.mode == AppLoadingMode.button ||
        widget.mode == AppLoadingMode.inline) {
      return painterWidget;
    }

    if (widget.mode == AppLoadingMode.pagination) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              painterWidget,
              if (widget.label != null) ...[
                const SizedBox(width: AppSpacing.xs),
                Text(widget.label!, style: AppFonts.bodySmall),
              ],
            ],
          ),
        ),
      );
    }

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        painterWidget,
        if (widget.label != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            widget.label!,
            style: AppFonts.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );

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

class _VeghamLoaderPainter extends CustomPainter {
  _VeghamLoaderPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.4;
    final stroke = math.max(2.2, size.width * 0.09);

    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final startAngle = progress * math.pi * 2;
    final sweepAngle = math.pi * (0.45 + 0.35 * math.sin(progress * math.pi * 2));
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      arcPaint,
    );

    final pulse = 0.5 + 0.5 * math.sin(progress * math.pi * 2);
    final dotPaint = Paint()..color = color.withValues(alpha: 0.55 + 0.45 * pulse);
    final chevronScale = size.width * 0.17;
    final path = Path()
      ..moveTo(center.dx - chevronScale * 0.85, center.dy - chevronScale * 0.85)
      ..lineTo(center.dx, center.dy + chevronScale * 0.75)
      ..lineTo(center.dx + chevronScale * 0.85, center.dy - chevronScale * 0.85);
    final vPaint = Paint()
      ..color = dotPaint.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.8, stroke * 0.72)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, vPaint);
  }

  @override
  bool shouldRepaint(covariant _VeghamLoaderPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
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
      builder: (_, __) {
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
