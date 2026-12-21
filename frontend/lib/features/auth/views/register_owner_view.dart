import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/validators/app_validators.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/inputs/app_text_field.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../viewmodels/auth_viewmodel.dart';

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
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(authProvider.notifier).registerOwner(
          name: _nameController.text,
          email: _emailController.text,
          mobileNumber: _mobileController.text,
          password: _passwordController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppBreakpoints.authFormMaxWidth,
              ),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: AppBrandMark(size: 40)),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Shop Owner Sign Up',
                          style: AppFonts.pageTitle,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Create your account to register your shop on Vegham.',
                          style: AppFonts.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        if (authState.errorMessage != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: AppColors.errorSurface,
                              borderRadius: AppRadius.mdAll,
                            ),
                            child: Text(
                              authState.errorMessage!,
                              style: AppFonts.bodySmall.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        AppTextField(
                          controller: _nameController,
                          label: 'Full Name',
                          hint: 'Enter your name',
                          prefixIcon: Icons.person_outline_rounded,
                          textInputAction: TextInputAction.next,
                          validator: (v) =>
                              AppValidators.minLength(v, 2, label: 'Name'),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _emailController,
                          label: 'Email Address',
                          hint: 'owner@example.com',
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: Icons.mail_outline_rounded,
                          textInputAction: TextInputAction.next,
                          validator: AppValidators.email,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppTextField(
                          controller: _mobileController,
                          label: 'Mobile Number',
                          hint: '+919876543210',
                          keyboardType: TextInputType.phone,
                          prefixIcon: Icons.phone_outlined,
                          textInputAction: TextInputAction.next,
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
                          label: 'Create Account',
                          onPressed: _submit,
                          isLoading: authState.isSubmitting,
                          expandOnMobile: true,
                          maxWidth: double.infinity,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Already registered? ',
                              style: AppFonts.bodySmall,
                            ),
                            TextButton(
                              onPressed: authState.isSubmitting
                                  ? null
                                  : () => context.go('/login'),
                              child: Text(
                                'Sign in',
                                style: AppFonts.label.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
