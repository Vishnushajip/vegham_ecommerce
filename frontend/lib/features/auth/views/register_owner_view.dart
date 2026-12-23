import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/validators/app_validators.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/icons/app_icon.dart';
import '../../../core/widgets/inputs/app_text_field.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../widgets/auth_form_widgets.dart';
import '../widgets/auth_hero_panel.dart';
import '../widgets/auth_scaffold.dart';

class RegisterOwnerView extends ConsumerStatefulWidget {
  const RegisterOwnerView({super.key});

  @override
  ConsumerState<RegisterOwnerView> createState() => _RegisterOwnerViewState();
}

class _RegisterOwnerViewState extends ConsumerState<RegisterOwnerView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.read(authProvider.notifier).clearMessages();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authProvider).isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await ref
        .read(authProvider.notifier)
        .registerOwner(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          mobileNumber: _mobileController.text.replaceAll(RegExp(r'[\s-]'), ''),
          password: _passwordController.text,
        );
    if (ok) TextInput.finishAutofillContext();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    const fieldGap = SizedBox(height: AppSpacing.sm + AppSpacing.xxs);

    return AuthScaffold(
      hero: AuthHeroContent.register,
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AuthFormHeader(
                badgeIcon: AppIcons.addUser,
                badgeLabel: 'New shop owner',
                title: 'Create your account',
                subtitle: 'Sign up, then register your shop for approval.',
              ),
              AuthBanners(error: authState.errorMessage),
              const SizedBox(height: AppSpacing.lg),
              AuthReveal(
                index: 3,
                child: AppTextField(
                  controller: _nameController,
                  label: 'Full name',
                  hint: 'Enter your name',
                  prefixIcon: AppIcons.user,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) =>
                      AppValidators.minLength(v, 2, label: 'Name'),
                ),
              ),
              fieldGap,
              AuthReveal(
                index: 4,
                child: AppTextField(
                  controller: _emailController,
                  label: 'Email address',
                  hint: 'owner@example.com',
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: AppIcons.mail,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: AppValidators.email,
                ),
              ),
              fieldGap,
              AuthReveal(
                index: 5,
                child: AppTextField(
                  controller: _mobileController,
                  label: 'Mobile number',
                  hint: '+919876543210',
                  keyboardType: TextInputType.phone,
                  prefixIcon: AppIcons.phone,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  validator: AppValidators.phone,
                ),
              ),
              fieldGap,
              AuthReveal(
                index: 6,
                child: AppPasswordField(
                  controller: _passwordController,
                  validator: AppValidators.password,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.newPassword],
                  onFieldSubmitted: (_) => _submit(),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AuthReveal(
                index: 7,
                child: AppButton(
                  label: 'Create account',
                  icon: AppIcons.forward,
                  onPressed: _submit,
                  isLoading: authState.isSubmitting,
                  expand: true,
                  height: 52,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AuthReveal(
                index: 8,
                child: AuthAlternative(
                  question: 'Already registered?',
                  actionLabel: 'Sign in',
                  icon: AppIcons.openAccount,
                  onPressed: authState.isSubmitting
                      ? null
                      : () => context.go('/login'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
