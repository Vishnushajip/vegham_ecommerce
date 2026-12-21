import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_tokens.dart';
import '../buttons/app_button.dart';
import '../loaders/app_loading.dart';

class _BaseStateView extends StatelessWidget {
  const _BaseStateView({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: iconColor),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                title,
                style: AppFonts.sectionTitle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                message,
                style: AppFonts.bodySmall,
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AppSpacing.lg),
                AppButton(label: actionLabel!, onPressed: onAction),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class AppEmpty extends StatelessWidget {
  const AppEmpty({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return _BaseStateView(
      icon: icon,
      iconColor: AppColors.primary,
      iconBg: AppColors.primarySurface,
      title: title,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}

class AppError extends StatelessWidget {
  const AppError({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    this.retryLabel = 'Retry',
    this.onRetry,
  });

  final String title;
  final String message;
  final String retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return _BaseStateView(
      icon: Icons.error_outline_rounded,
      iconColor: AppColors.error,
      iconBg: AppColors.errorSurface,
      title: title,
      message: message,
      actionLabel: onRetry != null ? retryLabel : null,
      onAction: onRetry,
    );
  }
}

class AppSuccess extends StatelessWidget {
  const AppSuccess({
    super.key,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return _BaseStateView(
      icon: Icons.check_circle_outline_rounded,
      iconColor: AppColors.success,
      iconBg: AppColors.successSurface,
      title: title,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }
}

class AppNoInternet extends StatelessWidget {
  const AppNoInternet({super.key, this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return _BaseStateView(
      icon: Icons.wifi_off_rounded,
      iconColor: AppColors.warning,
      iconBg: AppColors.warningSurface,
      title: 'No internet connection',
      message: 'Please check your network connection and try again.',
      actionLabel: onRetry != null ? 'Retry' : null,
      onAction: onRetry,
    );
  }
}

class AppSlowInternetBanner extends StatelessWidget {
  const AppSlowInternetBanner({
    super.key,
    this.message = 'Slow network detected. Requests may take a little longer.',
    this.isOffline = false,
    this.onRetry,
  });

  final String message;
  final bool isOffline;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final bg = isOffline ? AppColors.errorSurface : AppColors.warningSurface;
    final fg = isOffline ? AppColors.error : AppColors.warning;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      color: bg,
      child: Row(
        children: [
          Icon(
            isOffline ? Icons.wifi_off_rounded : Icons.network_check_rounded,
            size: 16,
            color: fg,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              isOffline
                  ? 'You are offline. Showing cached data where available.'
                  : message,
              style: AppFonts.caption.copyWith(color: fg),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text(
                'Retry',
                style: AppFonts.caption.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AppPaginationLoader extends StatelessWidget {
  const AppPaginationLoader({
    super.key,
    this.hasError = false,
    this.onRetry,
  });

  final bool hasError;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (hasError) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Center(
          child: AppButton(
            label: 'Load more failed — Retry',
            variant: AppButtonVariant.outlined,
            onPressed: onRetry,
          ),
        ),
      );
    }
    return const AppLoading(
      mode: AppLoadingMode.pagination,
      label: 'Loading more...',
    );
  }
}

enum AppBadgeTone { success, warning, error, info, neutral }

class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    required this.tone,
  });

  final String label;
  final AppBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      AppBadgeTone.success => (AppColors.successSurface, AppColors.success),
      AppBadgeTone.warning => (AppColors.warningSurface, AppColors.warning),
      AppBadgeTone.error => (AppColors.errorSurface, AppColors.error),
      AppBadgeTone.info => (AppColors.infoSurface, AppColors.info),
      AppBadgeTone.neutral => (AppColors.surfaceMuted, AppColors.textSecondary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppFonts.caption.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
