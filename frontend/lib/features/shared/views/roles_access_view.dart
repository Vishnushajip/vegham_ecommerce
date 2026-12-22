import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/states/app_states.dart';

class _RoleDefinition {
  const _RoleDefinition({
    required this.key,
    required this.title,
    required this.subtitle,
    required this.tone,
    required this.isEnforced,
    required this.allowedPages,
    required this.permissions,
  });

  final String key;
  final String title;
  final String subtitle;
  final AppBadgeTone tone;
  final bool isEnforced;
  final List<String> allowedPages;
  final Map<String, bool> permissions;
}

const List<_RoleDefinition> _roleDefinitions = [
  _RoleDefinition(
    key: 'ADMIN',
    title: 'Administrator',
    subtitle: 'Full platform governance across all shops and zones.',
    tone: AppBadgeTone.success,
    isEnforced: true,
    allowedPages: [
      'Dashboard',
      'Shop Management',
      'Shop Products',
      'Roles & Access',
      'Settings',
    ],
    permissions: {
      'Dashboard': true,
      'Approve / Reject Shops': true,
      'Edit Shops': true,
      'Manage Products': true,
      'Roles & Access': true,
      'Settings': true,
    },
  ),
  _RoleDefinition(
    key: 'SHOP_OWNER',
    title: 'Shop Owner',
    subtitle: 'Owns and manages one registered store and its catalog.',
    tone: AppBadgeTone.info,
    isEnforced: true,
    allowedPages: ['Products', 'Add / Edit Product', 'Profile', 'Settings'],
    permissions: {
      'Dashboard': false,
      'Approve / Reject Shops': false,
      'Edit Shops': false,
      'Manage Products': true,
      'Roles & Access': false,
      'Settings': true,
    },
  ),
  _RoleDefinition(
    key: 'MANAGER',
    title: 'Store Manager',
    subtitle: 'Staff template — catalog and stock updates only.',
    tone: AppBadgeTone.warning,
    isEnforced: false,
    allowedPages: ['Products', 'Add / Edit Product', 'Profile'],
    permissions: {
      'Dashboard': false,
      'Approve / Reject Shops': false,
      'Edit Shops': false,
      'Manage Products': true,
      'Roles & Access': false,
      'Settings': false,
    },
  ),
  _RoleDefinition(
    key: 'CASHIER',
    title: 'Cashier',
    subtitle: 'Staff template — read-only stock and pricing lookup.',
    tone: AppBadgeTone.neutral,
    isEnforced: false,
    allowedPages: ['Products (View)', 'Profile'],
    permissions: {
      'Dashboard': false,
      'Approve / Reject Shops': false,
      'Edit Shops': false,
      'Manage Products': false,
      'Roles & Access': false,
      'Settings': false,
    },
  ),
  _RoleDefinition(
    key: 'ACCOUNTANT',
    title: 'Accountant',
    subtitle: 'Staff template — pricing audit and summary metrics.',
    tone: AppBadgeTone.neutral,
    isEnforced: false,
    allowedPages: ['Dashboard (View)', 'Products (View)', 'Profile'],
    permissions: {
      'Dashboard': true,
      'Approve / Reject Shops': false,
      'Edit Shops': false,
      'Manage Products': false,
      'Roles & Access': false,
      'Settings': false,
    },
  ),
];

class RolesAccessView extends StatefulWidget {
  const RolesAccessView({super.key});

  @override
  State<RolesAccessView> createState() => _RolesAccessViewState();
}

class _RolesAccessViewState extends State<RolesAccessView> {
  String _selectedRoleKey = 'ADMIN';

  @override
  Widget build(BuildContext context) {
    final activeRole = _roleDefinitions.firstWhere(
      (r) => r.key == _selectedRoleKey,
      orElse: () => _roleDefinitions.first,
    );

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: AppContentContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppPageHeader(
              title: 'Roles & Access Control',
              subtitle:
                  'Server-enforced RBAC matrix governing routes, API guards, and shop ownership.',
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: AppRadius.lgAll,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.verified_user_rounded,
                    color: AppColors.primaryDark,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'ADMIN and SHOP_OWNER are actively enforced server-side via Firebase Admin JWT verification, NestJS RolesGuard, GoRouter guards, and ownerId isolation. Staff role templates (Manager, Cashier, Accountant) illustrate future scoped permissions.',
                      style: AppFonts.note.copyWith(
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: _roleDefinitions.map((role) {
                final selected = role.key == _selectedRoleKey;
                return ChoiceChip(
                  label: Text(role.title),
                  selected: selected,
                  selectedColor: AppColors.primarySurface,
                  onSelected: (_) =>
                      setState(() => _selectedRoleKey = role.key),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.xlAll,
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.softShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(activeRole.title, style: AppFonts.sectionTitle),
                          const SizedBox(height: 2),
                          Text(activeRole.subtitle, style: AppFonts.note),
                        ],
                      ),
                      AppStatusBadge(
                        label: activeRole.isEnforced
                            ? 'Enforced (Active)'
                            : 'Template Role',
                        tone: activeRole.isEnforced
                            ? AppBadgeTone.success
                            : AppBadgeTone.neutral,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.md),
                  Text('Allowed Pages', style: AppFonts.label),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: activeRole.allowedPages
                        .map(
                          (page) => AppStatusBadge(
                            label: page,
                            tone: AppBadgeTone.info,
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Module Permissions', style: AppFonts.label),
                  const SizedBox(height: AppSpacing.xs),
                  ...activeRole.permissions.entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            entry.value
                                ? Icons.check_circle_rounded
                                : Icons.remove_circle_outline_rounded,
                            size: 18,
                            color: entry.value
                                ? AppColors.success
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(entry.key, style: AppFonts.text),
                          ),
                          AppStatusBadge(
                            label: entry.value ? 'Allowed' : 'Restricted',
                            tone: entry.value
                                ? AppBadgeTone.success
                                : AppBadgeTone.neutral,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
