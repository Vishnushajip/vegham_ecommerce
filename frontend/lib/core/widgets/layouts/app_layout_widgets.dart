import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_tokens.dart';

import '../icons/app_icon.dart';

class AppResponsiveGrid extends StatelessWidget {
  const AppResponsiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 280,
    this.maxColumns = 4,
    this.spacing,
    this.equalHeightRows = false,
  });

  final List<Widget> children;
  final double minItemWidth;
  final int maxColumns;
  final double? spacing;
  final bool equalHeightRows;

  @override
  Widget build(BuildContext context) {
    final gap =
        spacing ??
        (AppBreakpoints.isMobile(context) ? AppSpacing.sm : AppSpacing.md);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = ((width + gap) / (minItemWidth + gap)).floor().clamp(
          1,
          maxColumns,
        );
        final itemWidth = (width - gap * (columns - 1)) / columns;
        if (equalHeightRows && columns > 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (
                var start = 0;
                start < children.length;
                start += columns
              ) ...[
                if (start > 0) SizedBox(height: gap),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = start; i < start + columns; i++) ...[
                        if (i > start) SizedBox(width: gap),
                        SizedBox(
                          width: itemWidth,
                          child: i < children.length ? children[i] : null,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          );
        }
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final child in children)
              SizedBox(width: itemWidth, child: child),
          ],
        );
      },
    );
  }
}

class AppFieldPair extends StatelessWidget {
  const AppFieldPair({
    super.key,
    required this.first,
    required this.second,
    this.stackBelow = 440,
  });

  final Widget first;
  final Widget second;
  final double stackBelow;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < stackBelow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              first,
              if (second is! SizedBox) ...[
                const SizedBox(height: AppSpacing.md),
                second,
              ],
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

class AppContentContainer extends StatelessWidget {
  const AppContentContainer({
    super.key,
    required this.child,
    this.maxWidth = AppBreakpoints.contentMaxWidth,
    this.innerMaxWidth,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final double? innerMaxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final horizontal = AppBreakpoints.horizontalPadding(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding:
              padding ??
              EdgeInsets.symmetric(
                horizontal: horizontal,
                vertical: AppSpacing.md,
              ),
          child: innerMaxWidth == null
              ? child
              : Container(
                  width: double.infinity,
                  alignment: Alignment.topLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: innerMaxWidth!),
                    child: child,
                  ),
                ),
        ),
      ),
    );
  }
}

class AppPageHeader extends StatelessWidget {
  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.icon,
    this.tone = AppTone.mint,
    this.inlineTrailingOnMobile = false,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final AppIconData? icon;
  final AppTone tone;
  final bool inlineTrailingOnMobile;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final titleStyle = isMobile
        ? AppFonts.title.copyWith(fontSize: 22)
        : AppFonts.title;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: titleStyle),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: AppFonts.subtitle),
        ],
      ],
    );
    final headingBlock = icon == null
        ? text
        : Row(
            children: [
              AppIconBubble(icon: icon!, tone: tone, size: isMobile ? 44 : 50),
              const SizedBox(width: AppSpacing.sm),
              Flexible(child: text),
            ],
          );

    if (isMobile && trailing != null && !inlineTrailingOnMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          headingBlock,
          const SizedBox(height: AppSpacing.sm),
          trailing!,
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: headingBlock),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.md),
          trailing!,
        ],
      ],
    );
  }
}

class AppCachedImage extends StatelessWidget {
  const AppCachedImage({
    super.key,
    this.storagePath,
    this.memoryBytes,
    this.width,
    this.height,
    this.borderRadius,
    this.placeholderIcon = AppIcons.shop,
  });

  final String? storagePath;
  final Uint8List? memoryBytes;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final AppIconData placeholderIcon;

  String? _resolveUrl() {
    if (storagePath == null || storagePath!.isEmpty) {
      return null;
    }
    if (storagePath!.startsWith('http://') ||
        storagePath!.startsWith('https://')) {
      return storagePath;
    }
    final encoded = Uri.encodeQueryComponent(storagePath!);
    return '${AppConfig.apiBaseUrl}/uploads/file?path=$encoded';
  }

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? AppRadius.mdAll;
    Widget content;

    if (memoryBytes != null) {
      content = Image.memory(
        memoryBytes!,
        width: width,
        height: height,
        fit: BoxFit.cover,
      );
    } else {
      final url = _resolveUrl();
      if (url == null) {
        content = _placeholder();
      } else {
        content = Image.network(
          url,
          width: width,
          height: height,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _placeholder(),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return _placeholder();
          },
        );
      }
    }

    return ClipRRect(
      borderRadius: radius,
      child: SizedBox(width: width, height: height, child: content),
    );
  }

  Widget _placeholder() {
    final dimension = [width, height].whereType<double>().fold<double>(
      56,
      (smallest, value) => value < smallest ? value : smallest,
    );
    return Container(
      width: width,
      height: height,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.surfaceMuted, AppColors.backgroundTint],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      alignment: Alignment.center,
      child: AppIcon(placeholderIcon, size: (dimension * 0.5).clamp(16, 44)),
    );
  }
}

class AppCard extends StatefulWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color = AppColors.surface,
    this.radius,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final BorderRadius? radius;
  final Gradient? gradient;

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final radius = widget.radius ?? AppRadius.lgAll;
    final interactive = widget.onTap != null;
    final lifted = interactive && _hovered;
    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.state),
      curve: AppMotion.enter,
      transform: Matrix4.translationValues(0, lifted ? -3 : 0, 0),
      decoration: BoxDecoration(
        color: widget.gradient == null ? widget.color : null,
        gradient: widget.gradient,
        borderRadius: radius,
        boxShadow: lifted ? AppColors.raisedShadow : AppColors.softShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          hoverColor: widget.gradient != null
              ? AppColors.textOnPrimary.withValues(alpha: 0.08)
              : null,
          splashColor: widget.gradient != null
              ? AppColors.textOnPrimary.withValues(alpha: 0.14)
              : null,
          onTap: widget.onTap,
          onHover: interactive
              ? (value) => setState(() => _hovered = value)
              : null,
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    );
  }
}

class AppBrandMark extends StatelessWidget {
  const AppBrandMark({super.key, this.size = 36, this.showTitle = true});

  final double size;
  final bool showTitle;

  @override
  Widget build(BuildContext context) {
    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.22),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Image.asset(
          'assets/images/vegham_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );

    if (!showTitle) {
      return mark;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: AppSpacing.xs),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppConfig.appName,
              style: AppFonts.heading.copyWith(height: 1.1),
            ),
            Text(
              'Delivery',
              style: AppFonts.hint.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                height: 1.1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class AppRefreshIndicator extends StatelessWidget {
  const AppRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surface,
      onRefresh: onRefresh,
      child: child,
    );
  }
}
