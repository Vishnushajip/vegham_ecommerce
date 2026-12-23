import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../core/widgets/icons/app_icon.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../core/widgets/layouts/app_shell_navigation.dart';
import '../../../core/widgets/motion/app_fade_in.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../auth/widgets/change_password_dialog.dart';
import '../../shared/models/domain_models.dart';

class ShopStatusView extends ConsumerStatefulWidget {
  const ShopStatusView({super.key, required this.shop});

  final ShopModel shop;

  @override
  ConsumerState<ShopStatusView> createState() => _ShopStatusViewState();
}

class _ShopStatusViewState extends ConsumerState<ShopStatusView> {
  bool _checking = false;

  Future<void> _checkStatus() async {
    if (_checking) return;
    setState(() => _checking = true);
    final before = widget.shop;
    final ok = await ref.read(authProvider.notifier).refreshProfile();
    if (!mounted) return;
    setState(() => _checking = false);
    final after = ref.read(authProvider).shop;
    if (!ok) {
      AppSnackbar.show(
        context,
        'Could not check your status. Please try again.',
        isError: true,
      );
    } else if (after != null &&
        after.approvalStatus == before.approvalStatus &&
        after.isActive == before.isActive) {
      AppSnackbar.show(context, 'No change yet. We will keep your place.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = widget.shop;
    final user = ref.watch(authProvider.select((s) => s.user));
    final status = _StatusCopy.of(shop);
    final isMobile = AppBreakpoints.isMobile(context);
    final submitted = AppFormatters.date(
      DateTime.tryParse(shop.createdAt)?.toLocal(),
    );
    final reason = (shop.rejectionReason ?? '').trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppMobileTopBar(
        title: shop.shopName,
        subtitle: status.title,
        trailing: AppProfileMenuButton(
          profile: AppProfileInfo(
            name: user?.name ?? shop.ownerName,
            email: user?.email ?? shop.email,
            roleLabel: 'Shop Owner',
            phone: user?.mobileNumber,
          ),
          shop: AppProfileShopInfo(
            name: shop.shopName,
            address: shop.address,
            phone: shop.mobileNumber,
            email: shop.email,
            zone: shop.deliveryZone,
            photoPath: shop.photographPath,
          ),
          compact: true,
          onChangePassword: () => ChangePasswordDialog.show(context),
          onLogout: () => ref.read(authProvider.notifier).logout(),
        ),
      ),
      body: AppRefreshIndicator(
        onRefresh: _checkStatus,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.md),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - AppSpacing.md * 2,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: AppFadeIn(
                    child: AppCard(
                      padding: EdgeInsets.zero,
                      radius: AppRadius.xlAll,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(AppRadius.xl),
                            ),
                            child: _StatusHeader(
                              status: status,
                              compact: isMobile,
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.all(
                              isMobile ? AppSpacing.md : AppSpacing.lg,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _StatusTracker(
                                  steps: status.steps(submitted: submitted),
                                ),
                                if (reason.isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.md),
                                  _ReasonBox(reason: reason),
                                ],
                                const SizedBox(height: AppSpacing.md),
                                _ShopSummary(
                                  shop: shop,
                                  status: status,
                                  submitted: submitted,
                                ),
                                const SizedBox(height: AppSpacing.lg),
                                Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: AppSpacing.xs,
                                  children: [
                                    AppButton(
                                      label: 'Check status',
                                      icon: AppIcons.refresh,
                                      isLoading: _checking,
                                      onPressed: _checkStatus,
                                    ),
                                    AppButton(
                                      label: 'Sign out',
                                      icon: AppIcons.signOut,
                                      variant: AppButtonVariant.outlined,
                                      onPressed: () => confirmAndLogout(
                                        context,
                                        () => ref
                                            .read(authProvider.notifier)
                                            .logout(),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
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
      ),
    );
  }
}

class _StatusHeader extends StatefulWidget {
  const _StatusHeader({required this.status, required this.compact});

  final _StatusCopy status;
  final bool compact;

  @override
  State<_StatusHeader> createState() => _StatusHeaderState();
}

class _StatusHeaderState extends State<_StatusHeader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );
  bool _configured = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_configured) return;
    _configured = true;
    if (widget.status.waiting && !AppMotion.reduced(context)) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.status;
    final tone = status.tone;
    return Container(
      padding: EdgeInsets.all(widget.compact ? AppSpacing.md : AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [tone.surface, AppColors.surface],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            height: 64,
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) {
                final value = _pulse.value;
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    if (status.waiting)
                      Transform.scale(
                        scale: 0.8 + 0.35 * value,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: tone.foreground.withValues(
                              alpha: 0.18 * (1 - value),
                            ),
                          ),
                        ),
                      ),
                    child!,
                  ],
                );
              },
              child: Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  boxShadow: AppColors.softShadow,
                ),
                child: AppIcon(status.icon, size: 28, color: tone.foreground),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  status.title,
                  style: AppFonts.title.copyWith(
                    fontSize: widget.compact ? 21 : 24,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(status.message, style: AppFonts.note),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _StepState { done, current, failed, upcoming }

class _StatusStep {
  const _StatusStep(this.label, this.caption, this.state);

  final String label;
  final String caption;
  final _StepState state;
}

class _StatusTracker extends StatelessWidget {
  const _StatusTracker({required this.steps});

  final List<_StatusStep> steps;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    children: [
                      _StepDot(step: steps[i], index: i),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Center(
                            child: Container(
                              width: 2,
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              decoration: BoxDecoration(
                                color: steps[i].state == _StepState.done
                                    ? AppColors.primary
                                    : AppColors.border,
                                borderRadius: AppRadius.pillAll,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: 3,
                      bottom: i < steps.length - 1 ? AppSpacing.md : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          steps[i].label,
                          style: AppFonts.label.copyWith(
                            color: steps[i].state == _StepState.upcoming
                                ? AppColors.textMuted
                                : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(steps[i].caption, style: AppFonts.hint),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.step, required this.index});

  final _StatusStep step;
  final int index;

  @override
  Widget build(BuildContext context) {
    final (Color background, Widget child) = switch (step.state) {
      _StepState.done => (
        AppColors.primary,
        const AppIcon(AppIcons.check, size: 14, color: AppColors.textOnPrimary),
      ),
      _StepState.failed => (
        AppColors.error,
        const AppIcon(AppIcons.close, size: 13, color: AppColors.textOnPrimary),
      ),
      _StepState.current => (
        AppColors.warningSurface,
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            color: AppColors.warning,
            shape: BoxShape.circle,
          ),
        ),
      ),
      _StepState.upcoming => (
        AppColors.surfaceMuted,
        Text(
          '${index + 1}',
          style: AppFonts.hint.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    };
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: child,
    );
  }
}

class _ReasonBox extends StatelessWidget {
  const _ReasonBox({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.errorSurface,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reason from the Vegham team',
            style: AppFonts.hint.copyWith(
              color: AppColors.error,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(reason, style: AppFonts.text.copyWith(color: AppColors.error)),
        ],
      ),
    );
  }
}

class _ShopSummary extends StatelessWidget {
  const _ShopSummary({
    required this.shop,
    required this.status,
    required this.submitted,
  });

  final ShopModel shop;
  final _StatusCopy status;
  final String submitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.lgAll,
      ),
      child: Row(
        children: [
          AppCachedImage(
            storagePath: shop.photographPath,
            width: 48,
            height: 48,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shop.shopName,
                  style: AppFonts.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${shop.deliveryZone} · Submitted $submitted',
                  style: AppFonts.hint,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          AppStatusBadge(label: status.badge, tone: status.badgeTone),
        ],
      ),
    );
  }
}

class _StatusCopy {
  const _StatusCopy({
    required this.title,
    required this.message,
    required this.badge,
    required this.icon,
    required this.tone,
    required this.badgeTone,
    required this.kind,
  });

  final String title;
  final String message;
  final String badge;
  final AppIconData icon;
  final AppTone tone;
  final AppBadgeTone badgeTone;
  final ShopApprovalStatus kind;

  bool get waiting => kind == ShopApprovalStatus.pending;

  List<_StatusStep> steps({required String submitted}) => switch (kind) {
    ShopApprovalStatus.pending => [
      _StatusStep('Registration sent', 'Submitted $submitted', _StepState.done),
      const _StatusStep(
        'Under review',
        'An administrator is checking your details',
        _StepState.current,
      ),
      const _StatusStep(
        'Shop goes live',
        'Add products and start selling',
        _StepState.upcoming,
      ),
    ],
    ShopApprovalStatus.rejected => [
      _StatusStep('Registration sent', 'Submitted $submitted', _StepState.done),
      const _StatusStep(
        'Not approved',
        'The review did not pass',
        _StepState.failed,
      ),
      const _StatusStep(
        'Shop goes live',
        'Available after approval',
        _StepState.upcoming,
      ),
    ],
    ShopApprovalStatus.approved => [
      _StatusStep('Registration sent', 'Submitted $submitted', _StepState.done),
      const _StatusStep('Approved', 'Your shop passed review', _StepState.done),
      const _StatusStep(
        'Paused by an administrator',
        'Selling resumes when it is reactivated',
        _StepState.current,
      ),
    ],
  };

  static _StatusCopy of(ShopModel shop) {
    switch (shop.approvalStatus) {
      case ShopApprovalStatus.pending:
        return const _StatusCopy(
          title: 'Your shop is under review',
          message: 'An administrator is reviewing your registration. You can add products as soon as it is approved.',
          badge: 'Pending',
          icon: AppIcons.pending,
          tone: AppTone.amber,
          badgeTone: AppBadgeTone.warning,
          kind: ShopApprovalStatus.pending,
        );
      case ShopApprovalStatus.rejected:
        return const _StatusCopy(
          title: 'Registration not approved',
          message: 'Your registration was not approved. Contact the Vegham team if you think this is a mistake.',
          badge: 'Rejected',
          icon: AppIcons.blocked,
          tone: AppTone.rose,
          badgeTone: AppBadgeTone.error,
          kind: ShopApprovalStatus.rejected,
        );
      case ShopApprovalStatus.approved:
        return const _StatusCopy(
          title: 'Your shop is paused',
          message: 'An administrator has deactivated your shop. Product management is unavailable until it is reactivated.',
          badge: 'Inactive',
          icon: AppIcons.deactivate,
          tone: AppTone.neutral,
          badgeTone: AppBadgeTone.neutral,
          kind: ShopApprovalStatus.approved,
        );
    }
  }
}
