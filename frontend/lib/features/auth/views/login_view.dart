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
    final isWide = MediaQuery.sizeOf(context).width >= 960;

    final formCard = ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: AppBreakpoints.authFormMaxWidth,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.xlAll,
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: AppColors.secondary.withValues(alpha: 0.06),
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!isWide) ...[
                const Center(child: AppBrandMark(size: 44)),
                const SizedBox(height: AppSpacing.lg),
              ],
              Text(
                'Welcome back',
                style: AppFonts.pageTitle,
                textAlign: isWide ? TextAlign.left : TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Sign in to manage shops, approvals, or your store catalog.',
                style: AppFonts.bodySmall,
                textAlign: isWide ? TextAlign.left : TextAlign.center,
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
                label: 'Username or Email',
                hint: 'admin or owner@example.com',
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: AppValidators.usernameOrEmail,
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
                  Text('New shop owner? ', style: AppFonts.bodySmall),
                  TextButton(
                    onPressed: authState.isSubmitting
                        ? null
                        : () => context.go('/register'),
                    child: Text(
                      'Create an account',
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

    if (!isWide) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: formCard,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          Expanded(
            flex: 5,
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            ClipRRect(
                              borderRadius: AppRadius.mdAll,
                              child: Image.asset(
                                'assets/images/vegham_logo.png',
                                width: 42,
                                height: 42,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const SizedBox.shrink(),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Text(
                              'Vegham Delivery',
                              style: AppFonts.sectionTitle.copyWith(
                                color: AppColors.textOnPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: AppRadius.xlAll,
                              child: Image.asset(
                                'assets/images/splash_hero.jpg',
                                height: 190,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(
                              'Powering local stores across every delivery zone.',
                              style: AppFonts.displayHeading.copyWith(
                                color: AppColors.textOnPrimary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Review partner shop registrations, monitor real-time catalog inventory, and manage products from one unified portal.',
                              style: AppFonts.bodyLarge.copyWith(
                                color: AppColors.textOnPrimary.withValues(
                                  alpha: 0.85,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.xs,
                          children: [
                            _HeroPill(
                              icon: Icons.verified_user_outlined,
                              label: 'JWT Secured',
                            ),
                            _HeroPill(
                              icon: Icons.bolt_rounded,
                              label: 'WebAssembly Fast',
                            ),
                            _HeroPill(
                              icon: Icons.location_on_outlined,
                              label: 'Zones 1–6',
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
          Expanded(
            flex: 6,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: formCard,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.textOnPrimary.withValues(alpha: 0.14),
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.textOnPrimary),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppFonts.caption.copyWith(color: AppColors.textOnPrimary),
          ),
        ],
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
