import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/validators/app_validators.dart';
import '../../../../core/widgets/buttons/app_button.dart';
import '../../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../../core/widgets/icons/app_icon.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/loaders/app_loading.dart';
import '../../../../core/widgets/states/app_states.dart';
import '../../../shared/models/domain_models.dart';
import '../repositories/shop_repository.dart';
import '../viewmodels/admin_shop_detail_viewmodel.dart';

class ShopOwnerLoginDialog extends ConsumerWidget {
  const ShopOwnerLoginDialog({super.key, required this.shop});

  final ShopModel shop;

  static Future<Map<String, dynamic>?> show(
    BuildContext context, {
    required ShopModel shop,
  }) {
    return AppDialog.show<Map<String, dynamic>>(
      context: context,
      title: 'Owner sign-in',
      subtitle: 'Change how the owner of ${shop.shopName} signs in.',
      icon: AppIcons.key,
      tone: AppTone.amber,
      maxWidth: 520,
      child: ShopOwnerLoginDialog(shop: shop),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(shopOwnerAccountProvider(shop.id));
    return owner.when(
      loading: () => const SizedBox(
        height: 220,
        child: AppLoading(label: 'Loading owner account'),
      ),
      error: (error, _) => AppError(
        message: AppException.describe(error),
        onRetry: () => ref.invalidate(shopOwnerAccountProvider(shop.id)),
      ),
      data: (account) => _OwnerLoginForm(account: account),
    );
  }
}

class _OwnerLoginForm extends StatefulWidget {
  const _OwnerLoginForm({required this.account});

  final ShopOwnerAccount account;

  @override
  State<_OwnerLoginForm> createState() => _OwnerLoginFormState();
}

class _OwnerLoginFormState extends State<_OwnerLoginForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.account.name);
  late final _email = TextEditingController(text: widget.account.email);
  late final _mobile = TextEditingController(text: widget.account.mobileNumber);
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String? _notice;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _mobile.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return null;
    if (value.length < 6) return 'Password must be at least 6 characters';
    if (value.length > 64) return 'Password must be 64 characters or fewer';
    return null;
  }

  String? _validateConfirm(String? value) {
    if (_password.text.isEmpty) return null;
    if (value != _password.text) return 'Passwords do not match';
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final name = _name.text.trim();
    final email = _email.text.trim().toLowerCase();
    final mobile = _mobile.text.replaceAll(RegExp(r'[\s-]'), '').trim();
    final payload = <String, dynamic>{
      if (name != widget.account.name) 'name': name,
      if (email != widget.account.email) 'email': email,
      if (mobile != widget.account.mobileNumber) 'mobileNumber': mobile,
      if (_password.text.isNotEmpty) 'password': _password.text,
    };
    if (payload.isEmpty) {
      setState(() => _notice = 'Nothing has changed yet.');
      return;
    }
    Navigator.of(context).pop(payload);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: _name,
            label: 'Owner name',
            prefixIcon: AppIcons.user,
            textInputAction: TextInputAction.next,
            validator: (value) =>
                AppValidators.minLength(value, 2, label: 'Owner name'),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _email,
            label: 'Sign-in email',
            prefixIcon: AppIcons.mail,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.email],
            validator: AppValidators.email,
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _mobile,
            label: 'Mobile number',
            prefixIcon: AppIcons.phone,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            validator: AppValidators.phone,
          ),
          const SizedBox(height: AppSpacing.md),
          AppPasswordField(
            controller: _password,
            label: 'New password (optional)',
            hint: 'Leave empty to keep the current password',
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.next,
            validator: _validatePassword,
          ),
          const SizedBox(height: AppSpacing.md),
          AppPasswordField(
            controller: _confirm,
            label: 'Confirm new password',
            hint: 'Type the new password again',
            autofillHints: const [AutofillHints.newPassword],
            textInputAction: TextInputAction.done,
            validator: _validateConfirm,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.amberSurface,
              borderRadius: AppRadius.mdAll,
              border: Border.all(color: AppColors.amberBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppIcon(AppIcons.info, size: 18, color: AppColors.amber),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    'Changing the email or password signs the owner out on '
                    'every device. Share the new details with them directly.',
                    style: AppFonts.note.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_notice != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _notice!,
              style: AppFonts.note.copyWith(color: AppColors.textSecondary),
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
                label: 'Save sign-in',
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
