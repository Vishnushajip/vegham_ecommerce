import 'package:flutter/material.dart';
import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_tokens.dart';
import '../buttons/app_button.dart';
import '../dialogs/app_dialogs.dart';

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
  static const String roles =
      'https://cdn-icons-png.flaticon.com/128/1067/1067566.png';
  static const String settings =
      'https://cdn-icons-png.flaticon.com/128/3524/3524659.png';
}

Future<void> confirmAndLogout(
  BuildContext context,
  VoidCallback onLogout,
) async {
  final confirmed = await AppConfirmationDialog.show(
    context: context,
    title: 'Sign Out',
    message: 'Are you sure you want to sign out of your Vegham account?',
    confirmLabel: 'Sign Out',
    cancelLabel: 'Cancel',
    isDestructive: true,
  );
  if (confirmed) {
    onLogout();
  }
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
    this.shopName,
    this.phone,
    this.address,
    this.compact = false,
  });

  final String name;
  final String email;
  final String roleLabel;
  final String? subtitle;
  final String? shopName;
  final String? phone;
  final String? address;
  final VoidCallback onLogout;
  final bool compact;

  String get _initial {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) return trimmed[0].toUpperCase();
    final emailTrimmed = email.trim();
    if (emailTrimmed.isNotEmpty) return emailTrimmed[0].toUpperCase();
    return 'U';
  }

  Future<void> _showMobileProfileSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: AppRadius.pillAll,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _ProfileSummaryCard(
                initial: _initial,
                name: name,
                email: email,
                roleLabel: roleLabel,
                subtitle: subtitle,
                shopName: shopName,
                phone: phone,
                address: address,
              ),
              const SizedBox(height: AppSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Sign Out',
                variant: AppButtonVariant.danger,
                icon: Icons.logout_rounded,
                expandOnMobile: true,
                onPressed: () {
                  Navigator.of(sheetCtx).pop();
                  confirmAndLogout(context, onLogout);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);

    final trigger = Material(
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
    );

    if (isMobile) {
      return InkWell(
        borderRadius: AppRadius.pillAll,
        onTap: () => _showMobileProfileSheet(context),
        child: trigger,
      );
    }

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
          confirmAndLogout(context, onLogout);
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
            width: 276,
            child: _ProfileSummaryCard(
              initial: _initial,
              name: name,
              email: email,
              roleLabel: roleLabel,
              subtitle: subtitle,
              shopName: shopName,
              phone: phone,
              address: address,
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
      child: trigger,
    );
  }
}

class _ProfileSummaryCard extends StatelessWidget {
  const _ProfileSummaryCard({
    required this.initial,
    required this.name,
    required this.email,
    required this.roleLabel,
    this.subtitle,
    this.shopName,
    this.phone,
    this.address,
  });

  final String initial;
  final String name;
  final String email;
  final String roleLabel;
  final String? subtitle;
  final String? shopName;
  final String? phone;
  final String? address;

  @override
  Widget build(BuildContext context) {
    final hasExtra = (shopName != null && shopName!.isNotEmpty) ||
        (phone != null && phone!.isNotEmpty) ||
        (address != null && address!.isNotEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                gradient: AppColors.brandGradient,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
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
                      fontSize: 15,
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
        if (hasExtra) ...[
          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.xs),
          if (shopName != null && shopName!.isNotEmpty)
            _ProfileMetaRow(icon: Icons.storefront_outlined, text: shopName!),
          if (phone != null && phone!.isNotEmpty)
            _ProfileMetaRow(icon: Icons.phone_outlined, text: phone!),
          if (address != null && address!.isNotEmpty)
            _ProfileMetaRow(icon: Icons.location_on_outlined, text: address!),
        ],
      ],
    );
  }
}

class _ProfileMetaRow extends StatelessWidget {
  const _ProfileMetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: AppColors.icon),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.hint.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
