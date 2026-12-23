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

class LoginView extends ConsumerStatefulWidget {
  const LoginView({super.key, this.isAdminPortal = false});

  final bool isAdminPortal;

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) {
        ref.read(authProvider.notifier).clearMessages(keepNotice: true);
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authProvider).isSubmitting) return;
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await ref
        .read(authProvider.notifier)
        .login(
          _emailController.text,
          _passwordController.text,
          requireAdmin: widget.isAdminPortal,
        );
    if (ok) TextInput.finishAutofillContext();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final isAdmin = widget.isAdminPortal;

    return AuthScaffold(
      hero: isAdmin ? AuthHeroContent.admin : AuthHeroContent.shop,
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AuthFormHeader(
                badgeIcon: isAdmin ? AppIcons.roles : AppIcons.shop,
                badgeLabel: isAdmin ? 'Admin portal' : 'Shop owner portal',
                title: isAdmin ? 'Admin sign in' : 'Welcome back',
                subtitle: isAdmin
                    ? 'Sign in to review shops and manage the platform.'
                    : 'Sign in to manage your shop and products.',
              ),
              AuthBanners(
                notice: authState.noticeMessage,
                error: authState.errorMessage,
              ),
              const SizedBox(height: AppSpacing.lg + AppSpacing.xxs),
              AuthReveal(
                index: 3,
                child: AppTextField(
                  controller: _emailController,
                  label: 'Email or Username',
                  hint: 'Enter your email or username',
                  keyboardType: TextInputType.text,
                  prefixIcon: AppIcons.user,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username],
                  validator: AppValidators.usernameOrEmail,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AuthReveal(
                index: 4,
                child: AppPasswordField(
                  controller: _passwordController,
                  validator: AppValidators.password,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                ),
              ),
              const SizedBox(height: AppSpacing.lg + AppSpacing.xxs),
              AuthReveal(
                index: 5,
                child: AppButton(
                  label: 'Sign in',
                  icon: AppIcons.forward,
                  onPressed: _submit,
                  isLoading: authState.isSubmitting,
                  expand: true,
                  height: 52,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AuthReveal(
                index: 6,
                child: AuthAlternative(
                  question: isAdmin ? 'Shop owner?' : 'New shop owner?',
                  actionLabel: isAdmin
                      ? 'Go to Shop Owner Login'
                      : 'Create an account',
                  icon: isAdmin ? AppIcons.shop : AppIcons.addUser,
                  onPressed: authState.isSubmitting
                      ? null
                      : () => context.go(isAdmin ? '/login' : '/register'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
