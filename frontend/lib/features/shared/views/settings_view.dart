import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../auth/widgets/change_password_dialog.dart';

class SettingsView extends ConsumerWidget {
  const SettingsView({super.key, required this.isAdmin});

  final bool isAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((s) => s.user));
    final shop = ref.watch(authProvider.select((s) => s.shop));
    if (user == null) return const SizedBox.shrink();

    return SingleChildScrollView(
      child: AppContentContainer(
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.formMaxWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppPageHeader(
                  title: 'Settings',
                  subtitle: isAdmin
                      ? 'Your administrator account.'
                      : 'Your account and store details.',
                ),
                const SizedBox(height: AppSpacing.md),
                _SettingsSection(
                  title: 'Account',
                  children: [
                    _SettingsRow(label: 'Name', value: user.name),
                    if (user.username != null)
                      _SettingsRow(label: 'Username', value: user.username!),
                    if (user.email.isNotEmpty && !user.isStaff)
                      _SettingsRow(label: 'Email', value: user.email),
                    if (user.mobileNumber.isNotEmpty)
                      _SettingsRow(label: 'Mobile', value: user.mobileNumber),
                    _SettingsRow(
                      label: 'Role',
                      trailing: AppStatusBadge(
                        label: user.roleDisplayLabel,
                        tone: user.isAdmin
                            ? AppBadgeTone.success
                            : AppBadgeTone.info,
                      ),
                    ),
                  ],
                ),
                if (!isAdmin && shop != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  _SettingsSection(
                    title: 'Store',
                    children: [
                      _SettingsRow(label: 'Store name', value: shop.shopName),
                      _SettingsRow(label: 'Address', value: shop.address),
                      _SettingsRow(
                        label: 'Delivery zone',
                        value: shop.deliveryZone,
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                _SettingsSection(
                  title: 'Password',
                  children: [
                    _SettingsAction(
                      description: 'Change the password you use to sign in.',
                      action: AppButton(
                        label: 'Change password',
                        variant: AppButtonVariant.outlined,
                        icon: Icons.lock_reset_rounded,
                        onPressed: () => ChangePasswordDialog.show(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                _SettingsSection(
                  title: 'Session',
                  children: [
                    _SettingsAction(
                      description: 'Sign out of Vegham on this device.',
                      action: AppButton(
                        label: 'Sign out',
                        variant: AppButtonVariant.danger,
                        icon: Icons.logout_rounded,
                        onPressed: () => confirmAndLogout(
                          context,
                          () => ref.read(authProvider.notifier).logout(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: AppFonts.sectionTitle),
          const SizedBox(height: AppSpacing.sm),
          ...children,
        ],
      ),
    );
  }
}

class _SettingsAction extends StatelessWidget {
  const _SettingsAction({required this.description, required this.action});

  final String description;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        Text(description, style: AppFonts.note),
        action,
      ],
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({required this.label, this.value, this.trailing});

  final String label;
  final String? value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          SizedBox(width: 140, child: Text(label, style: AppFonts.note)),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child:
                  trailing ??
                  Text(
                    value ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.label,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
