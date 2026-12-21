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

class LoginView extends ConsumerStatefulWidget {
  const LoginView({super.key});

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(authProvider.notifier).login(
          _emailController.text,
          _passwordController.text,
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
                        const Center(child: AppBrandMark(size: 44)),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Welcome back',
                          style: AppFonts.pageTitle,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          'Sign in to manage shops, approvals, or your store catalog.',
                          style: AppFonts.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                        if (authState.noticeMessage != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          _AlertBanner(
                            message: authState.noticeMessage!,
                            bg: AppColors.warningSurface,
                            fg: AppColors.warning,
                          ),
                        ],
                        if (authState.errorMessage != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          _AlertBanner(
                            message: authState.errorMessage!,
                            bg: AppColors.errorSurface,
                            fg: AppColors.error,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        AppTextField(
                          controller: _emailController,
                          label: 'Email Address',
                          hint: 'you@vegham.demo',
                          keyboardType: TextInputType.emailAddress,
                          prefixIcon: Icons.mail_outline_rounded,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          validator: AppValidators.email,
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
                          label: 'Sign In',
                          onPressed: _submit,
                          isLoading: authState.isSubmitting,
                          expandOnMobile: true,
                          maxWidth: double.infinity,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const Divider(),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'New shop owner? ',
                              style: AppFonts.bodySmall,
                            ),
                            TextButton(
                              onPressed: authState.isSubmitting
                                  ? null
                                  : () => context.go('/register'),
                              child: Text(
                                'Create an account',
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

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.message,
    required this.bg,
    required this.fg,
  });

  final String message;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.mdAll,
      ),
      child: Text(
        message,
        style: AppFonts.bodySmall.copyWith(color: fg),
      ),
    );
  }
}
