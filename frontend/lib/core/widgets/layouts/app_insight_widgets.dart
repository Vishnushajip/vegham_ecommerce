import 'package:flutter/material.dart';

import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_tokens.dart';
import '../../utils/formatters.dart';
import '../icons/app_icon.dart';
import 'app_layout_widgets.dart';

class AppKpiCard extends StatelessWidget {
  const AppKpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.format,
    required this.icon,
    required this.color,
    required this.background,
    this.badge,
    this.badgePositive,
    this.onTap,
  });

  final String label;
  final double value;
  final String Function(double value) format;
  final AppIconData icon;
  final Color color;
  final Color background;
  final String? badge;
  final bool? badgePositive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final reduced = AppMotion.reduced(context);
    final trendColor = badgePositive == null
        ? AppColors.textSecondary
        : (badgePositive! ? AppColors.success : AppColors.error);
    final trendIcon = badgePositive == null
        ? null
        : (badgePositive! ? AppIcons.sortUp : AppIcons.sortDown);
    final bubble = isMobile ? 34.0 : 40.0;

    final content = Padding(
      padding: EdgeInsets.all(isMobile ? AppSpacing.sm + 2 : AppSpacing.md + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: bubble,
                height: bubble,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(bubble * 0.32),
                ),
                child: AppIcon(icon, size: bubble * 0.52, color: color),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.note.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: isMobile ? AppSpacing.sm : AppSpacing.md),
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
                fontSize: isMobile ? 21 : 26,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          if (badge == null)
            Text(' ', style: AppFonts.hint)
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: badgePositive == null
                    ? AppColors.surfaceMuted
                    : trendColor.withValues(alpha: 0.1),
                borderRadius: AppRadius.pillAll,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (trendIcon != null) ...[
                    AppIcon(trendIcon, size: 12, color: trendColor),
                    const SizedBox(width: 3),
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
            ),
        ],
      ),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        boxShadow: AppColors.softShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.lgAll,
          child: content,
        ),
      ),
    );
  }
}

class AppKpiGrid extends StatelessWidget {
  const AppKpiGrid({super.key, required this.cards});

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

class AppSectionCard extends StatelessWidget {
  const AppSectionCard({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
    this.icon,
    this.tone = AppTone.mint,
    this.padding,
  });

  final String title;
  final String? subtitle;
  final Widget? action;
  final AppIconData? icon;
  final AppTone tone;
  final EdgeInsetsGeometry? padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    return Container(
      padding:
          padding ?? EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                AppIconBubble(icon: icon!, tone: tone, size: 36),
                const SizedBox(width: AppSpacing.sm),
              ],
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

class AppTwoColumn extends StatelessWidget {
  const AppTwoColumn({
    super.key,
    required this.primary,
    required this.secondary,
    this.primaryFlex = 6,
    this.secondaryFlex = 5,
    this.breakpoint = 900,
    this.equalHeight = false,
  });

  final Widget primary;
  final Widget secondary;
  final int primaryFlex;
  final int secondaryFlex;
  final double breakpoint;
  final bool equalHeight;

  @override
  Widget build(BuildContext context) {
    final gap = AppBreakpoints.isMobile(context)
        ? AppSpacing.sm
        : AppSpacing.md;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          final row = Row(
            crossAxisAlignment: equalHeight
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.start,
            children: [
              Expanded(flex: primaryFlex, child: primary),
              SizedBox(width: gap),
              Expanded(flex: secondaryFlex, child: secondary),
            ],
          );
          return equalHeight ? IntrinsicHeight(child: row) : row;
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            primary,
            SizedBox(height: gap),
            secondary,
          ],
        );
      },
    );
  }
}

class AppNoDataMessage extends StatelessWidget {
  const AppNoDataMessage({
    super.key,
    this.message = 'No sales in this period.',
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        children: [
          const AppIcon(AppIcons.empty, size: 40),
          const SizedBox(height: AppSpacing.xs),
          Text(message, textAlign: TextAlign.center, style: AppFonts.note),
        ],
      ),
    );
  }
}

class AppGradientPanel extends StatelessWidget {
  const AppGradientPanel({
    super.key,
    required this.gradient,
    required this.child,
    this.onTap,
  });

  final Gradient gradient;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    return AppCard(
      gradient: gradient,
      onTap: onTap,
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 112),
        child: child,
      ),
    );
  }
}

class AppGlassBubble extends StatelessWidget {
  const AppGlassBubble({super.key, required this.icon});

  final AppIconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.onDarkSubtle,
        borderRadius: BorderRadius.circular(14),
      ),
      child: AppIcon(icon, size: 24),
    );
  }
}

class AppGlassPill extends StatelessWidget {
  const AppGlassPill({super.key, required this.label, this.icon});

  final String label;
  final AppIconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.onDarkSubtle,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            AppIcon(icon!, size: 12, color: AppColors.textOnPrimary),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.hint.copyWith(
                color: AppColors.textOnPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AppHeroFigure {
  const AppHeroFigure({required this.label, required this.value});

  final String label;
  final String value;
}

class AppSalesHero extends StatelessWidget {
  const AppSalesHero({
    super.key,
    required this.label,
    required this.amount,
    required this.trendLabel,
    this.trendIcon,
    this.figures = const [],
    this.icon = AppIcons.sales,
    this.onTap,
  });

  final String label;
  final double amount;
  final String trendLabel;
  final AppIconData? trendIcon;
  final List<AppHeroFigure> figures;
  final AppIconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final reduced = AppMotion.reduced(context);
    return AppGradientPanel(
      gradient: AppColors.heroGradient,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppGlassBubble(icon: icon),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 2,
                      style: AppFonts.note.copyWith(
                        color: AppColors.onDarkMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (onTap != null)
                    const AppIcon(
                      AppIcons.chevronRight,
                      size: 18,
                      color: AppColors.textOnPrimary,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: amount),
                duration: reduced ? Duration.zero : AppMotion.counter,
                curve: AppMotion.enter,
                builder: (context, value, _) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    AppFormatters.price(value.round()),
                    style: AppFonts.display.copyWith(
                      color: AppColors.textOnPrimary,
                      fontSize: 34,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              AppGlassPill(label: trendLabel, icon: trendIcon),
            ],
          ),
          if (figures.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.lg,
              runSpacing: AppSpacing.sm,
              children: [
                for (final figure in figures)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        figure.value,
                        style: AppFonts.sectionTitle.copyWith(
                          color: AppColors.textOnPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        figure.label,
                        style: AppFonts.hint.copyWith(
                          color: AppColors.onDarkMuted,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class AppGlanceItem {
  const AppGlanceItem({
    required this.icon,
    required this.tone,
    required this.label,
    required this.value,
    this.caption,
  });

  final AppIconData icon;
  final AppTone tone;
  final String label;
  final String value;
  final String? caption;
}

class AppGlanceList extends StatelessWidget {
  const AppGlanceList({super.key, required this.items});

  final List<AppGlanceItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Divider(height: AppSpacing.lg),
          Row(
            children: [
              AppIconBubble(icon: items[i].icon, tone: items[i].tone, size: 42),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      items[i].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.note.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (items[i].caption != null)
                      Text(
                        items[i].caption!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.hint,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                items[i].value,
                style: AppFonts.sectionTitle.copyWith(
                  color: items[i].tone.foreground,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

String changeBadge(double? percent) =>
    percent == null ? 'New' : '${AppFormatters.percentChange(percent)} vs prev';
