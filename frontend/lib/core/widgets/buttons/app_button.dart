import 'package:flutter/material.dart';

import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_tokens.dart';
import '../icons/app_icon.dart';
import '../loaders/app_loading.dart';

enum AppButtonVariant {
  primary,
  secondary,
  outlined,
  danger,
  dangerSoft,
  ghost,
}

class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expandOnMobile = false,
    this.expand = false,
    this.maxWidth,
    this.height = 46,
  });

  static const double contentInset = 20;
  static const double iconSize = 18;
  static const double iconGap = AppSpacing.xs;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppIconData? icon;
  final bool isLoading;
  final bool expandOnMobile;
  final bool expand;
  final double? maxWidth;
  final double height;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class AppFittedButton extends StatelessWidget {
  const AppFittedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.shortLabel,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.height = 46,
  });

  static const double _borderAndRounding = 4;

  final String label;
  final String? shortLabel;
  final VoidCallback? onPressed;
  final AppIconData? icon;
  final AppButtonVariant variant;
  final bool isLoading;
  final double height;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    double widthOf(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: AppFonts.button),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final room =
            constraints.maxWidth -
            AppButton.contentInset * 2 -
            _borderAndRounding;
        final fullWidth = widthOf(label);
        final useShort = shortLabel != null && fullWidth > room;
        final text = useShort ? shortLabel! : label;
        final textWidth = useShort ? widthOf(text) : fullWidth;
        final showIcon =
            icon != null &&
            textWidth + AppButton.iconSize + AppButton.iconGap <= room;
        return AppButton(
          label: text,
          icon: showIcon ? icon : null,
          variant: variant,
          isLoading: isLoading,
          height: height,
          expand: constraints.hasBoundedWidth,
          onPressed: onPressed,
        );
      },
    );
  }
}

class _AppButtonState extends State<AppButton> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _filled =>
      widget.variant == AppButtonVariant.primary ||
      widget.variant == AppButtonVariant.danger;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final isDisabled = widget.onPressed == null || widget.isLoading;
    final variant = widget.variant;

    final (
      Color fg,
      Color? bg,
      Gradient? gradient,
      BorderSide side,
    ) = switch (variant) {
      AppButtonVariant.primary => (
        AppColors.textOnPrimary,
        null,
        AppColors.buttonGradient,
        BorderSide.none,
      ),
      AppButtonVariant.danger => (
        AppColors.textOnPrimary,
        null,
        AppColors.dangerGradient,
        BorderSide.none,
      ),
      AppButtonVariant.secondary => (
        AppColors.primaryDark,
        _hovered ? AppColors.primarySoft : AppColors.primarySurface,
        null,
        BorderSide.none,
      ),
      AppButtonVariant.dangerSoft => (
        AppColors.error,
        _hovered ? AppColors.errorSurfaceHover : AppColors.errorSurface,
        null,
        BorderSide.none,
      ),
      AppButtonVariant.outlined => (
        AppColors.textPrimary,
        _hovered ? AppColors.hover : AppColors.surface,
        null,
        const BorderSide(color: AppColors.border),
      ),
      AppButtonVariant.ghost => (
        AppColors.primary,
        _hovered ? AppColors.primarySurface : Colors.transparent,
        null,
        BorderSide.none,
      ),
    };

    final foreground = isDisabled ? AppColors.textMuted : fg;
    final content = widget.isLoading
        ? AppLoading(
            mode: AppLoadingMode.button,
            color: _filled ? AppColors.textOnPrimary : fg,
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                AppIcon(
                  widget.icon!,
                  size: AppButton.iconSize,
                  monochrome: _filled || isDisabled,
                  color: foreground,
                ),
                const SizedBox(width: AppButton.iconGap),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.button.copyWith(color: foreground),
                ),
              ),
            ],
          );

    final showShadow = _filled && !isDisabled;
    final decoration = BoxDecoration(
      color: isDisabled
          ? (variant == AppButtonVariant.ghost
                ? Colors.transparent
                : AppColors.disabledBackground)
          : bg,
      gradient: isDisabled ? null : gradient,
      borderRadius: AppRadius.mdAll,
      border: side == BorderSide.none ? null : Border.fromBorderSide(side),
      boxShadow: showShadow
          ? (variant == AppButtonVariant.danger
                ? AppColors.dangerShadow
                : AppColors.primaryShadow)
          : null,
    );

    final expanded = widget.expand || (isMobile && widget.expandOnMobile);
    final duration = AppMotion.of(context, AppMotion.hover);

    Widget button = AnimatedScale(
      scale: _pressed && !isDisabled ? 0.97 : 1,
      duration: duration,
      child: AnimatedContainer(
        duration: duration,
        curve: AppMotion.enter,
        height: widget.height,
        width: expanded ? double.infinity : null,
        transform: Matrix4.translationValues(
          0,
          _hovered && showShadow ? -1.5 : 0,
          0,
        ),
        decoration: decoration,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: AppRadius.mdAll,
            onTap: isDisabled ? null : widget.onPressed,
            onHover: (value) => setState(() => _hovered = value),
            onHighlightChanged: (value) => setState(() => _pressed = value),
            splashColor: _filled
                ? Colors.white.withValues(alpha: 0.18)
                : AppColors.primary.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppButton.contentInset,
              ),
              child: Center(widthFactor: 1, child: content),
            ),
          ),
        ),
      ),
    );

    if (!expanded) {
      button = ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: widget.maxWidth ?? AppBreakpoints.buttonMaxWidthDesktop,
        ),
        child: button,
      );
    }
    return Semantics(button: true, enabled: !isDisabled, child: button);
  }
}

class AppIconButton extends StatefulWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.color,
    this.backgroundColor,
    this.size = 40,
    this.monochrome = false,
  });

  final AppIconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? color;
  final Color? backgroundColor;
  final double size;
  final bool monochrome;

  @override
  State<AppIconButton> createState() => _AppIconButtonState();
}

class _AppIconButtonState extends State<AppIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null;
    final radius = BorderRadius.circular(widget.size * 0.34);
    final background =
        widget.backgroundColor ??
        (_hovered ? AppColors.hover : AppColors.surface);
    final btn = AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.hover),
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: radius,
        border: widget.backgroundColor == null
            ? Border.all(color: AppColors.border)
            : null,
        boxShadow: _hovered && !disabled ? AppColors.softShadow : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: widget.onPressed,
          onHover: (value) => setState(() => _hovered = value),
          child: Center(
            child: Opacity(
              opacity: disabled ? 0.45 : 1,
              child: AppIcon(
                widget.icon,
                size: widget.size * 0.48,
                monochrome: widget.monochrome,
                color: widget.color ?? AppColors.icon,
              ),
            ),
          ),
        ),
      ),
    );
    final semantic = Semantics(
      button: true,
      enabled: !disabled,
      label: widget.tooltip,
      child: btn,
    );
    if (widget.tooltip != null && widget.tooltip!.isNotEmpty) {
      return Tooltip(message: widget.tooltip!, child: semantic);
    }
    return semantic;
  }
}
