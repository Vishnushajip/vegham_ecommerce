import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_tokens.dart';

class ChartDatum {
  const ChartDatum({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;
}

class AppChartCard extends StatelessWidget {
  const AppChartCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppFonts.sectionTitle),
          const SizedBox(height: 2),
          Text(subtitle, style: AppFonts.note),
          const SizedBox(height: AppSpacing.lg),
          child,
        ],
      ),
    );
  }
}

class AppBarChart extends StatefulWidget {
  const AppBarChart({super.key, required this.data, this.height = 220});

  final List<ChartDatum> data;
  final double height;

  @override
  State<AppBarChart> createState() => _AppBarChartState();
}

class _AppBarChartState extends State<AppBarChart> {
  int? _hovered;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final count = widget.data.length;
        return MouseRegion(
          onExit: (_) => setState(() => _hovered = null),
          child: GestureDetector(
            onTapDown: (d) => _select(d.localPosition.dx, width, count),
            child: MouseRegion(
              onHover: (e) => _select(e.localPosition.dx, width, count),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 750),
                curve: Curves.easeOutCubic,
                builder: (context, progress, _) => RepaintBoundary(
                  child: CustomPaint(
                    size: Size(width, widget.height),
                    painter: _BarChartPainter(
                      data: widget.data,
                      progress: progress,
                      hovered: _hovered,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _select(double dx, double width, int count) {
    const leftPad = 32.0;
    final slot = (width - leftPad) / count;
    final index = ((dx - leftPad) / slot).floor();
    final next = index >= 0 && index < count ? index : null;
    if (next != _hovered) setState(() => _hovered = next);
  }
}

class _BarChartPainter extends CustomPainter {
  _BarChartPainter({
    required this.data,
    required this.progress,
    required this.hovered,
  });

  final List<ChartDatum> data;
  final double progress;
  final int? hovered;

  @override
  void paint(Canvas canvas, Size size) {
    const leftPad = 32.0;
    const bottomPad = 30.0;
    const topPad = 26.0;
    final plotHeight = size.height - bottomPad - topPad;
    final maxValue = math.max(
      4,
      data.fold<int>(0, (m, d) => math.max(m, d.value)),
    );
    final niceMax = _niceCeil(maxValue);
    final ticks = niceMax <= 4 ? niceMax : 4;

    final grid = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (var i = 0; i <= ticks; i++) {
      final y = topPad + plotHeight - plotHeight * i / ticks;
      canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), grid);
      _text(
        canvas,
        '${(niceMax * i / ticks).round()}',
        Offset(leftPad - 8, y),
        AppFonts.hint,
        align: _Align.right,
      );
    }

    final slot = (size.width - leftPad) / data.length;
    final barWidth = math.min(56.0, slot * 0.52);
    for (var i = 0; i < data.length; i++) {
      final d = data[i];
      final cx = leftPad + slot * i + slot / 2;
      final fullHeight = plotHeight * d.value / niceMax;
      final h = fullHeight * progress;
      final isHot = hovered == i;
      final rect = RRect.fromRectAndCorners(
        Rect.fromLTWH(
          cx - barWidth / 2,
          topPad + plotHeight - h,
          barWidth,
          math.max(h, d.value == 0 ? 0 : 4),
        ),
        topLeft: const Radius.circular(10),
        topRight: const Radius.circular(10),
        bottomLeft: const Radius.circular(3),
        bottomRight: const Radius.circular(3),
      );
      final shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          d.color.withValues(alpha: isHot ? 1 : 0.92),
          d.color.withValues(alpha: isHot ? 0.8 : 0.6),
        ],
      ).createShader(rect.outerRect);
      if (isHot) {
        canvas.drawRRect(
          rect.inflate(3),
          Paint()
            ..color = d.color.withValues(alpha: 0.18)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
      }
      canvas.drawRRect(rect, Paint()..shader = shader);
      _text(
        canvas,
        '${(d.value * progress).round()}',
        Offset(cx, topPad + plotHeight - h - 12),
        AppFonts.label.copyWith(color: d.color, fontWeight: FontWeight.w800),
        align: _Align.center,
      );
      _text(
        canvas,
        d.label,
        Offset(cx, size.height - 12),
        AppFonts.hint.copyWith(
          color: isHot ? AppColors.textPrimary : AppColors.textMuted,
          fontWeight: isHot ? FontWeight.w700 : FontWeight.w500,
        ),
        align: _Align.center,
      );
    }
  }

  int _niceCeil(int v) {
    if (v <= 4) return 4;
    final magnitude = math.pow(10, (math.log(v) / math.ln10).floor()).toInt();
    for (final m in [1, 2, 4, 5, 8, 10]) {
      if (m * magnitude >= v) return m * magnitude;
    }
    return v;
  }

  void _text(
    Canvas canvas,
    String text,
    Offset anchor,
    TextStyle style, {
    required _Align align,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 90);
    final dx = switch (align) {
      _Align.center => anchor.dx - tp.width / 2,
      _Align.right => anchor.dx - tp.width,
    };
    tp.paint(canvas, Offset(dx, anchor.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter old) =>
      old.progress != progress || old.hovered != hovered || old.data != data;
}

enum _Align { center, right }

class AppDonutChart extends StatelessWidget {
  const AppDonutChart({
    super.key,
    required this.data,
    required this.centerValue,
    required this.centerLabel,
    this.size = 190,
  });

  final List<ChartDatum> data;
  final String centerValue;
  final String centerLabel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final total = data.fold<int>(0, (sum, d) => sum + d.value);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.md,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 850),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) => Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size.square(size),
                  painter: _DonutPainter(data: data, progress: progress),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(centerValue, style: AppFonts.metricValue),
                    Text(centerLabel, style: AppFonts.hint),
                  ],
                ),
              ],
            ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 170, maxWidth: 240),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final d in data)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: d.color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(child: Text(d.label, style: AppFonts.note)),
                      Text('${d.value}', style: AppFonts.label),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 38,
                        child: Text(
                          total == 0
                              ? '0%'
                              : '${(d.value * 100 / total).round()}%',
                          textAlign: TextAlign.right,
                          style: AppFonts.hint,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.data, required this.progress});

  final List<ChartDatum> data;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.13;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width / 2 - stroke / 2,
    );
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = AppColors.surfaceMuted,
    );
    final total = data.fold<int>(0, (sum, d) => sum + d.value);
    if (total == 0) return;
    var start = -math.pi / 2;
    const gap = 0.06;
    final visible = data.where((d) => d.value > 0).length;
    for (final d in data) {
      if (d.value == 0) continue;
      final sweep = (math.pi * 2) * d.value / total * progress;
      final adjusted = visible > 1 ? math.max(sweep - gap, 0.02) : sweep;
      canvas.drawArc(
        rect,
        start + (visible > 1 ? gap / 2 : 0),
        adjusted,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = visible > 1 ? StrokeCap.round : StrokeCap.butt
          ..color = d.color,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) =>
      old.progress != progress || old.data != data;
}
