import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../responsive/app_breakpoints.dart';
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
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    return Container(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppFonts.sectionTitle),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle!, style: AppFonts.hint),
          ],
          const SizedBox(height: AppSpacing.md),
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
    this.valueFormatter,
  });

  final List<ChartDatum> data;
  final String centerValue;
  final String centerLabel;
  final double size;
  final String Function(int value)? valueFormatter;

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
                      Text(
                        valueFormatter?.call(d.value) ?? '${d.value}',
                        style: AppFonts.label,
                      ),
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

class AppAreaChart extends StatefulWidget {
  const AppAreaChart({
    super.key,
    required this.labels,
    required this.values,
    required this.valueFormatter,
    this.height = 240,
    this.color = AppColors.primary,
  });

  final List<String> labels;
  final List<double> values;
  final String Function(double value) valueFormatter;
  final double height;
  final Color color;

  @override
  State<AppAreaChart> createState() => _AppAreaChartState();
}

class _AppAreaChartState extends State<AppAreaChart> {
  int? _hovered;

  static const double _leftPad = 48;

  void _select(double dx, double width) {
    final count = widget.values.length;
    if (count == 0) return;
    final plotWidth = width - _leftPad - 8;
    final step = count == 1 ? 0.0 : plotWidth / (count - 1);
    final index = step == 0 ? 0 : ((dx - _leftPad) / step).round();
    final next = index.clamp(0, count - 1);
    if (next != _hovered) setState(() => _hovered = next);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return MouseRegion(
          onExit: (_) => setState(() => _hovered = null),
          onHover: (e) => _select(e.localPosition.dx, width),
          child: GestureDetector(
            onTapDown: (d) => _select(d.localPosition.dx, width),
            onHorizontalDragUpdate: (d) => _select(d.localPosition.dx, width),
            child: TweenAnimationBuilder<double>(
              key: ValueKey(Object.hashAll(widget.values)),
              tween: Tween(begin: 0, end: 1),
              duration: reduced
                  ? Duration.zero
                  : const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, progress, _) => RepaintBoundary(
                child: CustomPaint(
                  size: Size(width, widget.height),
                  painter: _AreaChartPainter(
                    labels: widget.labels,
                    values: widget.values,
                    color: widget.color,
                    progress: progress,
                    hovered: _hovered,
                    formatter: widget.valueFormatter,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AreaChartPainter extends CustomPainter {
  _AreaChartPainter({
    required this.labels,
    required this.values,
    required this.color,
    required this.progress,
    required this.hovered,
    required this.formatter,
  });

  final List<String> labels;
  final List<double> values;
  final Color color;
  final double progress;
  final int? hovered;
  final String Function(double value) formatter;

  static const double _left = 48;
  static const double _top = 14;
  static const double _bottom = 26;
  static const double _right = 8;

  double _niceMax(double raw) {
    if (raw <= 0) return 1;
    final magnitude = math.pow(10, (math.log(raw) / math.ln10).floor());
    final normalized = raw / magnitude;
    final nice = normalized <= 1
        ? 1
        : normalized <= 2
        ? 2
        : normalized <= 5
        ? 5
        : 10;
    return nice * magnitude.toDouble();
  }

  void _text(
    Canvas canvas,
    String text,
    Offset offset, {
    TextAlign align = TextAlign.left,
    Color? textColor,
    FontWeight weight = FontWeight.w500,
    double fontSize = 11,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: AppFonts.hint.copyWith(
          fontSize: fontSize,
          color: textColor ?? AppColors.textMuted,
          fontWeight: weight,
        ),
      ),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = switch (align) {
      TextAlign.right => offset.dx - painter.width,
      TextAlign.center => offset.dx - painter.width / 2,
      _ => offset.dx,
    };
    painter.paint(canvas, Offset(dx, offset.dy));
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final plotW = size.width - _left - _right;
    final plotH = size.height - _top - _bottom;
    final maxY = _niceMax(values.reduce(math.max));

    final grid = Paint()
      ..color = AppColors.divider
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = _top + plotH * i / 4;
      canvas.drawLine(Offset(_left, y), Offset(size.width - _right, y), grid);
      final value = maxY * (4 - i) / 4;
      _text(
        canvas,
        value == 0 ? '0' : formatter(value),
        Offset(_left - 6, y - 7),
        align: TextAlign.right,
      );
    }

    final step = values.length == 1 ? 0.0 : plotW / (values.length - 1);
    final points = [
      for (var i = 0; i < values.length; i++)
        Offset(
          values.length == 1 ? _left + plotW / 2 : _left + step * i,
          _top + plotH - (values[i] / maxY) * plotH,
        ),
    ];

    final labelEvery = math.max(1, (values.length / 7).ceil());
    for (var i = 0; i < values.length; i += labelEvery) {
      _text(
        canvas,
        labels[i],
        Offset(points[i].dx, size.height - _bottom + 8),
        align: TextAlign.center,
      );
    }

    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final cur = points[i];
      final midX = (prev.dx + cur.dx) / 2;
      line.cubicTo(midX, prev.dy, midX, cur.dy, cur.dx, cur.dy);
    }
    final fill = Path.from(line)
      ..lineTo(points.last.dx, _top + plotH)
      ..lineTo(points.first.dx, _top + plotH)
      ..close();

    canvas.save();
    canvas.clipRect(
      Rect.fromLTWH(0, 0, _left + plotW * progress + _right, size.height),
    );
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0.28),
            color.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(_left, _top, plotW, plotH)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();

    final active = hovered;
    if (active == null || active >= points.length) return;
    final p = points[active];
    canvas.drawLine(
      Offset(p.dx, _top),
      Offset(p.dx, _top + plotH),
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..strokeWidth = 1,
    );
    canvas.drawCircle(p, 6, Paint()..color = AppColors.surface);
    canvas.drawCircle(p, 4, Paint()..color = color);

    final tip = TextPainter(
      text: TextSpan(
        children: [
          TextSpan(
            text: '${labels[active]}\n',
            style: AppFonts.hint.copyWith(
              fontSize: 10.5,
              color: AppColors.textOnPrimary.withValues(alpha: 0.75),
            ),
          ),
          TextSpan(
            text: formatter(values[active]),
            style: AppFonts.label.copyWith(
              fontSize: 12.5,
              color: AppColors.textOnPrimary,
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final boxW = tip.width + 18;
    final boxH = tip.height + 12;
    final boxX = (p.dx - boxW / 2).clamp(0.0, size.width - boxW);
    final boxY = math.max(0.0, p.dy - boxH - 12);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(boxX, boxY, boxW, boxH),
        const Radius.circular(8),
      ),
      Paint()..color = AppColors.secondary,
    );
    tip.paint(canvas, Offset(boxX + 9, boxY + 6));
  }

  @override
  bool shouldRepaint(covariant _AreaChartPainter old) =>
      old.progress != progress ||
      old.hovered != hovered ||
      old.values != values ||
      old.color != color;
}

class RankedBarDatum {
  const RankedBarDatum({
    required this.label,
    required this.value,
    required this.valueLabel,
    this.caption,
  });

  final String label;
  final double value;
  final String valueLabel;
  final String? caption;
}

class AppRankedBars extends StatelessWidget {
  const AppRankedBars({
    super.key,
    required this.data,
    this.color = AppColors.primary,
  });

  final List<RankedBarDatum> data;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final maxValue = data.fold<double>(0, (m, d) => math.max(m, d.value));
    return Column(
      children: [
        for (var i = 0; i < data.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        data[i].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.label,
                      ),
                    ),
                    Text(data[i].valueLabel, style: AppFonts.label),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(
                      begin: 0,
                      end: maxValue <= 0 ? 0 : data[i].value / maxValue,
                    ),
                    duration: reduced
                        ? Duration.zero
                        : Duration(milliseconds: 600 + i * 90),
                    curve: Curves.easeOutCubic,
                    builder: (context, fraction, _) => LinearProgressIndicator(
                      value: fraction,
                      minHeight: 8,
                      backgroundColor: AppColors.surfaceMuted,
                      valueColor: AlwaysStoppedAnimation(color),
                    ),
                  ),
                ),
                if (data[i].caption != null) ...[
                  const SizedBox(height: 3),
                  Text(data[i].caption!, style: AppFonts.hint),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
