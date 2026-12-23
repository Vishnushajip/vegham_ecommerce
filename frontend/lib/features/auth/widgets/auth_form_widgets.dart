import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/icons/app_icon.dart';
import 'auth_scaffold.dart';

class AuthFormHeader extends StatelessWidget {
  const AuthFormHeader({
    super.key,
    required this.badgeIcon,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
  });

  final AppIconData badgeIcon;
  final String badgeLabel;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AuthReveal(
          index: 0,
          child: Container(
            padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: AppRadius.pillAll,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: AppIcon(badgeIcon, size: 15),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  badgeLabel,
                  style: AppFonts.style(
                    size: 12.5,
                    weight: FontWeight.w700,
                    color: AppColors.primaryDark,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md + AppSpacing.xxs),
        AuthReveal(
          index: 1,
          child: Text(
            title,
            style: AppFonts.style(
              size: 30,
              weight: FontWeight.w800,
              height: 1.15,
              letterSpacing: -0.9,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        AuthReveal(
          index: 2,
          child: Text(
            subtitle,
            style: AppFonts.style(
              size: 14.5,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

enum AuthBannerTone { notice, error }

class AuthBanner extends StatelessWidget {
  const AuthBanner({super.key, required this.message, required this.tone});

  final String message;
  final AuthBannerTone tone;

  @override
  Widget build(BuildContext context) {
    final (icon, background, foreground) = switch (tone) {
      AuthBannerTone.notice => (
        AppIcons.info,
        AppColors.warningSurface,
        AppColors.warning,
      ),
      AuthBannerTone.error => (
        AppIcons.error,
        AppColors.errorSurface,
        AppColors.error,
      ),
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: AppIcon(icon, size: 16, color: foreground),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                message,
                style: AppFonts.style(
                  size: 13.5,
                  weight: FontWeight.w500,
                  color: foreground,
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AuthBanners extends StatelessWidget {
  const AuthBanners({super.key, this.notice, this.error});

  final String? notice;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: AppMotion.of(context, AppMotion.state),
      curve: AppMotion.enter,
      alignment: Alignment.topCenter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (notice != null) ...[
            const SizedBox(height: AppSpacing.md),
            AuthBanner(message: notice!, tone: AuthBannerTone.notice),
          ],
          if (error != null) ...[
            const SizedBox(height: AppSpacing.md),
            AuthBanner(message: error!, tone: AuthBannerTone.error),
          ],
        ],
      ),
    );
  }
}

class AuthAlternative extends StatelessWidget {
  const AuthAlternative({
    super.key,
    required this.question,
    required this.actionLabel,
    required this.icon,
    required this.onPressed,
  });

  final String question;
  final String actionLabel;
  final AppIconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Expanded(child: Divider(color: AppColors.divider)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Text(
                question,
                style: AppFonts.style(
                  size: 13,
                  color: AppColors.textMuted,
                  weight: FontWeight.w500,
                ),
              ),
            ),
            const Expanded(child: Divider(color: AppColors.divider)),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: actionLabel,
          icon: icon,
          variant: AppButtonVariant.outlined,
          onPressed: onPressed,
          expand: true,
          height: 48,
        ),
      ],
    );
  }
}
