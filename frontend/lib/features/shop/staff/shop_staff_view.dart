import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/validators/app_validators.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../core/widgets/inputs/app_text_field.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/loaders/app_loading.dart';
import '../../../core/widgets/states/app_states.dart';
import 'repositories/staff_repository.dart';

class _PagePermOption {
  const _PagePermOption(this.key, this.label);
  final String key;
  final String label;
}

const List<_PagePermOption> _allShopPermissions = [
  _PagePermOption('dashboard', 'Dashboard'),
  _PagePermOption('orders', 'Purchases'),
  _PagePermOption('products', 'Products'),
  _PagePermOption('customers', 'Customers'),
  _PagePermOption('analytics', 'Analytics'),
  _PagePermOption('profile', 'Profile'),
  _PagePermOption('settings', 'Settings'),
];

const Map<String, List<String>> _rolePresets = {
  'Shop Manager': [
    'dashboard',
    'orders',
    'products',
    'customers',
    'analytics',
    'profile',
  ],
  'Branch Manager': [
    'dashboard',
    'orders',
    'products',
    'customers',
    'analytics',
  ],
  'Cashier': ['orders', 'analytics'],
  'Accountant': ['dashboard', 'orders', 'analytics'],
  'Store Keeper': ['dashboard', 'products'],
  'Customer Support': ['customers', 'orders'],
};

final List<String> _staffRoles = _rolePresets.keys.toList();

class ShopStaffView extends ConsumerStatefulWidget {
  const ShopStaffView({super.key});

  @override
  ConsumerState<ShopStaffView> createState() => _ShopStaffViewState();
}

class _ShopStaffViewState extends ConsumerState<ShopStaffView> {
  List<StaffMemberModel> _staff = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStaff();
  }

  Future<void> _loadStaff() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await ref.read(staffRepositoryProvider).fetchStaff();
      if (!mounted) return;
      setState(() {
        _staff = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _showCredentialsDialog({
    required String name,
    required String username,
    required String password,
    required String role,
    String title = 'Staff Login Created',
  }) async {
    await AppDialog.show<void>(
      context: context,
      title: title,
      maxWidth: 460,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Share these credentials securely with $name ($role). They sign in with the username and can only open their assigned pages. This password is shown only once.',
            style: AppFonts.note,
          ),
          const SizedBox(height: AppSpacing.md),
          _CredentialBox(label: 'Username', value: username),
          const SizedBox(height: AppSpacing.xs),
          _CredentialBox(label: 'Password', value: password),
          const SizedBox(height: AppSpacing.lg),
          Align(
            alignment: Alignment.centerRight,
            child: AppButton(
              label: 'Done',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openStaffDialog({StaffMemberModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final usernameCtrl = TextEditingController(text: existing?.username ?? '');
    final phoneCtrl = TextEditingController(text: existing?.mobileNumber ?? '');
    final passwordCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String role = existing?.staffRole ?? _staffRoles.first;
    final roleOptions = {..._staffRoles, role}.toList();
    final selected = Set<String>.from(
      existing?.allowedPages ?? _rolePresets[role] ?? const ['dashboard'],
    );
    bool saving = false;

    final result = await AppDialog.show<Map<String, dynamic>>(
      context: context,
      title: existing == null ? 'Create Staff Login' : 'Edit Employee & Access',
      child: StatefulBuilder(
        builder: (ctx, setDialogState) => Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: nameCtrl,
                label: 'Employee Name *',
                hint: 'Full name',
                validator: (v) =>
                    AppValidators.minLength(v, 2, label: 'Employee name'),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: usernameCtrl,
                label: existing == null
                    ? 'Username (blank = auto-generate)'
                    : 'Username *',
                hint: 'e.g. cashier.reshma',
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (existing == null && value.isEmpty) return null;
                  return AppValidators.staffUsername(value);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: phoneCtrl,
                label: 'Mobile Number',
                hint: '+919876543210',
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppTextField(
                controller: passwordCtrl,
                label: existing == null
                    ? 'Password (blank = auto-generate)'
                    : 'New Password (optional)',
                hint: 'Minimum 8 characters',
                obscureText: true,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return null;
                  if (v.trim().length < 8) {
                    return 'Password must be at least 8 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              AppDropdown<String>(
                label: 'Role',
                value: role,
                items: roleOptions
                    .map((r) => AppDropdownItem(value: r, label: r))
                    .toList(),
                onChanged: (v) {
                  if (v == null) return;
                  setDialogState(() {
                    role = v;
                    final preset = _rolePresets[v];
                    if (existing == null && preset != null) {
                      selected
                        ..clear()
                        ..addAll(preset);
                    }
                  });
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Assigned Pages (IAM Permissions)', style: AppFonts.label),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: _allShopPermissions.map((perm) {
                  final on = selected.contains(perm.key);
                  return FilterChip(
                    label: Text(perm.label),
                    selected: on,
                    selectedColor: AppColors.primarySurface,
                    onSelected: (val) => setDialogState(() {
                      if (val) {
                        selected.add(perm.key);
                      } else {
                        selected.remove(perm.key);
                      }
                    }),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: AppSpacing.sm,
                children: [
                  AppButton(
                    label: 'Cancel',
                    variant: AppButtonVariant.outlined,
                    onPressed: saving ? null : () => Navigator.of(ctx).pop(),
                  ),
                  AppButton(
                    label: existing == null ? 'Create Staff' : 'Save Changes',
                    isLoading: saving,
                    onPressed: () {
                      if (!formKey.currentState!.validate()) return;
                      if (selected.isEmpty) {
                        AppSnackbar.show(
                          ctx,
                          'Assign at least one allowed page.',
                          isError: true,
                        );
                        return;
                      }
                      setDialogState(() => saving = true);
                      final payload = <String, dynamic>{
                        'name': nameCtrl.text.trim(),
                        if (usernameCtrl.text.trim().isNotEmpty)
                          'username': usernameCtrl.text.trim().toLowerCase(),
                        'mobileNumber': phoneCtrl.text.trim(),
                        'staffRole': role,
                        'allowedPages': selected.toList(),
                        if (passwordCtrl.text.trim().isNotEmpty)
                          'password': passwordCtrl.text.trim(),
                      };
                      Navigator.of(ctx).pop(payload);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    nameCtrl.dispose();
    usernameCtrl.dispose();
    phoneCtrl.dispose();
    passwordCtrl.dispose();

    if (result == null || !mounted) return;

    try {
      final repo = ref.read(staffRepositoryProvider);
      if (existing == null) {
        final created = await repo.createStaff(result);
        setState(() => _staff = [created.staff, ..._staff]);
        if (mounted) {
          AppSnackbar.show(
            context,
            'Staff login created successfully.',
            isSuccess: true,
          );
          if (created.generatedPassword != null || result['password'] != null) {
            await _showCredentialsDialog(
              name: created.staff.name,
              username: created.staff.username,
              password:
                  (created.generatedPassword ?? result['password']) as String,
              role: created.staff.staffRole,
            );
          }
        }
      } else {
        final updated = await repo.updateStaff(existing.uid, result);
        setState(() {
          _staff = _staff
              .map((s) => s.uid == updated.uid ? updated : s)
              .toList();
        });
        if (mounted) {
          AppSnackbar.show(
            context,
            result.containsKey('password')
                ? 'Employee updated and password changed.'
                : 'Employee permissions updated.',
            isSuccess: true,
          );
        }
      }
    } catch (e) {
      if (mounted) AppSnackbar.show(context, e.toString(), isError: true);
    }
  }

  Future<void> _toggleActive(StaffMemberModel member) async {
    final nextStatus = member.isActive ? 'SUSPENDED' : 'ACTIVE';
    try {
      final updated = await ref.read(staffRepositoryProvider).updateStaff(
        member.uid,
        {'accountStatus': nextStatus},
      );
      if (!mounted) return;
      setState(() {
        _staff = _staff.map((s) => s.uid == updated.uid ? updated : s).toList();
      });
      AppSnackbar.show(
        context,
        nextStatus == 'ACTIVE' ? 'Staff reactivated.' : 'Staff suspended.',
        isSuccess: true,
      );
    } catch (e) {
      if (mounted) AppSnackbar.show(context, e.toString(), isError: true);
    }
  }

  Future<void> _resetPassword(StaffMemberModel member) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Reset Password',
      message:
          'Generate a new password for ${member.name}? They will be signed out immediately.',
      confirmLabel: 'Reset',
    );
    if (!confirmed || !mounted) return;
    try {
      final password = await ref
          .read(staffRepositoryProvider)
          .resetPassword(member.uid);
      if (!mounted) return;
      await _showCredentialsDialog(
        name: member.name,
        username: member.username,
        password: password,
        role: member.staffRole,
        title: 'Password Reset',
      );
    } catch (e) {
      if (mounted) AppSnackbar.show(context, e.toString(), isError: true);
    }
  }

  Future<void> _deleteStaff(StaffMemberModel member) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Delete Staff Account',
      message:
          'Permanently delete "${member.name}" (${member.username})? They will immediately lose login access.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    final prev = _staff;
    setState(() => _staff = _staff.where((s) => s.uid != member.uid).toList());
    try {
      await ref.read(staffRepositoryProvider).deleteStaff(member.uid);
      if (mounted) {
        AppSnackbar.show(context, 'Staff account deleted.', isSuccess: true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _staff = prev);
        AppSnackbar.show(context, e.toString(), isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _staff.where((e) => e.isActive).length;
    final permLabels = {for (final p in _allShopPermissions) p.key: p.label};

    return AppRefreshIndicator(
      onRefresh: _loadStaff,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Staff & IAM Role Access',
                subtitle: 'Create staff logins like IAM users: each person signs in with a username and sees only the pages you assign.',
                trailing: AppButton(
                  label: 'Add Employee',
                  icon: Icons.person_add_alt_1_rounded,
                  onPressed: () => _openStaffDialog(),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: _StaffStat(
                      label: 'Total Staff',
                      value: '${_staff.length}',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _StaffStat(
                      label: 'Active Logins',
                      value: '$activeCount',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _StaffStat(
                      label: 'Suspended',
                      value: '${_staff.length - activeCount}',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              if (_loading)
                const AppLoading(label: 'Loading staff accounts...')
              else if (_error != null)
                AppError(message: _error!, onRetry: _loadStaff)
              else if (_staff.isEmpty)
                AppEmpty(
                  title: 'No staff accounts yet',
                  message: 'Create a Cashier, Branch Manager, or Accountant and choose exactly which pages they can open.',
                  icon: Icons.badge_outlined,
                  actionLabel: 'Add Employee',
                  onAction: () => _openStaffDialog(),
                )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    final cols = w >= 1060
                        ? 3
                        : w >= 660
                        ? 2
                        : 1;
                    const spacing = AppSpacing.md;
                    final cardW = (w - spacing * (cols - 1)) / cols;
                    return Wrap(
                      spacing: spacing,
                      runSpacing: spacing,
                      children: _staff
                          .map(
                            (member) => SizedBox(
                              width: cardW,
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: AppRadius.xlAll,
                                  border: Border.all(color: AppColors.border),
                                  boxShadow: AppColors.softShadow,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 21,
                                          backgroundColor:
                                              AppColors.primarySurface,
                                          child: Text(
                                            member.name.isNotEmpty
                                                ? member.name[0].toUpperCase()
                                                : 'S',
                                            style: AppFonts.heading.copyWith(
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                member.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppFonts.heading,
                                              ),
                                              Text(
                                                '@${member.username}',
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
                                      runSpacing: 4,
                                      children: [
                                        AppStatusBadge(
                                          label: member.staffRole,
                                          tone: AppBadgeTone.info,
                                        ),
                                        AppStatusBadge(
                                          label: member.isActive
                                              ? 'Active'
                                              : 'Suspended',
                                          tone: member.isActive
                                              ? AppBadgeTone.success
                                              : AppBadgeTone.error,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Text('Allowed Pages', style: AppFonts.hint),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 4,
                                      runSpacing: 4,
                                      children: member.allowedPages
                                          .map(
                                            (p) => Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: AppColors.surfaceMuted,
                                                borderRadius: AppRadius.pillAll,
                                              ),
                                              child: Text(
                                                permLabels[p] ?? p,
                                                style: AppFonts.hint.copyWith(
                                                  fontSize: 11,
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                              ),
                                            ),
                                          )
                                          .toList(),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    const Divider(height: 1),
                                    const SizedBox(height: AppSpacing.sm),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: AppButton(
                                            label: 'Edit Access',
                                            variant: AppButtonVariant.outlined,
                                            height: 34,
                                            onPressed: () => _openStaffDialog(
                                              existing: member,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        AppIconButton(
                                          icon: Icons.key_rounded,
                                          tooltip: 'Reset password',
                                          size: 34,
                                          onPressed: () =>
                                              _resetPassword(member),
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        AppIconButton(
                                          icon: member.isActive
                                              ? Icons
                                                    .pause_circle_outline_rounded
                                              : Icons
                                                    .play_circle_outline_rounded,
                                          color: member.isActive
                                              ? AppColors.warning
                                              : AppColors.success,
                                          tooltip: member.isActive
                                              ? 'Suspend'
                                              : 'Activate',
                                          size: 34,
                                          onPressed: () =>
                                              _toggleActive(member),
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        AppIconButton(
                                          icon: Icons.delete_outline_rounded,
                                          color: AppColors.error,
                                          backgroundColor:
                                              AppColors.errorSurface,
                                          tooltip: 'Delete Staff',
                                          size: 34,
                                          onPressed: () => _deleteStaff(member),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StaffStat extends StatelessWidget {
  const _StaffStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppFonts.sectionTitle),
          Text(label, style: AppFonts.hint),
        ],
      ),
    );
  }
}

class _CredentialBox extends StatelessWidget {
  const _CredentialBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppFonts.hint),
                SelectableText(value, style: AppFonts.label),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Copy',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: value));
              AppSnackbar.show(context, '$label copied.', isSuccess: true);
            },
            icon: const Icon(Icons.copy_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}
