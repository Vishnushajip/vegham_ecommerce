import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../config/app_config.dart';
import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_tokens.dart';

class AppResponsiveGrid extends StatelessWidget {
  const AppResponsiveGrid({
    super.key,
    required this.children,
    this.minItemWidth = 280,
    this.maxColumns = 4,
    this.spacing,
  });

  final List<Widget> children;
  final double minItemWidth;
  final int maxColumns;
  final double? spacing;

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
    this.inlineTrailingOnMobile = false,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool inlineTrailingOnMobile;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final headingBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppFonts.title),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: AppFonts.subtitle),
        ],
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
    this.placeholderIcon = Icons.storefront_outlined,
  });

  final String? storagePath;
  final Uint8List? memoryBytes;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final IconData placeholderIcon;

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
          errorBuilder: (_, __, ___) => _placeholder(),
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
    return Container(
      width: width,
      height: height,
      color: AppColors.surfaceMuted,
      alignment: Alignment.center,
      child: Icon(placeholderIcon, color: AppColors.textMuted, size: 28),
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
