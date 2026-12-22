import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_tokens.dart';

class AppFlatIcons {
  AppFlatIcons._();

  static const String dashboard =
      'https://cdn-icons-png.flaticon.com/128/1828/1828765.png';
  static const String shop =
      'https://cdn-icons-png.flaticon.com/128/869/869636.png';
  static const String activeShop =
      'https://cdn-icons-png.flaticon.com/128/190/190411.png';
  static const String pending =
      'https://cdn-icons-png.flaticon.com/128/2972/2972531.png';
  static const String rejected =
      'https://cdn-icons-png.flaticon.com/128/1828/1828843.png';
  static const String products =
      'https://cdn-icons-png.flaticon.com/128/679/679821.png';
  static const String user =
      'https://cdn-icons-png.flaticon.com/128/3135/3135715.png';
}

class AppFlatIcon extends StatelessWidget {
  const AppFlatIcon({
    super.key,
    required this.url,
    required this.fallbackIcon,
    this.size = 22,
    this.color,
    this.preserveColor = true,
  });

  final String url;
  final IconData fallbackIcon;
  final double size;
  final Color? color;
  final bool preserveColor;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      fallbackIcon,
      size: size,
      color: color ?? AppColors.icon,
    );
    return Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.contain,
      color: preserveColor ? null : color,
      colorBlendMode: preserveColor ? null : BlendMode.srcIn,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => fallback,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return fallback;
      },
    );
  }
}

class AppProfileMenuButton extends StatelessWidget {
  const AppProfileMenuButton({
    super.key,
    required this.name,
    required this.email,
    required this.roleLabel,
    required this.onLogout,
    this.subtitle,
    this.compact = false,
  });

  final String name;
  final String email;
  final String roleLabel;
  final String? subtitle;
  final VoidCallback onLogout;
  final bool compact;

  String get _initial {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) return trimmed[0].toUpperCase();
    final emailTrimmed = email.trim();
    if (emailTrimmed.isNotEmpty) return emailTrimmed[0].toUpperCase();
    return 'U';
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Account & Sign Out',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 8),
      elevation: 10,
      shadowColor: AppColors.secondary.withValues(alpha: 0.14),
      surfaceTintColor: Colors.transparent,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lgAll,
        side: const BorderSide(color: AppColors.border),
      ),
      onSelected: (value) {
        if (value == 'logout') {
          onLogout();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: SizedBox(
            width: 240,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: AppColors.brandGradient,
                        borderRadius: AppRadius.pillAll,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _initial,
                        style: AppFonts.heading.copyWith(
                          color: AppColors.textOnPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name.isNotEmpty ? name : roleLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.label.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            email.isNotEmpty ? email : roleLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.hint,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySurface,
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: Text(
                        roleLabel,
                        style: AppFonts.hint.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: AppRadius.pillAll,
                        ),
                        child: Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.hint.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<String>(
          value: 'logout',
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 10,
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: AppColors.errorSurface,
                  borderRadius: AppRadius.smAll,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  size: 16,
                  color: AppColors.error,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'Sign Out',
                style: AppFonts.label.copyWith(color: AppColors.error),
              ),
            ],
          ),
        ),
      ],
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadius.pillAll,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 3 : 8,
            vertical: 3,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: AppColors.secondary.withValues(alpha: 0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  gradient: AppColors.brandGradient,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  _initial,
                  style: AppFonts.label.copyWith(
                    color: AppColors.textOnPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!compact) ...[
                const SizedBox(width: AppSpacing.xs),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: Text(
                    name.isNotEmpty ? name : roleLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.label,
                  ),
                ),
                const SizedBox(width: 2),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: AppColors.icon,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
