import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/dialogs/app_dialogs.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
        title: const AppBrandMark(size: 30),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: AppProfileMenuButton(
              name: user?.name ?? shop.ownerName,
              email: user?.email ?? shop.email,
              roleLabel: 'Shop Owner',
              subtitle: shop.deliveryZone,
              compact: true,
              onLogout: () => ref.read(authProvider.notifier).logout(),
            ),
          ),
        ],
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
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.lgAll,
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppColors.softShadow,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: status.surface,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            status.icon,
                            color: status.color,
                            size: 24,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(status.title, style: AppFonts.title),
                        const SizedBox(height: AppSpacing.xs),
                        Text(status.message, style: AppFonts.note),
                        if (shop.approvalStatus ==
                                ShopApprovalStatus.rejected &&
                            (shop.rejectionReason ?? '').isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            decoration: BoxDecoration(
                              color: AppColors.errorSurface,
                              borderRadius: AppRadius.mdAll,
                            ),
                            child: Text(
                              shop.rejectionReason!,
                              style: AppFonts.text.copyWith(
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        const Divider(height: 1),
                        const SizedBox(height: AppSpacing.md),
                        Row(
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
                                    '${shop.deliveryZone} · Submitted ${AppFormatters.date(DateTime.tryParse(shop.createdAt)?.toLocal())}',
                                    style: AppFonts.hint,
                                  ),
                                ],
                              ),
                            ),
                            AppStatusBadge(
                              label: status.badge,
                              tone: status.tone,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          children: [
                            AppButton(
                              label: 'Check status',
                              icon: Icons.refresh_rounded,
                              isLoading: _checking,
                              onPressed: _checkStatus,
                            ),
                            AppButton(
                              label: 'Sign out',
                              variant: AppButtonVariant.outlined,
                              onPressed: () => confirmAndLogout(
                                context,
                                () => ref.read(authProvider.notifier).logout(),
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

class _StatusCopy {
  const _StatusCopy({
    required this.title,
    required this.message,
    required this.badge,
    required this.icon,
    required this.color,
    required this.surface,
    required this.tone,
  });

  final String title;
  final String message;
  final String badge;
  final IconData icon;
  final Color color;
  final Color surface;
  final AppBadgeTone tone;

  static _StatusCopy of(ShopModel shop) {
    switch (shop.approvalStatus) {
      case ShopApprovalStatus.pending:
        return const _StatusCopy(
          title: 'Your shop is under review',
          message: 'An administrator is reviewing your registration. You can add products as soon as it is approved.',
          badge: 'Pending',
          icon: Icons.hourglass_top_rounded,
          color: AppColors.warning,
          surface: AppColors.warningSurface,
          tone: AppBadgeTone.warning,
        );
      case ShopApprovalStatus.rejected:
        return const _StatusCopy(
          title: 'Registration not approved',
          message: 'Your registration was not approved. Contact the Vegham team if you think this is a mistake.',
          badge: 'Rejected',
          icon: Icons.block_rounded,
          color: AppColors.error,
          surface: AppColors.errorSurface,
          tone: AppBadgeTone.error,
        );
      case ShopApprovalStatus.approved:
        return const _StatusCopy(
          title: 'Your shop is paused',
          message: 'An administrator has deactivated your shop. Product management is unavailable until it is reactivated.',
          badge: 'Inactive',
          icon: Icons.pause_circle_outline_rounded,
          color: AppColors.textSecondary,
          surface: AppColors.surfaceMuted,
          tone: AppBadgeTone.neutral,
        );
    }
  }
}
