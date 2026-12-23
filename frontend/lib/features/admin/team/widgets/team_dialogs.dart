import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/data/app_credential_field.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/dropdowns/app_dropdown.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/inputs/app_check_tile.dart';
import '../models/iam_models.dart';

class CredentialsDialog extends StatelessWidget {
  const CredentialsDialog({
    super.key,
    required this.name,
    required this.credentials,
  });

  final String name;
  final IssuedCredentials credentials;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String name,
    required IssuedCredentials credentials,
  }) {
    return AppDialog.show<void>(
      context: context,
      title: title,
      subtitle: 'Share these details with $name. The password is shown once.',
      icon: AppIcons.key,
      tone: AppTone.mint,
      maxWidth: 480,
      child: CredentialsDialog(name: name, credentials: credentials),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCredentialField(label: 'Username', value: credentials.username),
        const SizedBox(height: AppSpacing.sm),
        AppCredentialField(
          label: 'Temporary password',
          value: credentials.temporaryPassword,
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.sm),
          decoration: BoxDecoration(
            color: AppColors.primarySurface,
            borderRadius: AppRadius.mdAll,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppIcon(AppIcons.info, size: 18, color: AppColors.primary),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  '$name signs in on the admin sign-in page with this '
                  'username and will be asked to choose a new password first.',
                  style: AppFonts.note.copyWith(color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Align(
          alignment: Alignment.centerRight,
          child: AppButton(
            label: 'Done',
            icon: AppIcons.check,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
      ],
    );
  }
}

typedef DeleteRoleRequest = ({
  String? reassignToRoleId,
  bool removeFromMembers,
});

class DeleteRoleDialog extends StatefulWidget {
  const DeleteRoleDialog({
    super.key,
    required this.role,
    required this.alternatives,
  });

  final TeamRole role;
  final List<TeamRole> alternatives;

  static Future<DeleteRoleRequest?> show(
    BuildContext context, {
    required TeamRole role,
    required List<TeamRole> alternatives,
  }) {
    return AppDialog.show<DeleteRoleRequest>(
      context: context,
      title: 'Delete ${role.name}',
      subtitle:
          '${role.memberCount} ${role.memberCount == 1 ? 'person has' : 'people have'} this role.',
      icon: AppIcons.delete,
      tone: AppTone.rose,
      maxWidth: 480,
      child: DeleteRoleDialog(role: role, alternatives: alternatives),
    );
  }

  @override
  State<DeleteRoleDialog> createState() => _DeleteRoleDialogState();
}

class _DeleteRoleDialogState extends State<DeleteRoleDialog> {
  String? _reassignTo;
  bool _removeAccess = false;

  bool get _canDelete => _reassignTo != null || _removeAccess;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Choose what happens to the people who have this role.',
          style: AppFonts.note,
        ),
        const SizedBox(height: AppSpacing.md),
        AppDropdown<String>(
          label: 'Move them to',
          hint: 'Select a role',
          items: [
            for (final role in widget.alternatives)
              AppDropdownItem(value: role.id, label: role.name),
          ],
          value: _reassignTo,
          allowClear: true,
          searchable: widget.alternatives.length > 6,
          onChanged: (value) => setState(() {
            _reassignTo = value;
            if (value != null) _removeAccess = false;
          }),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCheckTile(
          title: 'Remove this access instead',
          description: 'They keep their other roles but lose this one.',
          value: _removeAccess,
          onChanged: (value) => setState(() {
            _removeAccess = value;
            if (value) _reassignTo = null;
          }),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            AppButton(
              label: 'Keep role',
              variant: AppButtonVariant.outlined,
              onPressed: () => Navigator.of(context).pop(),
            ),
            AppButton(
              label: 'Delete role',
              icon: AppIcons.delete,
              variant: AppButtonVariant.danger,
              onPressed: _canDelete
                  ? () => Navigator.of(context).pop((
                      reassignToRoleId: _reassignTo,
                      removeFromMembers: _removeAccess,
                    ))
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}
