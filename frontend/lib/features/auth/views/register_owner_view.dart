import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/validators/app_validators.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/inputs/app_text_field.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../widgets/auth_hero_panel.dart';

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
    final width = MediaQuery.sizeOf(context).width;
    final form = _buildForm(isWide: width >= 960);

    if (width >= 960) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            const Expanded(flex: 11, child: AuthHeroPanel()),
            Expanded(
              flex: 9,
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: form,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: form,
          ),
        ),
      ),
    );
  }

  Widget _buildForm({required bool isWide}) {
    final authState = ref.watch(authProvider);
    return Container(
      constraints: const BoxConstraints(
        maxWidth: AppBreakpoints.authFormMaxWidth,
      ),
      padding: EdgeInsets.all(isWide ? AppSpacing.xl : AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Create your account',
                style: AppFonts.style(
                  size: 26,
                  weight: FontWeight.w700,
                  height: 1.2,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Sign up, then register your shop for approval.',
                style: AppFonts.note,
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                alignment: Alignment.topCenter,
                child: authState.errorMessage == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.md),
                        child: Container(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: AppColors.errorSurface,
                            borderRadius: AppRadius.mdAll,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 18,
                                color: AppColors.error,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  authState.errorMessage!,
                                  style: AppFonts.note.copyWith(
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                controller: _nameController,
                label: 'Full name',
                hint: 'Enter your name',
                prefixIcon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                validator: (v) => AppValidators.minLength(v, 2, label: 'Name'),
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _emailController,
                label: 'Email address',
                hint: 'owner@example.com',
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.mail_outline_rounded,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: AppValidators.email,
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                controller: _mobileController,
                label: 'Mobile number',
                hint: '+919876543210',
                keyboardType: TextInputType.phone,
                prefixIcon: Icons.phone_outlined,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumber],
                validator: AppValidators.phone,
              ),
              const SizedBox(height: AppSpacing.md),
              AppPasswordField(
                controller: _passwordController,
                validator: AppValidators.password,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                label: 'Create account',
                onPressed: _submit,
                isLoading: authState.isSubmitting,
                expandOnMobile: true,
                maxWidth: double.infinity,
                height: 50,
              ),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Already registered?', style: AppFonts.note),
                  TextButton(
                    onPressed: authState.isSubmitting
                        ? null
                        : () => context.go('/login'),
                    child: Text(
                      'Sign in',
                      style: AppFonts.label.copyWith(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
