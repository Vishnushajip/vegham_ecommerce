import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../../services/cache/app_cache_service.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';

class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key, required this.isAdmin});

  final bool isAdmin;

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  bool _notificationsEnabled = true;
  bool _autoRefreshEnabled = true;
  bool _compactCards = false;

  void _clearCache() {
    ref.read(appCacheServiceProvider).clearAll();
    AppSnackbar.show(
      context,
      'Local cache cleared successfully.',
      isSuccess: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final user = auth.user;
    final shop = auth.shop;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: AppContentContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: 'Settings',
              subtitle: widget.isAdmin
                  ? 'Manage admin preferences, cache, and transport security.'
                  : 'Manage store preferences, cache, and account security.',
            ),
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final securityCard = _SectionCard(
                  title: 'Account & Security',
                  icon: Icons.shield_outlined,
                  children: [
                    _StatusRow(
                      label: 'Signed in as',
                      value: user?.email ?? '',
                    ),
                    _StatusRow(
                      label: 'Role',
                      badge: AppStatusBadge(
                        label: widget.isAdmin ? 'Administrator' : 'Shop Owner',
                        tone: widget.isAdmin
                            ? AppBadgeTone.success
                            : AppBadgeTone.info,
                      ),
                    ),
                    if (!widget.isAdmin && shop != null)
                      _StatusRow(
                        label: 'Store',
                        value: '${shop.shopName} (${shop.deliveryZone})',
                      ),
                    const _StatusRow(
                      label: 'API Transport Encryption',
                      badge: AppStatusBadge(
                        label: 'X25519 + AES-256-GCM',
                        tone: AppBadgeTone.success,
                      ),
                    ),
                    const _StatusRow(
                      label: 'Session Protection',
                      badge: AppStatusBadge(
                        label: 'JWT + Auto-Logout (401)',
                        tone: AppBadgeTone.success,
                      ),
                    ),
                  ],
                );
                final prefsCard = _SectionCard(
                  title: 'Workspace Preferences',
                  icon: Icons.tune_rounded,
                  children: [
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: AppColors.primary,
                      title: Text('In-app Notifications', style: AppFonts.label),
                      subtitle: Text(
                        'Show toast feedback for saves, approvals, and stock changes.',
                        style: AppFonts.hint,
                      ),
                      value: _notificationsEnabled,
                      onChanged: (v) {
                        setState(() => _notificationsEnabled = v);
                        AppSnackbar.show(
                          context,
                          v ? 'Notifications enabled.' : 'Notifications muted.',
                          isSuccess: true,
                        );
                      },
                    ),
                    const Divider(height: 1),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: AppColors.primary,
                      title: Text(
                        'Automatic Dashboard Sync',
                        style: AppFonts.label,
                      ),
                      subtitle: Text(
                        'Keep dashboard counts synced immediately after mutations.',
                        style: AppFonts.hint,
                      ),
                      value: _autoRefreshEnabled,
                      onChanged: (v) =>
                          setState(() => _autoRefreshEnabled = v),
                    ),
                    const Divider(height: 1),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      activeTrackColor: AppColors.primary,
                      title: Text('Compact Density', style: AppFonts.label),
                      subtitle: Text(
                        'Prefer tighter spacing for high-density catalogs.',
                        style: AppFonts.hint,
                      ),
                      value: _compactCards,
                      onChanged: (v) => setState(() => _compactCards = v),
                    ),
                  ],
                );

                if (constraints.maxWidth >= 860) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: securityCard),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: prefsCard),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    securityCard,
                    const SizedBox(height: AppSpacing.md),
                    prefsCard,
                  ],
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _SectionCard(
              title: 'Data & Session',
              icon: Icons.storage_rounded,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    AppButton(
                      label: 'Clear Local Cache',
                      variant: AppButtonVariant.outlined,
                      icon: Icons.cleaning_services_outlined,
                      onPressed: _clearCache,
                    ),
                    AppButton(
                      label: 'Sign Out',
                      variant: AppButtonVariant.danger,
                      icon: Icons.logout_rounded,
                      onPressed: () => confirmAndLogout(
                        context,
                        () => ref.read(authProvider.notifier).logout(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: AppRadius.smAll,
                ),
                child: Icon(icon, size: 18, color: AppColors.primaryDark),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(title, style: AppFonts.sectionTitle),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    this.value,
    this.badge,
  });

  final String label;
  final String? value;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppFonts.note)),
          if (badge != null)
            badge!
          else if (value != null)
            Flexible(
              child: Text(
                value!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: AppFonts.label,
              ),
            ),
        ],
      ),
    );
  }
}
