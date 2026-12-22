import 'dart:math' as math;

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
import '../viewmodels/auth_viewmodel.dart';
import '../widgets/auth_hero_panel.dart';

class LoginView extends ConsumerStatefulWidget {
  const LoginView({super.key, this.isAdminPortal = false});

  final bool isAdminPortal;

  @override
  ConsumerState<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends ConsumerState<LoginView>
    with SingleTickerProviderStateMixin {
  static const double _splitLayoutMinWidth = 960;

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  late final AnimationController _entrance;
  bool _entranceStarted = false;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_entranceStarted) return;
    _entranceStarted = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref
        .read(authProvider.notifier)
        .login(
          _emailController.text,
          _passwordController.text,
          requireAdmin: widget.isAdminPortal,
        );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isSplit = width >= _splitLayoutMinWidth;

    if (isSplit) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            const Expanded(flex: 11, child: AuthHeroPanel()),
            Expanded(
              flex: 9,
              child: _FormPanel(
                entrance: _entrance,
                child: _buildFormCard(isSplit: true),
              ),
            ),
          ],
        ),
      );
    }

    final isMobile = width < AppBreakpoints.tabletMin;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _FormPanel(
        entrance: _entrance,
        header: SizedBox(
          height: isMobile ? 210 : 260,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(36),
            ),
            child: const AuthHeroPanel(compact: true),
          ),
        ),
        child: _buildFormCard(isSplit: false),
      ),
    );
  }

  Widget _buildFormCard({required bool isSplit}) {
    final authState = ref.watch(authProvider);
    final isAdmin = widget.isAdminPortal;

    return Container(
      constraints: const BoxConstraints(
        maxWidth: AppBreakpoints.authFormMaxWidth,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.10),
            blurRadius: 60,
            offset: const Offset(0, 24),
          ),
          BoxShadow(
            color: AppColors.secondary.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: EdgeInsets.all(isSplit ? AppSpacing.xl : AppSpacing.lg),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Reveal(
              animation: _entrance,
              index: 0,
              child: Align(
                alignment: Alignment.centerLeft,
                child: _PortalBadge(isAdmin: isAdmin),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _Reveal(
              animation: _entrance,
              index: 1,
              child: Text(
                isAdmin ? 'Admin sign in' : 'Welcome back',
                style: AppFonts.style(
                  size: 30,
                  weight: FontWeight.w800,
                  height: 1.15,
                  letterSpacing: -0.9,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            _Reveal(
              animation: _entrance,
              index: 2,
              child: Text(
                isAdmin
                    ? 'Authorized Vegham administrators only.'
                    : 'Sign in to manage your shop and products.',
                style: AppFonts.style(
                  size: 14,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (authState.noticeMessage != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _AlertBanner(
                      icon: Icons.info_outline_rounded,
                      message: authState.noticeMessage!,
                      background: AppColors.warningSurface,
                      foreground: AppColors.warning,
                    ),
                  ],
                  if (authState.errorMessage != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    _AlertBanner(
                      icon: Icons.error_outline_rounded,
                      message: authState.errorMessage!,
                      background: AppColors.errorSurface,
                      foreground: AppColors.error,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _Reveal(
              animation: _entrance,
              index: 3,
              child: AppTextField(
                controller: _emailController,
                label: 'Username or Email',
                hint: 'Enter your username or email',
                keyboardType: TextInputType.emailAddress,
                prefixIcon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                validator: AppValidators.usernameOrEmail,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            _Reveal(
              animation: _entrance,
              index: 4,
              child: AppPasswordField(
                controller: _passwordController,
                validator: AppValidators.password,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _Reveal(
              animation: _entrance,
              index: 5,
              child: AppButton(
                label: 'Sign In',
                icon: Icons.arrow_forward_rounded,
                onPressed: _submit,
                isLoading: authState.isSubmitting,
                expandOnMobile: true,
                maxWidth: double.infinity,
                height: 50,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _Reveal(
              animation: _entrance,
              index: 6,
              child: _SwitchPortalPrompt(
                isAdmin: isAdmin,
                disabled: authState.isSubmitting,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormPanel extends StatelessWidget {
  const _FormPanel({required this.entrance, required this.child, this.header});

  final Animation<double> entrance;
  final Widget child;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const _SoftBackdrop(),
        SafeArea(
          top: header == null,
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (header != null)
                    SizedBox(width: double.infinity, child: header),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: _CardEntrance(animation: entrance, child: child),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SoftBackdrop extends StatelessWidget {
  const _SoftBackdrop();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -140,
            right: -120,
            child: _Cloud(size: 420, color: AppColors.primarySurface),
          ),
          Positioned(
            bottom: -160,
            left: -120,
            child: _Cloud(size: 380, color: AppColors.accentSurface),
          ),
        ],
      ),
    );
  }
}

class _Cloud extends StatelessWidget {
  const _Cloud({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}

class _CardEntrance extends StatelessWidget {
  const _CardEntrance({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  static const Curve _curve = Interval(0, 0.6, curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final value = _curve.transform(animation.value);
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(40 * (1 - value), 0),
            child: Transform.scale(scale: 0.96 + 0.04 * value, child: child),
          ),
        );
      },
      child: child,
    );
  }
}

class _Reveal extends StatelessWidget {
  const _Reveal({
    required this.animation,
    required this.index,
    required this.child,
  });

  final Animation<double> animation;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = math.min(0.15 + index * 0.07, 0.6);
    final curve = Interval(start, start + 0.4, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final value = curve.transform(animation.value);
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class _PortalBadge extends StatelessWidget {
  const _PortalBadge({required this.isAdmin});

  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primarySurface,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isAdmin
                ? Icons.admin_panel_settings_rounded
                : Icons.storefront_rounded,
            size: 15,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Text(
            isAdmin ? 'Admin portal' : 'Shop owner portal',
            style: AppFonts.style(
              size: 12,
              weight: FontWeight.w700,
              color: AppColors.primaryDark,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchPortalPrompt extends StatelessWidget {
  const _SwitchPortalPrompt({required this.isAdmin, required this.disabled});

  final bool isAdmin;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.lgAll,
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            isAdmin ? 'Shop owner?' : 'New shop owner?',
            style: AppFonts.style(size: 13, color: AppColors.textSecondary),
          ),
          TextButton(
            onPressed: disabled
                ? null
                : () => context.go(isAdmin ? '/login' : '/register'),
            child: Text(
              isAdmin ? 'Go to Shop Owner Login' : 'Create an account',
              style: AppFonts.style(
                size: 13,
                weight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.icon,
    required this.message,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String message;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: background,
        borderRadius: AppRadius.mdAll,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: AppFonts.style(
                size: 13,
                weight: FontWeight.w500,
                color: foreground,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
