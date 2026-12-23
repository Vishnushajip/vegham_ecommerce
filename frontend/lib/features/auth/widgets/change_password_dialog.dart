import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/validators/app_validators.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../core/widgets/inputs/app_text_field.dart';
import '../viewmodels/auth_viewmodel.dart';

import '../../../core/widgets/icons/app_icon.dart';

class ChangePasswordDialog {
  ChangePasswordDialog._();

  static Future<void> show(BuildContext context) async {
    final changed = await AppDialog.show<bool>(
      context: context,
      title: 'Change password',
      subtitle: 'Use 10 or more characters with upper and lower case letters, a number and a symbol.',
      icon: AppIcons.resetPassword,
      child: const ChangePasswordForm(),
    );
    if (changed == true && context.mounted) {
      AppSnackbar.show(
        context,
        'Password updated. Other devices have been signed out.',
        isSuccess: true,
      );
    }
  }
}

class ChangePasswordForm extends ConsumerStatefulWidget {
  const ChangePasswordForm({
    super.key,
    this.onCompleted,
    this.currentPasswordLabel = 'Current password',
    this.submitLabel = 'Update password',
    this.intro = 'Other devices signed in to this account will be signed out.',
  });

  final VoidCallback? onCompleted;
  final String currentPasswordLabel;
  final String submitLabel;
  final String intro;

  @override
  ConsumerState<ChangePasswordForm> createState() => _ChangePasswordFormState();
}

class _ChangePasswordFormState extends ConsumerState<ChangePasswordForm> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _validateNew(String? value) {
    final policyError = AppValidators.newPassword(value);
    if (policyError != null) return policyError;
    if (value == _current.text) {
      return 'Choose a password different from your current one';
    }
    return null;
  }

  String? _validateConfirm(String? value) {
    final requiredError = AppValidators.required(
      value,
      label: 'Password confirmation',
    );
    if (requiredError != null) return requiredError;
    return value == _next.text ? null : 'Passwords do not match';
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final notifier = ref.read(authProvider.notifier);
    final error = widget.onCompleted == null
        ? await notifier.changePassword(
            currentPassword: _current.text,
            newPassword: _next.text,
          )
        : await notifier.completePasswordSetup(
            currentPassword: _current.text,
            newPassword: _next.text,
          );
    if (!mounted) return;
    if (error == null) {
      if (widget.onCompleted != null) {
        widget.onCompleted!();
      } else {
        Navigator.of(context).pop(true);
      }
      return;
    }
    setState(() {
      _submitting = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.intro, style: AppFonts.note),
          const SizedBox(height: AppSpacing.md),
          if (_error != null) ...[
            _FormAlert(message: _error!),
            const SizedBox(height: AppSpacing.md),
          ],
          AppPasswordField(
            controller: _current,
            label: widget.currentPasswordLabel,
            hint: 'Enter your ${widget.currentPasswordLabel.toLowerCase()}',
            validator: (value) => AppValidators.required(
              value,
              label: widget.currentPasswordLabel,
            ),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppPasswordField(
            controller: _next,
            label: 'New password',
            hint: 'At least 10 characters',
            validator: _validateNew,
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: AppSpacing.sm),
          AppPasswordField(
            controller: _confirm,
            label: 'Confirm new password',
            hint: 'Enter the new password again',
            validator: _validateConfirm,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              if (widget.onCompleted == null)
                AppButton(
                  label: 'Cancel',
                  variant: AppButtonVariant.outlined,
                  onPressed: _submitting
                      ? null
                      : () => Navigator.of(context).pop(false),
                ),
              AppButton(
                label: widget.submitLabel,
                icon: AppIcons.resetPassword,
                isLoading: _submitting,
                onPressed: _submit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FormAlert extends StatelessWidget {
  const _FormAlert({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.sm),
        decoration: BoxDecoration(
          color: AppColors.errorSurface,
          borderRadius: AppRadius.mdAll,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppIcon(AppIcons.error, size: 18, color: AppColors.error),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                message,
                style: AppFonts.style(
                  size: 13,
                  weight: FontWeight.w500,
                  color: AppColors.error,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
