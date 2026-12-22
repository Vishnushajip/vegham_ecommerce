import 'package:flutter/material.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';

class ShopKpiCard extends StatelessWidget {
  const ShopKpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.format,
    required this.icon,
    required this.color,
    required this.background,
    this.badge,
    this.badgePositive,
  });

  final String label;
  final double value;
  final String Function(double value) format;
  final IconData icon;
  final Color color;
  final Color background;
  final String? badge;
  final bool? badgePositive;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final trendColor = badgePositive == null
        ? AppColors.textSecondary
        : (badgePositive! ? AppColors.success : AppColors.error);
    final trendIcon = badgePositive == null
        ? null
        : (badgePositive!
              ? Icons.arrow_upward_rounded
              : Icons.arrow_downward_rounded);

    return Container(
      padding: EdgeInsets.all(isMobile ? AppSpacing.sm + 2 : AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.note.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: AppRadius.mdAll,
                ),
                child: Icon(icon, size: 17, color: color),
              ),
            ],
          ),
          SizedBox(height: isMobile ? AppSpacing.xs : AppSpacing.sm),
          TweenAnimationBuilder<double>(
            key: ValueKey(value),
            tween: Tween(begin: 0, end: value),
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, animated, _) => Text(
              format(animated),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.metricValue.copyWith(
                fontSize: isMobile ? 21 : 24,
              ),
            ),
          ),
          const SizedBox(height: 4),
          if (badge == null)
            Text(' ', style: AppFonts.hint)
          else
            Row(
              children: [
                if (trendIcon != null) ...[
                  Icon(trendIcon, size: 13, color: trendColor),
                  const SizedBox(width: 2),
                ],
                Flexible(
                  child: Text(
                    badge!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.hint.copyWith(
                      color: trendColor,
                      fontWeight: badgePositive == null
                          ? FontWeight.w500
                          : FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class ShopKpiGrid extends StatelessWidget {
  const ShopKpiGrid({super.key, required this.cards});

  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1240
            ? cards.length.clamp(1, 6)
            : width >= 640
            ? (cards.length % 3 == 0 ? 3 : 4).clamp(1, cards.length)
            : 2;
        final spacing = AppBreakpoints.isMobile(context)
            ? AppSpacing.sm
            : AppSpacing.md;
        final cardWidth = (width - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards) SizedBox(width: cardWidth, child: card),
          ],
        );
      },
    );
  }
}

class ShopSectionCard extends StatelessWidget {
  const ShopSectionCard({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppFonts.sectionTitle),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: AppFonts.hint),
                    ],
                  ],
                ),
              ),
              if (action != null)
                TextButtonTheme(
                  data: TextButtonThemeData(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ).merge(TextButtonTheme.of(context).style),
                  ),
                  child: action!,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class ShopTwoColumn extends StatelessWidget {
  const ShopTwoColumn({
    super.key,
    required this.primary,
    required this.secondary,
    this.primaryFlex = 6,
    this.secondaryFlex = 5,
  });

  final Widget primary;
  final Widget secondary;
  final int primaryFlex;
  final int secondaryFlex;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 900) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: primaryFlex, child: primary),
              const SizedBox(width: AppSpacing.md),
              Expanded(flex: secondaryFlex, child: secondary),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            primary,
            const SizedBox(height: AppSpacing.md),
            secondary,
          ],
        );
      },
    );
  }
}

Color paymentColor(String method) {
  return switch (method) {
    'UPI' => AppColors.primary,
    'CARD' => AppColors.info,
    _ => AppColors.accent,
  };
}

String changeBadge(double? percent) =>
    percent == null ? 'New' : '${AppFormatters.percentChange(percent)} vs prev';
