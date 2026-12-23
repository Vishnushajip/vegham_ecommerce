import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/validators/app_validators.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/inputs/app_check_tile.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../shared/models/domain_models.dart';
import '../models/iam_models.dart';

class MemberFormResult {
  const MemberFormResult({required this.payload, required this.roles});

  final Map<String, dynamic> payload;
  final List<TeamRoleRef> roles;
}

class MemberFormDialog extends StatefulWidget {
  const MemberFormDialog({
    super.key,
    required this.roles,
    required this.canAssignSuperAdmin,
    required this.canChangeUsername,
    this.member,
  });

  final List<TeamRole> roles;
  final bool canAssignSuperAdmin;
  final bool canChangeUsername;
  final TeamMember? member;

  static Future<MemberFormResult?> show(
    BuildContext context, {
    required List<TeamRole> roles,
    required bool canAssignSuperAdmin,
    required bool canChangeUsername,
    TeamMember? member,
  }) {
    return AppDialog.show<MemberFormResult>(
      context: context,
      title: member == null ? 'Add team member' : 'Edit ${member.name}',
      subtitle: member == null
          ? 'They get their own sign-in and only the pages their roles allow.'
          : 'Update their details and what they can access.',
      icon: member == null ? AppIcons.addUser : AppIcons.editUser,
      tone: AppTone.violet,
      maxWidth: 600,
      child: MemberFormDialog(
        roles: roles,
        canAssignSuperAdmin: canAssignSuperAdmin,
        canChangeUsername: canChangeUsername,
        member: member,
      ),
    );
  }

  @override
  State<MemberFormDialog> createState() => _MemberFormDialogState();
}

class _MemberFormDialogState extends State<MemberFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.member?.name ?? '');
  late final _jobTitle = TextEditingController(
    text: widget.member?.jobTitle ?? '',
  );
  late final _email = TextEditingController(text: widget.member?.email ?? '');
  late final _mobile = TextEditingController(
    text: widget.member?.mobileNumber ?? '',
  );
  late final _username = TextEditingController(
    text: widget.member?.username ?? '',
  );
  late final Set<String> _roleIds = {...?widget.member?.roleIds};
  String? _rolesError;

  bool get _isEdit => widget.member != null;

  List<TeamRole> get _assignable => [
    for (final role in widget.roles)
      if (!role.isPending &&
          (role.isSuperAdmin ? widget.canAssignSuperAdmin : !role.isSystem) &&
          (role.isActive || _roleIds.contains(role.id)))
        role,
  ];

  @override
  void dispose() {
    _name.dispose();
    _jobTitle.dispose();
    _email.dispose();
    _mobile.dispose();
    _username.dispose();
    super.dispose();
  }

  void _toggleRole(TeamRole role, bool on) {
    setState(() {
      _rolesError = null;
      if (!on) {
        _roleIds.remove(role.id);
      } else if (role.isSuperAdmin) {
        _roleIds
          ..clear()
          ..add(role.id);
      } else {
        _roleIds
          ..remove(superAdminRoleId)
          ..add(role.id);
      }
    });
  }

  String? _optionalEmail(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return AppValidators.email(value);
  }

  String? _optionalPhone(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    return AppValidators.phone(value);
  }

  String? _optionalUsername(String? value) {
    if (value == null || value.trim().isEmpty) {
      return _isEdit ? 'Username is required' : null;
    }
    return AppValidators.staffUsername(value);
  }

  void _submit() {
    final valid = _formKey.currentState!.validate();
    if (_roleIds.isEmpty) {
      setState(() => _rolesError = 'Choose at least one role.');
      return;
    }
    if (!valid) return;

    final name = _name.text.trim();
    final jobTitle = _jobTitle.text.trim();
    final email = _email.text.trim().toLowerCase();
    final mobile = _mobile.text.replaceAll(RegExp(r'[\s-]'), '').trim();
    final username = _username.text.trim().toLowerCase();
    final orderedRoles = [
      for (final role in widget.roles)
        if (_roleIds.contains(role.id)) role,
    ];
    final roleIds = [for (final role in orderedRoles) role.id];
    final member = widget.member;

    final Map<String, dynamic> payload;
    if (member == null) {
      payload = {
        'name': name,
        'roleIds': roleIds,
        if (jobTitle.isNotEmpty) 'jobTitle': jobTitle,
        if (email.isNotEmpty) 'email': email,
        if (mobile.isNotEmpty) 'mobileNumber': mobile,
        if (username.isNotEmpty) 'username': username,
      };
    } else {
      final rolesChanged =
          roleIds.length != member.roleIds.length ||
          !roleIds.every(member.roleIds.contains);
      payload = {
        if (name != member.name) 'name': name,
        if (jobTitle != member.jobTitle) 'jobTitle': jobTitle,
        if (email.isNotEmpty && email != member.email) 'email': email,
        if (mobile.isNotEmpty && mobile != member.mobileNumber)
          'mobileNumber': mobile,
        if (widget.canChangeUsername && username != member.username)
          'username': username,
        if (rolesChanged) 'roleIds': roleIds,
      };
      if (payload.isEmpty) {
        Navigator.of(context).pop();
        return;
      }
    }

    Navigator.of(context).pop(
      MemberFormResult(
        payload: payload,
        roles: [
          for (final role in orderedRoles)
            TeamRoleRef(id: role.id, name: role.name, isActive: role.isActive),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final superAdminChosen = _roleIds.contains(superAdminRoleId);
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFieldPair(
            first: AppTextField(
              controller: _name,
              label: 'Full name',
              prefixIcon: AppIcons.user,
              textInputAction: TextInputAction.next,
              validator: (value) =>
                  AppValidators.minLength(value, 2, label: 'Full name'),
            ),
            second: AppTextField(
              controller: _jobTitle,
              label: 'Job title (optional)',
              hint: 'e.g. Operations lead',
              prefixIcon: AppIcons.staff,
              textInputAction: TextInputAction.next,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppFieldPair(
            first: AppTextField(
              controller: _email,
              label: 'Contact email (optional)',
              prefixIcon: AppIcons.mail,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: _optionalEmail,
            ),
            second: AppTextField(
              controller: _mobile,
              label: 'Mobile (optional)',
              prefixIcon: AppIcons.phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              validator: _optionalPhone,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _username,
            label: _isEdit ? 'Username' : 'Username (optional)',
            hint: 'e.g. priya.ops',
            helper: _isEdit
                ? (widget.canChangeUsername
                      ? 'Changing the username changes how they sign in.'
                      : 'You need credential permissions to change this.')
                : 'Leave empty to create one from their name.',
            prefixIcon: AppIcons.key,
            enabled: !_isEdit || widget.canChangeUsername,
            validator: _optionalUsername,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Roles', style: AppFonts.sectionTitle),
          const SizedBox(height: 2),
          Text(
            'Their access is the combination of every role you tick.',
            style: AppFonts.hint,
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_assignable.isEmpty)
            Text(
              'Create a role first, then assign it here.',
              style: AppFonts.note,
            )
          else
            for (final role in _assignable) ...[
              AppCheckTile(
                title: role.isActive ? role.name : '${role.name} (inactive)',
                description: role.isSuperAdmin
                    ? 'Full control of the platform, including other admins.'
                    : superAdminChosen
                    ? 'Super Admin already includes this access.'
                    : _roleSummary(role),
                icon: role.isSuperAdmin ? AppIcons.crown : AppIcons.roles,
                value: _roleIds.contains(role.id),
                enabled:
                    (role.isActive || _roleIds.contains(role.id)) &&
                    (role.isSuperAdmin || !superAdminChosen),
                onChanged: (on) => _toggleRole(role, on),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
          if (_rolesError != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: Text(
                _rolesError!,
                style: AppFonts.note.copyWith(color: AppColors.error),
              ),
            ),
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
                label: _isEdit ? 'Save changes' : 'Create sign-in',
                icon: _isEdit ? AppIcons.check : AppIcons.addUser,
                onPressed: _submit,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _roleSummary(TeamRole role) {
    final pages = AdminPage.pagesGrantedBy(role.permissions);
    if (pages.isEmpty) return 'No admin pages';
    return 'Opens ${pages.map(AdminPage.labelFor).join(', ')}';
  }
}
