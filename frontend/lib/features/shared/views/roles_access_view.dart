import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/states/app_states.dart';

class _RoleDefinition {
  const _RoleDefinition({
    required this.title,
    required this.summary,
    required this.icon,
    required this.tone,
    required this.permissions,
  });

  final String title;
  final String summary;
  final IconData icon;
  final AppBadgeTone tone;
  final Map<String, _Access> permissions;
}

enum _Access { full, assigned, none }

const _capabilities = [
  'Platform dashboard',
  'Approve, reject and activate shops',
  'Add and edit shops',
  'View any shop catalogue',
  'Store dashboard and analytics',
  'Purchases and customers',
  'Manage own products',
  'Create staff and assign pages',
];

const List<_RoleDefinition> _roles = [
  _RoleDefinition(
    title: 'Administrator',
    summary: 'Runs the platform: reviews shop registrations and oversees every store.',
    icon: Icons.admin_panel_settings_outlined,
    tone: AppBadgeTone.success,
    permissions: {
      'Platform dashboard': _Access.full,
      'Approve, reject and activate shops': _Access.full,
      'Add and edit shops': _Access.full,
      'View any shop catalogue': _Access.full,
    },
  ),
  _RoleDefinition(
    title: 'Shop Owner',
    summary:
        'Runs one approved store and decides what each staff member can open.',
    icon: Icons.storefront_outlined,
    tone: AppBadgeTone.info,
    permissions: {
      'Store dashboard and analytics': _Access.full,
      'Purchases and customers': _Access.full,
      'Manage own products': _Access.full,
      'Create staff and assign pages': _Access.full,
    },
  ),
  _RoleDefinition(
    title: 'Shop Staff',
    summary: 'Cashiers, managers and other employees. They see only the pages their owner assigns.',
    icon: Icons.badge_outlined,
    tone: AppBadgeTone.warning,
    permissions: {
      'Store dashboard and analytics': _Access.assigned,
      'Purchases and customers': _Access.assigned,
      'Manage own products': _Access.assigned,
    },
  ),
];

class RolesAccessView extends StatelessWidget {
  const RolesAccessView({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: AppContentContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppPageHeader(
              title: 'Roles & Access',
              subtitle: 'Who can do what across Vegham.',
            ),
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 980
                    ? 3
                    : (constraints.maxWidth >= 640 ? 2 : 1);
                final width =
                    (constraints.maxWidth - AppSpacing.md * (columns - 1)) /
                    columns;
                return Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    for (final role in _roles)
                      SizedBox(
                        width: width,
                        child: _RoleCard(role: role),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.role});

  final _RoleDefinition role;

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: AppRadius.smAll,
                ),
                child: Icon(role.icon, size: 20, color: AppColors.primaryDark),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(role.title, style: AppFonts.sectionTitle)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(role.summary, style: AppFonts.note),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.xs),
          for (final capability in _capabilities)
            _CapabilityRow(
              label: capability,
              access: role.permissions[capability] ?? _Access.none,
            ),
        ],
      ),
    );
  }
}

class _CapabilityRow extends StatelessWidget {
  const _CapabilityRow({required this.label, required this.access});

  final String label;
  final _Access access;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (access) {
      _Access.full => (Icons.check_circle_rounded, AppColors.success),
      _Access.assigned => (Icons.tune_rounded, AppColors.warning),
      _Access.none => (Icons.remove_rounded, AppColors.disabled),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: access == _Access.none
                  ? AppFonts.note.copyWith(color: AppColors.textMuted)
                  : AppFonts.text,
            ),
          ),
          if (access == _Access.assigned)
            const AppStatusBadge(
              label: 'If assigned',
              tone: AppBadgeTone.warning,
            ),
        ],
      ),
    );
  }
}
