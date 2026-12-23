import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/validators/app_validators.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../core/widgets/inputs/app_text_field.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/loaders/app_loading.dart';
import '../../../core/widgets/motion/app_fade_in.dart';
import '../../../core/widgets/states/app_states.dart';
import 'repositories/staff_repository.dart';

class _PageOption {
  const _PageOption(this.key, this.label, this.description, this.icon);

  final String key;
  final String label;
  final String description;
  final IconData icon;
}

const List<_PageOption> _pageOptions = [
  _PageOption(
    'dashboard',
    'Dashboard',
    'Sales summary and store overview',
    Icons.space_dashboard_outlined,
  ),
  _PageOption(
    'orders',
    'Purchases',
    'Customer purchases and order details',
    Icons.receipt_long_outlined,
  ),
  _PageOption(
    'products',
    'Products',
    'Add, edit and restock products',
    Icons.inventory_2_outlined,
  ),
  _PageOption(
    'customers',
    'Customers',
    'Customer list and purchase history',
    Icons.people_outline_rounded,
  ),
  _PageOption(
    'analytics',
    'Analytics',
    'Sales reports and trends',
    Icons.insights_outlined,
  ),
  _PageOption(
    'profile',
    'Profile',
    'Store and account details',
    Icons.person_outline_rounded,
  ),
  _PageOption(
    'settings',
    'Settings',
    'Personal account settings',
    Icons.settings_outlined,
  ),
];

final Map<String, String> _pageLabels = {
  for (final p in _pageOptions) p.key: p.label,
};

const Map<String, List<String>> _presetRoles = {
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

const String _customRoleValue = '__custom_role__';

class _RoleDefinition {
  const _RoleDefinition({
    required this.name,
    required this.pages,
    required this.isCustom,
    this.memberCount = 0,
  });

  final String name;
  final List<String> pages;
  final bool isCustom;
  final int memberCount;
}

List<String> _orderedPages(Iterable<String> pages) => [
  for (final option in _pageOptions)
    if (pages.contains(option.key)) option.key,
];

List<_RoleDefinition> _rolesFor(List<StaffMemberModel> staff) {
  final counts = <String, int>{};
  final customPages = <String, List<String>>{};
  for (final member in staff) {
    final name = member.staffRole.trim();
    counts[name] = (counts[name] ?? 0) + 1;
    if (!_presetRoles.containsKey(name)) {
      customPages.putIfAbsent(name, () => _orderedPages(member.allowedPages));
    }
  }
  final custom = customPages.keys.toList()..sort();
  return [
    for (final name in custom)
      _RoleDefinition(
        name: name,
        pages: customPages[name]!,
        isCustom: true,
        memberCount: counts[name] ?? 0,
      ),
    for (final entry in _presetRoles.entries)
      _RoleDefinition(
        name: entry.key,
        pages: entry.value,
        isCustom: false,
        memberCount: counts[entry.key] ?? 0,
      ),
  ];
}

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
        _error = AppException.describe(e);
        _loading = false;
      });
    }
  }

  Future<void> _showCredentialsDialog({
    required String name,
    required String username,
    required String password,
    String title = 'Login created',
  }) async {
    await AppDialog.show<void>(
      context: context,
      title: title,
      maxWidth: 460,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Share these details with $name. The password is shown only once.',
            style: AppFonts.note,
          ),
          const SizedBox(height: AppSpacing.md),
          _CredentialBox(label: 'Username', value: username),
          const SizedBox(height: AppSpacing.xs),
          _CredentialBox(label: 'Password', value: password),
          const SizedBox(height: AppSpacing.lg),
          Align(
            alignment: Alignment.centerRight,
            child: Builder(
              builder: (dialogContext) => AppButton(
                label: 'Done',
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openStaffDialog({
    StaffMemberModel? existing,
    _RoleDefinition? role,
    bool customRole = false,
  }) async {
    final result = await AppDialog.show<Map<String, dynamic>>(
      context: context,
      title: existing != null
          ? 'Edit employee'
          : (customRole ? 'New custom role' : 'Add employee'),
      maxWidth: 720,
      child: _StaffForm(
        existing: existing,
        roles: _rolesFor(_staff),
        initialRole: role,
        startCustom: customRole,
      ),
    );
    if (result == null || !mounted) return;

    try {
      final repo = ref.read(staffRepositoryProvider);
      if (existing == null) {
        final created = await repo.createStaff(result);
        if (!mounted) return;
        setState(() => _staff = [created.staff, ..._staff]);
        AppSnackbar.show(
          context,
          '${created.staff.name} can now sign in.',
          isSuccess: true,
        );
        final password = created.generatedPassword ?? result['password'];
        if (password is String) {
          await _showCredentialsDialog(
            name: created.staff.name,
            username: created.staff.username,
            password: password,
          );
        }
      } else {
        final updated = await repo.updateStaff(existing.uid, result);
        if (!mounted) return;
        setState(() {
          _staff = [for (final s in _staff) s.uid == updated.uid ? updated : s];
        });
        AppSnackbar.show(
          context,
          result.containsKey('password')
              ? 'Employee updated and password changed.'
              : 'Employee updated.',
          isSuccess: true,
        );
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, AppException.describe(e), isError: true);
      }
    }
  }

  Future<void> _toggleActive(StaffMemberModel member) async {
    final nextStatus = member.isActive ? 'SUSPENDED' : 'ACTIVE';
    if (member.isActive) {
      final confirmed = await AppConfirmationDialog.show(
        context: context,
        title: 'Suspend ${member.name}?',
        message:
            'They will be signed out and cannot sign in until reactivated.',
        confirmLabel: 'Suspend',
        isDestructive: true,
        icon: Icons.pause_circle_outline_rounded,
      );
      if (!confirmed || !mounted) return;
    }
    try {
      final updated = await ref.read(staffRepositoryProvider).updateStaff(
        member.uid,
        {'accountStatus': nextStatus},
      );
      if (!mounted) return;
      setState(() {
        _staff = [for (final s in _staff) s.uid == updated.uid ? updated : s];
      });
      AppSnackbar.show(
        context,
        nextStatus == 'ACTIVE'
            ? '${member.name} reactivated.'
            : '${member.name} suspended.',
        isSuccess: true,
      );
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, AppException.describe(e), isError: true);
      }
    }
  }

  Future<void> _resetPassword(StaffMemberModel member) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Reset password?',
      message:
          'A new password will be created for ${member.name}. They will be signed out.',
      confirmLabel: 'Reset',
      icon: Icons.key_rounded,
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
        title: 'New password',
      );
    } catch (e) {
      if (mounted) {
        AppSnackbar.show(context, AppException.describe(e), isError: true);
      }
    }
  }

  Future<void> _deleteStaff(StaffMemberModel member) async {
    final confirmed = await AppConfirmationDialog.show(
      context: context,
      title: 'Delete ${member.name}?',
      message: '@${member.username} will lose access immediately.',
      confirmLabel: 'Delete',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirmed || !mounted) return;
    final previous = _staff;
    setState(() => _staff = _staff.where((s) => s.uid != member.uid).toList());
    try {
      await ref.read(staffRepositoryProvider).deleteStaff(member.uid);
      if (mounted) {
        AppSnackbar.show(context, 'Employee deleted.', isSuccess: true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _staff = previous);
        AppSnackbar.show(context, AppException.describe(e), isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final gap = isMobile ? AppSpacing.sm : AppSpacing.md;
    final roles = _rolesFor(_staff);

    return AppRefreshIndicator(
      onRefresh: _loadStaff,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Staff & roles',
                trailing: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    AppButton(
                      label: 'New role',
                      icon: Icons.add_moderator_outlined,
                      variant: AppButtonVariant.outlined,
                      onPressed: () => _openStaffDialog(customRole: true),
                    ),
                    AppButton(
                      label: 'Add employee',
                      icon: Icons.person_add_alt_1_rounded,
                      onPressed: () => _openStaffDialog(),
                    ),
                  ],
                ),
              ),
              SizedBox(height: gap),
              _SectionTitle(
                title: 'Employees',
                trailing: _loading
                    ? null
                    : '${_staff.where((s) => s.isActive).length} active of ${_staff.length}',
              ),
              const SizedBox(height: AppSpacing.xs),
              if (_loading)
                const AppSkeletonCards(count: 3, height: 150, minItemWidth: 300)
              else if (_error != null)
                AppError(message: _error!, onRetry: _loadStaff)
              else if (_staff.isEmpty)
                AppEmpty(
                  title: 'No employees yet',
                  message:
                      'Add an employee and choose which pages they can open.',
                  icon: Icons.badge_outlined,
                  actionLabel: 'Add employee',
                  onAction: () => _openStaffDialog(),
                )
              else
                AppFadeIn(
                  child: AppResponsiveGrid(
                    minItemWidth: 300,
                    maxColumns: 3,
                    children: [
                      for (final member in _staff)
                        _StaffCard(
                          member: member,
                          onEdit: () => _openStaffDialog(existing: member),
                          onResetPassword: () => _resetPassword(member),
                          onToggleActive: () => _toggleActive(member),
                          onDelete: () => _deleteStaff(member),
                        ),
                    ],
                  ),
                ),
              SizedBox(height: gap * 2),
              const _SectionTitle(title: 'Roles'),
              const SizedBox(height: AppSpacing.xs),
              AppFadeIn(
                delay: const Duration(milliseconds: 80),
                child: AppResponsiveGrid(
                  minItemWidth: 260,
                  maxColumns: 4,
                  children: [
                    for (final role in roles)
                      _RoleCard(
                        role: role,
                        onUse: () => _openStaffDialog(role: role),
                      ),
                    _NewRoleCard(
                      onTap: () => _openStaffDialog(customRole: true),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: AppFonts.sectionTitle)),
        if (trailing != null) Text(trailing!, style: AppFonts.hint),
      ],
    );
  }
}

class _PageChips extends StatelessWidget {
  const _PageChips({required this.pages});

  final List<String> pages;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final page in _orderedPages(pages))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: AppRadius.pillAll,
            ),
            child: Text(
              _pageLabels[page] ?? page,
              style: AppFonts.hint.copyWith(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ),
      ],
    );
  }
}

class _StaffCard extends StatelessWidget {
  const _StaffCard({
    required this.member,
    required this.onEdit,
    required this.onResetPassword,
    required this.onToggleActive,
    required this.onDelete,
  });

  final StaffMemberModel member;
  final VoidCallback onEdit;
  final VoidCallback onResetPassword;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;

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
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: member.isActive
                    ? AppColors.primarySurface
                    : AppColors.surfaceMuted,
                child: Text(
                  member.name.isNotEmpty ? member.name[0].toUpperCase() : 'S',
                  style: AppFonts.label.copyWith(
                    color: member.isActive
                        ? AppColors.primary
                        : AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.label.copyWith(fontSize: 15),
                    ),
                    Text(
                      '${member.staffRole} • @${member.username}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.hint,
                    ),
                  ],
                ),
              ),
              if (!member.isActive)
                const AppStatusBadge(
                  label: 'Suspended',
                  tone: AppBadgeTone.error,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          _PageChips(pages: member.allowedPages),
          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              AppButton(
                label: 'Edit',
                icon: Icons.edit_outlined,
                variant: AppButtonVariant.ghost,
                height: 34,
                onPressed: onEdit,
              ),
              const Spacer(),
              AppIconButton(
                icon: Icons.key_rounded,
                tooltip: 'Reset password',
                size: 34,
                onPressed: onResetPassword,
              ),
              const SizedBox(width: 4),
              AppIconButton(
                icon: member.isActive
                    ? Icons.pause_circle_outline_rounded
                    : Icons.play_circle_outline_rounded,
                color: member.isActive ? AppColors.warning : AppColors.success,
                tooltip: member.isActive ? 'Suspend' : 'Reactivate',
                size: 34,
                onPressed: onToggleActive,
              ),
              const SizedBox(width: 4),
              AppIconButton(
                icon: Icons.delete_outline_rounded,
                color: AppColors.error,
                tooltip: 'Delete',
                size: 34,
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({required this.role, required this.onUse});

  final _RoleDefinition role;
  final VoidCallback onUse;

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
          Row(
            children: [
              Expanded(
                child: Text(
                  role.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.label.copyWith(fontSize: 15),
                ),
              ),
              if (role.isCustom)
                const AppStatusBadge(label: 'Custom', tone: AppBadgeTone.info),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            role.memberCount == 0
                ? 'No employees'
                : '${role.memberCount} employee${role.memberCount == 1 ? '' : 's'}',
            style: AppFonts.hint,
          ),
          const SizedBox(height: AppSpacing.sm),
          _PageChips(pages: role.pages),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerRight,
            child: AppButton(
              label: 'Add employee',
              icon: Icons.person_add_alt_1_outlined,
              variant: AppButtonVariant.ghost,
              height: 32,
              onPressed: onUse,
            ),
          ),
        ],
      ),
    );
  }
}

class _NewRoleCard extends StatelessWidget {
  const _NewRoleCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceMuted,
      borderRadius: AppRadius.lgAll,
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 132),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.add_moderator_outlined,
                color: AppColors.primary,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Create custom role',
                style: AppFonts.label.copyWith(color: AppColors.primaryDark),
              ),
              const SizedBox(height: 2),
              Text(
                'Name it and pick its pages',
                textAlign: TextAlign.center,
                style: AppFonts.hint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StaffForm extends StatefulWidget {
  const _StaffForm({
    required this.existing,
    required this.roles,
    required this.initialRole,
    required this.startCustom,
  });

  final StaffMemberModel? existing;
  final List<_RoleDefinition> roles;
  final _RoleDefinition? initialRole;
  final bool startCustom;

  @override
  State<_StaffForm> createState() => _StaffFormState();
}

class _StaffFormState extends State<_StaffForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _username;
  late final TextEditingController _phone;
  late final TextEditingController _password;
  late final TextEditingController _roleName;
  late String _roleValue;
  late final Set<String> _pages;
  String? _pagesError;

  bool get _isCustom => _roleValue == _customRoleValue;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _name = TextEditingController(text: existing?.name ?? '');
    _username = TextEditingController(text: existing?.username ?? '');
    _phone = TextEditingController(text: existing?.mobileNumber ?? '');
    _password = TextEditingController();
    _roleName = TextEditingController();

    if (widget.startCustom) {
      _roleValue = _customRoleValue;
      _pages = {'dashboard'};
    } else if (existing != null) {
      _roleValue = existing.staffRole;
      _pages = {...existing.allowedPages};
    } else {
      final role =
          widget.initialRole ?? widget.roles.firstWhere((r) => !r.isCustom);
      _roleValue = role.name;
      _pages = {...role.pages};
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _phone.dispose();
    _password.dispose();
    _roleName.dispose();
    super.dispose();
  }

  List<AppDropdownItem<String>> get _roleItems {
    final names = {for (final r in widget.roles) r.name};
    return [
      for (final r in widget.roles)
        AppDropdownItem(
          value: r.name,
          label: r.name,
          subtitle: r.isCustom ? 'Custom role' : null,
        ),
      if (!names.contains(_roleValue) && !_isCustom)
        AppDropdownItem(value: _roleValue, label: _roleValue),
      const AppDropdownItem(
        value: _customRoleValue,
        label: 'Create custom role…',
        subtitle: 'Name a new role and choose its pages',
      ),
    ];
  }

  void _selectRole(String? value) {
    if (value == null) return;
    setState(() {
      _roleValue = value;
      _pagesError = null;
      final role = widget.roles.where((r) => r.name == value).firstOrNull;
      if (role != null) {
        _pages
          ..clear()
          ..addAll(role.pages);
      }
    });
  }

  void _togglePage(String key, bool on) {
    setState(() {
      on ? _pages.add(key) : _pages.remove(key);
      _pagesError = null;
      if (!_isCustom) {
        final role = widget.roles
            .where((r) => r.name == _roleValue)
            .firstOrNull;
        final matches =
            role != null &&
            role.pages.length == _pages.length &&
            role.pages.every(_pages.contains);
        if (role != null && !matches && widget.existing == null) {
          _roleName.text = '';
          _roleValue = _customRoleValue;
        }
      }
    });
  }

  void _submit() {
    final valid = _formKey.currentState!.validate();
    if (_pages.isEmpty) {
      setState(() => _pagesError = 'Choose at least one page');
    }
    if (!valid || _pages.isEmpty) return;
    final roleName = _isCustom ? _roleName.text.trim() : _roleValue;
    Navigator.of(context).pop(<String, dynamic>{
      'name': _name.text.trim(),
      if (_username.text.trim().isNotEmpty)
        'username': _username.text.trim().toLowerCase(),
      'mobileNumber': _phone.text.trim(),
      'staffRole': roleName,
      'allowedPages': _orderedPages(_pages),
      if (_password.text.trim().isNotEmpty) 'password': _password.text.trim(),
    });
  }

  String? _validateRoleName(String? value) {
    final name = value?.trim() ?? '';
    if (name.length < 2) return 'Enter a role name (at least 2 characters)';
    if (name.length > 40) return 'Role name must be 40 characters or fewer';
    final clash = widget.roles.any(
      (r) => r.name.toLowerCase() == name.toLowerCase(),
    );
    if (clash) return 'This role already exists. Pick it from the list.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return Form(
      key: _formKey,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final twoCol = constraints.maxWidth >= 560;
          Widget pair(Widget a, Widget b) => twoCol
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: a),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(child: b),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    a,
                    const SizedBox(height: AppSpacing.sm),
                    b,
                  ],
                );

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Employee', style: AppFonts.label),
              const SizedBox(height: AppSpacing.xs),
              pair(
                AppTextField(
                  controller: _name,
                  label: 'Full name',
                  hint: 'e.g. Reshma Nair',
                  validator: (v) =>
                      AppValidators.minLength(v, 2, label: 'Name'),
                ),
                AppTextField(
                  controller: _phone,
                  label: 'Mobile number (optional)',
                  hint: '+919876543210',
                  keyboardType: TextInputType.phone,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              pair(
                AppTextField(
                  controller: _username,
                  label: existing == null ? 'Username (optional)' : 'Username',
                  hint: existing == null
                      ? 'Leave blank to create one'
                      : 'e.g. cashier.reshma',
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    if (existing == null && value.isEmpty) return null;
                    return AppValidators.staffUsername(value);
                  },
                ),
                AppTextField(
                  controller: _password,
                  label: existing == null
                      ? 'Password (optional)'
                      : 'New password (optional)',
                  hint: existing == null
                      ? 'Leave blank to create one'
                      : 'At least 8 characters',
                  obscureText: true,
                  validator: (v) {
                    final value = v?.trim() ?? '';
                    if (value.isEmpty) return null;
                    if (value.length < 8) {
                      return 'Password must be at least 8 characters';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Role and access', style: AppFonts.label),
              const SizedBox(height: AppSpacing.xs),
              pair(
                AppDropdown<String>(
                  label: 'Role',
                  value: _roleValue,
                  searchable: true,
                  items: _roleItems,
                  onChanged: _selectRole,
                ),
                AnimatedSwitcher(
                  duration: AppMotion.of(context, AppMotion.fast),
                  child: _isCustom
                      ? AppTextField(
                          key: const ValueKey('role-name'),
                          controller: _roleName,
                          label: 'New role name',
                          hint: 'e.g. Delivery Supervisor',
                          validator: _validateRoleName,
                        )
                      : const SizedBox.shrink(key: ValueKey('none')),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Pages this role can open',
                      style: AppFonts.note,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      final all = _pages.length == _pageOptions.length;
                      _pages.clear();
                      if (!all) _pages.addAll(_pageOptions.map((p) => p.key));
                      _pagesError = null;
                      if (!_isCustom && widget.existing == null) {
                        _roleValue = _customRoleValue;
                      }
                    }),
                    child: Text(
                      _pages.length == _pageOptions.length
                          ? 'Clear all'
                          : 'Select all',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xxs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final option in _pageOptions)
                    SizedBox(
                      width: twoCol
                          ? (constraints.maxWidth - AppSpacing.xs) / 2
                          : constraints.maxWidth,
                      child: _PageCheckbox(
                        option: option,
                        selected: _pages.contains(option.key),
                        onChanged: (on) => _togglePage(option.key, on),
                      ),
                    ),
                ],
              ),
              if (_pagesError != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _pagesError!,
                  style: AppFonts.hint.copyWith(color: AppColors.error),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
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
                    label: existing == null
                        ? (_isCustom
                              ? 'Create role and employee'
                              : 'Add employee')
                        : 'Save changes',
                    onPressed: _submit,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PageCheckbox extends StatelessWidget {
  const _PageCheckbox({
    required this.option,
    required this.selected,
    required this.onChanged,
  });

  final _PageOption option;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: selected,
      label: option.label,
      child: Material(
        color: selected ? AppColors.primarySurface : AppColors.surface,
        borderRadius: AppRadius.mdAll,
        child: InkWell(
          borderRadius: AppRadius.mdAll,
          onTap: () => onChanged(!selected),
          child: AnimatedContainer(
            duration: AppMotion.of(context, AppMotion.hover),
            padding: const EdgeInsets.fromLTRB(4, 6, AppSpacing.sm, 6),
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdAll,
              border: Border.all(
                color: selected
                    ? AppColors.primary.withValues(alpha: 0.4)
                    : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Checkbox(
                  value: selected,
                  activeColor: AppColors.primary,
                  onChanged: (v) => onChanged(v ?? false),
                ),
                Icon(option.icon, size: 18, color: AppColors.icon),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(option.label, style: AppFonts.label),
                      Text(
                        option.description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.hint,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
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
            tooltip: 'Copy $label',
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
