import 'package:flutter/material.dart';

import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_tokens.dart';
import '../../utils/formatters.dart';
import '../buttons/app_button.dart';
import '../dialogs/app_dialogs.dart';
import '../icons/app_icon.dart';
import 'app_layout_widgets.dart';

Future<void> confirmAndLogout(
  BuildContext context,
  VoidCallback onLogout,
) async {
  final confirmed = await AppConfirmationDialog.show(
    context: context,
    title: 'Sign out of Vegham?',
    message:
        'You will need your email or username and password to sign in again.',
    confirmLabel: 'Sign out',
    cancelLabel: 'Stay signed in',
    isDestructive: true,
    icon: AppIcons.signOut,
  );
  if (confirmed) {
    onLogout();
  }
}

class AppProfileInfo {
  const AppProfileInfo({
    required this.name,
    required this.email,
    required this.roleLabel,
    this.username,
    this.phone,
  });

  final String name;
  final String email;
  final String roleLabel;
  final String? username;
  final String? phone;

  String get initials => AppFormatters.initials(name, fallback: email);
}

class AppProfileShopInfo {
  const AppProfileShopInfo({
    required this.name,
    required this.address,
    this.phone,
    this.email,
    this.zone,
    this.photoPath,
  });

  final String name;
  final String address;
  final String? phone;
  final String? email;
  final String? zone;
  final String? photoPath;
}

class AppProfileMenuButton extends StatefulWidget {
  const AppProfileMenuButton({
    super.key,
    required this.profile,
    required this.onLogout,
    this.shop,
    this.onEditShop,
    this.onChangePassword,
    this.compact = false,
    this.notice,
    this.logoutLabel = 'Sign out',
    this.logoutDescription = 'End your session on this device',
    this.confirmLogout = true,
  });

  final AppProfileInfo profile;
  final AppProfileShopInfo? shop;
  final VoidCallback onLogout;
  final VoidCallback? onEditShop;
  final VoidCallback? onChangePassword;
  final bool compact;
  final Widget? notice;
  final String logoutLabel;
  final String logoutDescription;
  final bool confirmLogout;

  @override
  State<AppProfileMenuButton> createState() => _AppProfileMenuButtonState();
}

class _AppProfileMenuButtonState extends State<AppProfileMenuButton> {
  bool _hovered = false;

  void _runAfterClose(BuildContext sheetContext, VoidCallback action) {
    Navigator.of(sheetContext).pop();
    action();
  }

  Widget _panel(BuildContext sheetContext) {
    return AppProfilePanel(
      profile: widget.profile,
      shop: widget.shop,
      notice: widget.notice,
      logoutLabel: widget.logoutLabel,
      logoutDescription: widget.logoutDescription,
      onEditShop: widget.onEditShop == null
          ? null
          : () => _runAfterClose(sheetContext, widget.onEditShop!),
      onChangePassword: widget.onChangePassword == null
          ? null
          : () => _runAfterClose(sheetContext, widget.onChangePassword!),
      onLogout: () => _runAfterClose(sheetContext, () {
        if (widget.confirmLogout) {
          confirmAndLogout(context, widget.onLogout);
        } else {
          widget.onLogout();
        }
      }),
    );
  }

  Future<void> _open() {
    if (AppBreakpoints.isMobile(context)) {
      return showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: AppColors.surface,
        barrierColor: AppColors.overlay,
        sheetAnimationStyle: AppMotion.reduced(context)
            ? AnimationStyle.noAnimation
            : null,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xxl),
          ),
        ),
        builder: (sheetContext) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppSheetHandle(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.lg,
                ),
                child: _panel(sheetContext),
              ),
            ),
          ],
        ),
      );
    }

    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero);
    final screen = MediaQuery.sizeOf(context);
    final top = origin.dy + box.size.height + 10;
    final right = (screen.width - origin.dx - box.size.width).clamp(
      12.0,
      screen.width,
    );
    final reduced = AppMotion.reduced(context);

    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close account panel',
      barrierColor: AppColors.popoverBarrier,
      transitionDuration: reduced ? Duration.zero : AppMotion.dialog,
      pageBuilder: (sheetContext, _, _) => Stack(
        children: [
          Positioned(
            top: top,
            right: right,
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: 384,
                constraints: BoxConstraints(
                  maxHeight: screen.height - top - 16,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.xlAll,
                  boxShadow: AppColors.raisedShadow,
                ),
                child: ClipRRect(
                  borderRadius: AppRadius.xlAll,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: _panel(sheetContext),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      transitionBuilder: (ctx, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: AppMotion.emphasized,
          reverseCurve: AppMotion.exit,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            alignment: Alignment.topRight,
            scale: Tween(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final duration = AppMotion.of(context, AppMotion.hover);
    return Semantics(
      button: true,
      label: 'Account menu for ${profile.name}',
      child: Tooltip(
        message: 'Account',
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            onTap: _open,
            child: AnimatedContainer(
              duration: duration,
              padding: EdgeInsets.fromLTRB(4, 4, widget.compact ? 4 : 12, 4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.pillAll,
                boxShadow: _hovered
                    ? AppColors.raisedShadow
                    : AppColors.softShadow,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppAvatar(initials: profile.initials, size: 38),
                  if (!widget.compact) ...[
                    const SizedBox(width: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 150),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            profile.name.isNotEmpty
                                ? profile.name
                                : profile.roleLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.label,
                          ),
                          Text(
                            profile.roleLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.hint.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const AppIcon(
                      AppIcons.chevronDown,
                      size: 14,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    required this.initials,
    this.size = 40,
    this.inverted = false,
  });

  final String initials;
  final double size;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: inverted ? null : AppColors.brandGradient,
        color: inverted ? AppColors.surface : null,
        boxShadow: inverted
            ? null
            : [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Text(
        initials,
        style: AppFonts.label.copyWith(
          fontSize: size * 0.36,
          fontWeight: FontWeight.w700,
          color: inverted ? AppColors.primaryDark : AppColors.textOnPrimary,
        ),
      ),
    );
  }
}

class AppProfilePanel extends StatelessWidget {
  const AppProfilePanel({
    super.key,
    required this.profile,
    required this.onLogout,
    this.shop,
    this.onEditShop,
    this.onChangePassword,
    this.notice,
    this.logoutLabel = 'Sign out',
    this.logoutDescription = 'End your session on this device',
  });

  final AppProfileInfo profile;
  final AppProfileShopInfo? shop;
  final VoidCallback onLogout;
  final VoidCallback? onEditShop;
  final VoidCallback? onChangePassword;
  final Widget? notice;
  final String logoutLabel;
  final String logoutDescription;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ProfileHeader(profile: profile),
        if (notice != null) ...[const SizedBox(height: AppSpacing.sm), notice!],
        const SizedBox(height: AppSpacing.sm),
        _PanelSection(
          title: 'Account',
          children: [
            if (profile.username != null && profile.username!.isNotEmpty)
              _InfoRow(
                icon: AppIcons.user,
                label: 'Username',
                value: profile.username!,
              ),
            if (profile.email.isNotEmpty)
              _InfoRow(
                icon: AppIcons.mail,
                label: 'Email',
                value: profile.email,
              ),
            if (profile.phone != null && profile.phone!.isNotEmpty)
              _InfoRow(
                icon: AppIcons.phone,
                label: 'Mobile',
                value: profile.phone!,
              ),
            if (onChangePassword != null)
              _ActionRow(
                icon: AppIcons.resetPassword,
                label: 'Change password',
                onTap: onChangePassword!,
              ),
          ],
        ),
        if (shop != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _ShopCard(shop: shop!, onEdit: onEditShop),
        ],
        const SizedBox(height: AppSpacing.sm),
        _SignOutTile(
          label: logoutLabel,
          description: logoutDescription,
          onTap: onLogout,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Icons by Icons8',
          textAlign: TextAlign.center,
          style: AppFonts.hint.copyWith(fontSize: 10),
        ),
      ],
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final AppProfileInfo profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient,
        borderRadius: AppRadius.lgAll,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -30,
            top: -40,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.textOnPrimary.withValues(alpha: 0.08),
              ),
            ),
          ),
          Row(
            children: [
              AppAvatar(initials: profile.initials, size: 56, inverted: true),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name.isNotEmpty
                          ? profile.name
                          : profile.roleLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.heading.copyWith(
                        color: AppColors.textOnPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.textOnPrimary.withValues(alpha: 0.2),
                        borderRadius: AppRadius.pillAll,
                      ),
                      child: Text(
                        profile.roleLabel,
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
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PanelSection extends StatelessWidget {
  const _PanelSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 6),
            child: Text(title.toUpperCase(), style: AppFonts.overline),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final AppIconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.smAll,
            ),
            child: AppIcon(icon, size: 18),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppFonts.hint.copyWith(fontSize: 11)),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.label.copyWith(fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: AppColors.surface,
        borderRadius: AppRadius.mdAll,
        child: InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                AppIcon(icon, size: 22),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(label, style: AppFonts.label)),
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 14,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.shop, this.onEdit});

  final AppProfileShopInfo shop;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text('SHOP', style: AppFonts.overline),
          ),
          Row(
            children: [
              AppCachedImage(
                storagePath: shop.photoPath,
                width: 52,
                height: 52,
                borderRadius: AppRadius.mdAll,
                placeholderIcon: AppIcons.shop,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shop.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.heading,
                    ),
                    if (shop.zone != null && shop.zone!.isNotEmpty)
                      Text(shop.zone!, style: AppFonts.hint),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          _InfoRow(
            icon: AppIcons.location,
            label: 'Address',
            value: shop.address,
          ),
          if (shop.phone != null && shop.phone!.isNotEmpty)
            _InfoRow(
              icon: AppIcons.phone,
              label: 'Shop phone',
              value: shop.phone!,
            ),
          if (shop.email != null && shop.email!.isNotEmpty)
            _InfoRow(
              icon: AppIcons.mail,
              label: 'Shop email',
              value: shop.email!,
            ),
          if (onEdit != null) ...[
            const SizedBox(height: AppSpacing.xs),
            AppButton(
              label: 'Edit shop details',
              icon: AppIcons.edit,
              variant: AppButtonVariant.secondary,
              expand: true,
              height: 42,
              onPressed: onEdit,
            ),
          ],
        ],
      ),
    );
  }
}

class _SignOutTile extends StatefulWidget {
  const _SignOutTile({
    required this.label,
    required this.description,
    required this.onTap,
  });

  final String label;
  final String description;
  final VoidCallback onTap;

  @override
  State<_SignOutTile> createState() => _SignOutTileState();
}

class _SignOutTileState extends State<_SignOutTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.hover),
        decoration: BoxDecoration(
          gradient: _hovered
              ? AppColors.dangerSoftHoverGradient
              : AppColors.dangerSoftGradient,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.roseBorder),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: AppRadius.lgAll,
            onTap: widget.onTap,
            onHover: (value) => setState(() => _hovered = value),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: AppMotion.of(context, AppMotion.hover),
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    transform: Matrix4.translationValues(
                      _hovered ? 2 : 0,
                      0,
                      0,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.mdAll,
                      boxShadow: AppColors.softShadow,
                    ),
                    child: const AppIcon(AppIcons.signOut, size: 24),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.label,
                          style: AppFonts.label.copyWith(
                            color: AppColors.error,
                            fontSize: 14,
                          ),
                        ),
                        Text(widget.description, style: AppFonts.hint),
                      ],
                    ),
                  ),
                  const AppIcon(
                    AppIcons.chevronRight,
                    size: 14,
                    color: AppColors.error,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
