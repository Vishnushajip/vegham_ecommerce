import 'package:flutter/material.dart';

import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_tokens.dart';
import '../loaders/app_loading.dart';

enum AppButtonVariant { primary, secondary, outlined, danger, ghost }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expandOnMobile = false,
    this.maxWidth,
    this.height = 44,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool expandOnMobile;
  final double? maxWidth;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final isDisabled = onPressed == null || isLoading;

    final (bg, fg, borderSide) = switch (variant) {
      AppButtonVariant.primary => (
        AppColors.primary,
        AppColors.textOnPrimary,
        BorderSide.none,
      ),
      AppButtonVariant.secondary => (
        AppColors.secondary,
        AppColors.textOnPrimary,
        BorderSide.none,
      ),
      AppButtonVariant.outlined => (
        AppColors.surface,
        AppColors.textPrimary,
        const BorderSide(color: AppColors.border),
      ),
      AppButtonVariant.danger => (
        AppColors.error,
        AppColors.textOnPrimary,
        BorderSide.none,
      ),
      AppButtonVariant.ghost => (
        Colors.transparent,
        AppColors.primary,
        BorderSide.none,
      ),
    };

    final child = isLoading
        ? AppLoading(
            mode: AppLoadingMode.button,
            color:
                variant == AppButtonVariant.outlined ||
                    variant == AppButtonVariant.ghost
                ? fg
                : AppColors.textOnPrimary,
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 18,
                  color: isDisabled ? AppColors.textMuted : fg,
                ),
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.button.copyWith(
                    color: isDisabled ? AppColors.textMuted : fg,
                  ),
                ),
              ),
            ],
          );

    final button = SizedBox(
      height: height,
      width: (isMobile && expandOnMobile) ? double.infinity : null,
      child: Material(
        color: isDisabled && variant != AppButtonVariant.ghost
            ? AppColors.disabledBackground
            : bg,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: isDisabled && variant == AppButtonVariant.outlined
              ? const BorderSide(color: AppColors.border)
              : borderSide,
        ),
        child: InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: isDisabled ? null : onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Center(widthFactor: 1, child: child),
          ),
        ),
      ),
    );

    if (!isMobile || !expandOnMobile) {
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? AppBreakpoints.buttonMaxWidthDesktop,
        ),
        child: button,
      );
    }
    return button;
  }
}

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.color,
    this.backgroundColor,
    this.size = 38,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? color;
  final Color? backgroundColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final btn = SizedBox(
      width: size,
      height: size,
      child: Material(
        color: backgroundColor ?? AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.smAll,
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: AppRadius.smAll,
          onTap: onPressed,
          child: Icon(
            icon,
            size: 18,
            color: onPressed == null
                ? AppColors.disabled
                : (color ?? AppColors.icon),
          ),
        ),
      ),
    );
    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(message: tooltip!, child: btn);
    }
    return btn;
  }
}
