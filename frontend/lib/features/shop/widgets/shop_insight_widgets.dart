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
    final badgeColor = badgePositive == null
        ? color
        : (badgePositive! ? AppColors.success : AppColors.error);
    final badgeBackground = badgePositive == null
        ? background
        : (badgePositive! ? AppColors.successSurface : AppColors.errorSurface);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 3,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withValues(alpha: 0.3)],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isMobile ? AppSpacing.sm : AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: background,
                        borderRadius: AppRadius.mdAll,
                      ),
                      child: Icon(icon, size: 20, color: color),
                    ),
                    const Spacer(),
                    if (badge != null)
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBackground,
                            borderRadius: AppRadius.pillAll,
                          ),
                          child: Text(
                            badge!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.hint.copyWith(
                              fontSize: 10.5,
                              color: badgeColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                TweenAnimationBuilder<double>(
                  key: ValueKey(value),
                  tween: Tween(begin: 0, end: value),
                  duration: reduced
                      ? Duration.zero
                      : const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, animated, _) => Text(
                    format(animated),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.metricValue.copyWith(
                      fontSize: isMobile ? 22 : 26,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.note,
                ),
              ],
            ),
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
        final columns = width >= 1100
            ? cards.length.clamp(1, 6)
            : width >= 700
            ? 3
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
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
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
                    if (subtitle != null) Text(subtitle!, style: AppFonts.note),
                  ],
                ),
              ),
              ?action,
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
