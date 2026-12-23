import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_tokens.dart';
import '../buttons/app_button.dart';
import '../icons/app_icon.dart';
import '../loaders/app_loading.dart';

class _BaseStateView extends StatelessWidget {
  const _BaseStateView({
    required this.icon,
    required this.tone,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
  });

  final AppIconData icon;
  final AppTone tone;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final AppIconData? actionIcon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: AppMotion.of(context, AppMotion.content),
            curve: AppMotion.emphasized,
            builder: (context, value, child) => Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, 12 * (1 - value)),
                child: child,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [tone.surface, tone.surface.withValues(alpha: 0)],
                      stops: const [0.55, 1],
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      boxShadow: AppColors.softShadow,
                    ),
                    alignment: Alignment.center,
                    child: AppIcon(icon, size: 44),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  title,
                  style: AppFonts.sectionTitle.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  message,
                  style: AppFonts.note.copyWith(height: 1.5),
                  textAlign: TextAlign.center,
                ),
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: actionLabel!,
                    icon: actionIcon,
                    onPressed: onAction,
                  ),
                ],
              ],
            ),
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
    this.icon = AppIcons.empty,
    this.actionLabel,
    this.onAction,
    this.actionIcon,
  });

  final String title;
  final String message;
  final AppIconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final AppIconData? actionIcon;

  @override
  Widget build(BuildContext context) {
    return _BaseStateView(
      icon: icon,
      tone: AppTone.mint,
      title: title,
      message: message,
      actionLabel: actionLabel,
      onAction: onAction,
      actionIcon: actionIcon,
    );
  }
}

class AppError extends StatelessWidget {
  const AppError({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    this.retryLabel = 'Try again',
    this.onRetry,
  });

  final String title;
  final String message;
  final String retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return _BaseStateView(
      icon: AppIcons.error,
      tone: AppTone.rose,
      title: title,
      message: message,
      actionLabel: onRetry != null ? retryLabel : null,
      onAction: onRetry,
      actionIcon: AppIcons.refresh,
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
      icon: AppIcons.success,
      tone: AppTone.mint,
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
      icon: AppIcons.offline,
      tone: AppTone.amber,
      title: 'No internet connection',
      message: 'Check your network connection and try again.',
      actionLabel: onRetry != null ? 'Try again' : null,
      onAction: onRetry,
      actionIcon: AppIcons.refresh,
    );
  }
}

class AppSlowInternetBanner extends StatelessWidget {
  const AppSlowInternetBanner({
    super.key,
    this.message = 'Slow network. Things may take a little longer to load.',
    this.isOffline = false,
    this.onRetry,
  });

  final String message;
  final bool isOffline;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final tone = isOffline ? AppTone.rose : AppTone.amber;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        0,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: tone.surface,
          borderRadius: AppRadius.mdAll,
        ),
        child: Row(
          children: [
            AppIcon(
              isOffline ? AppIcons.offline : AppIcons.slowNetwork,
              size: 20,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                isOffline
                    ? 'You are offline. Showing saved data where available.'
                    : message,
                style: AppFonts.hint.copyWith(color: tone.foreground),
              ),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                child: Text(
                  'Retry',
                  style: AppFonts.hint.copyWith(
                    color: tone.foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AppPaginationLoader extends StatelessWidget {
  const AppPaginationLoader({super.key, this.hasError = false, this.onRetry});

  final bool hasError;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (hasError) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Center(
          child: AppButton(
            label: 'Couldn\'t load more. Retry',
            icon: AppIcons.refresh,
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
    this.showDot = true,
  });

  final String label;
  final AppBadgeTone tone;
  final bool showDot;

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
      decoration: BoxDecoration(color: bg, borderRadius: AppRadius.pillAll),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.hint.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
