import 'package:flutter/material.dart';

import '../../../../core/responsive/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/inputs/app_check_tile.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../shared/models/domain_models.dart';
import '../models/iam_models.dart';

class RoleEditorDialog extends StatefulWidget {
  const RoleEditorDialog({super.key, required this.catalog, this.role});

  final PermissionCatalog catalog;
  final TeamRole? role;

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    required PermissionCatalog catalog,
    TeamRole? role,
  }) {
    return AppDialog.show<Map<String, dynamic>>(
      context: context,
      title: role == null ? 'New role' : 'Edit ${role.name}',
      subtitle: 'Tick the pages and actions people with this role can use.',
      icon: AppIcons.roles,
      tone: AppTone.violet,
      maxWidth: AppBreakpoints.formMaxWidth,
      child: RoleEditorDialog(catalog: catalog, role: role),
    );
  }

  @override
  State<RoleEditorDialog> createState() => _RoleEditorDialogState();
}

class _RoleEditorDialogState extends State<RoleEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.role?.name ?? '');
  late final _description = TextEditingController(
    text: widget.role?.description ?? '',
  );
  late final Set<String> _selected = {...?widget.role?.permissions};
  late bool _isActive = widget.role?.isActive ?? true;
  String? _permissionError;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Iterable<PermissionAction> get _grantable => widget.catalog.modules
      .expand((module) => module.actions)
      .where((action) => action.grantable);

  void _toggleAction(
    PermissionModule module,
    PermissionAction action,
    bool on,
  ) {
    setState(() {
      _permissionError = null;
      if (on) {
        _selected.add(action.key);
        final view = module.actions
            .where((item) => item.action == 'view' && item.grantable)
            .firstOrNull;
        if (view != null) _selected.add(view.key);
      } else if (action.action == 'view') {
        for (final item in module.actions) {
          _selected.remove(item.key);
        }
      } else {
        _selected.remove(action.key);
      }
    });
  }

  void _toggleModule(PermissionModule module, bool on) {
    setState(() {
      _permissionError = null;
      for (final action in module.actions) {
        if (!action.grantable) continue;
        if (on) {
          _selected.add(action.key);
        } else {
          _selected.remove(action.key);
        }
      }
    });
  }

  void _applyPreset({required bool viewOnly}) {
    setState(() {
      _permissionError = null;
      _selected
        ..clear()
        ..addAll([
          for (final action in _grantable)
            if (!viewOnly || action.action == 'view') action.key,
        ]);
    });
  }

  void _submit() {
    final valid = _formKey.currentState!.validate();
    if (_selected.isEmpty) {
      setState(() => _permissionError = 'Choose at least one permission.');
      return;
    }
    if (!valid) return;
    final ordered = [
      for (final module in widget.catalog.modules)
        for (final action in module.actions)
          if (_selected.contains(action.key)) action.key,
    ];
    Navigator.of(context).pop(<String, dynamic>{
      'name': _name.text.trim(),
      'description': _description.text.trim(),
      'permissions': ordered,
      'isActive': _isActive,
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = AdminPage.pagesGrantedBy(_selected);
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _name,
            label: 'Role name',
            hint: 'e.g. Analytics viewer',
            prefixIcon: AppIcons.roles,
            maxLength: 40,
            textInputAction: TextInputAction.next,
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.length < 2) return 'Use at least 2 characters';
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            controller: _description,
            label: 'Description (optional)',
            hint: 'What is this role for?',
            maxLines: 2,
            maxLength: 240,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppCheckTile(
            title: 'Role is active',
            description: _isActive
                ? 'Members with this role get its access.'
                : 'Inactive roles give no access and cannot be assigned.',
            value: _isActive,
            onChanged: (value) => setState(() => _isActive = value),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(child: Text('Access', style: AppFonts.sectionTitle)),
              TextButton(
                onPressed: () => _applyPreset(viewOnly: true),
                child: const Text('View only'),
              ),
              TextButton(
                onPressed: () => _applyPreset(viewOnly: false),
                child: const Text('Full access'),
              ),
              TextButton(
                onPressed: () => setState(_selected.clear),
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          _PagesPreview(pages: pages),
          const SizedBox(height: AppSpacing.sm),
          for (final module in widget.catalog.modules) ...[
            _ModuleCard(
              module: module,
              selected: _selected,
              onToggleModule: (on) => _toggleModule(module, on),
              onToggleAction: (action, on) => _toggleAction(module, action, on),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          if (_permissionError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Text(
                _permissionError!,
                style: AppFonts.note.copyWith(color: AppColors.error),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              AppButton(
                label: 'Cancel',
                variant: AppButtonVariant.outlined,
                onPressed: () => Navigator.of(context).pop(),
              ),
              AppButton(
                label: widget.role == null ? 'Create role' : 'Save role',
                icon: AppIcons.check,
                onPressed: _submit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PagesPreview extends StatelessWidget {
  const _PagesPreview({required this.pages});

  final List<String> pages;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.state),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: pages.isEmpty ? AppColors.surfaceMuted : AppColors.violetSurface,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        children: [
          const AppIcon(AppIcons.permissions, size: 22),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              pages.isEmpty
                  ? 'This role cannot open any admin page yet.'
                  : 'Opens ${pages.map(AdminPage.labelFor).join(', ')}',
              style: AppFonts.note.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
    required this.module,
    required this.selected,
    required this.onToggleModule,
    required this.onToggleAction,
  });

  final PermissionModule module;
  final Set<String> selected;
  final ValueChanged<bool> onToggleModule;
  final void Function(PermissionAction action, bool on) onToggleAction;

  @override
  Widget build(BuildContext context) {
    final grantable = module.actions.where((action) => action.grantable);
    final chosen = module.actions
        .where((action) => selected.contains(action.key))
        .length;
    final allChosen =
        grantable.isNotEmpty &&
        grantable.every((action) => selected.contains(action.key));
    final bool? moduleValue = chosen == 0 ? false : (allChosen ? true : null);
    final enabled = grantable.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(
          color: chosen > 0
              ? AppColors.primary.withValues(alpha: 0.3)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCheckTile(
            title: module.label,
            description: enabled
                ? module.description
                : 'You do not have access to this area yourself.',
            value: moduleValue,
            tristate: true,
            enabled: enabled,
            onChanged: (_) => onToggleModule(moduleValue != true),
          ),
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final action in module.actions)
                  _ActionChip(
                    label: action.label,
                    selected: selected.contains(action.key),
                    enabled: action.grantable,
                    onChanged: (on) => onToggleAction(action, on),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final foreground = !enabled
        ? AppColors.textMuted
        : selected
        ? AppColors.primaryDark
        : AppColors.textSecondary;
    final chip = Semantics(
      button: true,
      checked: selected,
      enabled: enabled,
      label: label,
      child: Material(
        color: selected ? AppColors.primarySurface : AppColors.surfaceMuted,
        borderRadius: AppRadius.pillAll,
        child: InkWell(
          borderRadius: AppRadius.pillAll,
          onTap: enabled ? () => onChanged(!selected) : null,
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.hover),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              borderRadius: AppRadius.pillAll,
              border: Border.all(
                color: selected
                    ? AppColors.primary.withValues(alpha: 0.45)
                    : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: AppMotion.of(context, AppMotion.fast),
                  child: selected
                      ? const Padding(
                          key: ValueKey('on'),
                          padding: EdgeInsets.only(right: 6),
                          child: AppIcon(
                            AppIcons.check,
                            size: 14,
                            color: AppColors.primary,
                          ),
                        )
                      : const SizedBox(key: ValueKey('off')),
                ),
                Text(
                  label,
                  style: AppFonts.note.copyWith(
                    color: foreground,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (enabled) return chip;
    return Tooltip(
      message: 'You can only grant permissions you have yourself',
      child: chip,
    );
  }
}
