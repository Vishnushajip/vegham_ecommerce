import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../shared/models/domain_models.dart';

class ShopStatusView extends ConsumerWidget {
  const ShopStatusView({super.key, required this.shop});

  final ShopModel shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPending = shop.approvalStatus == ShopApprovalStatus.pending;
    final isRejected = shop.approvalStatus == ShopApprovalStatus.rejected;

    final (title, subtitle, icon, tone) = isPending
        ? (
            'Approval Pending',
            'Your shop "${shop.shopName}" is under review by the Vegham admin team. Once approved, you can start adding products.',
            Icons.hourglass_top_rounded,
            AppBadgeTone.warning,
          )
        : isRejected
            ? (
                'Registration Rejected',
                shop.rejectionReason?.isNotEmpty == true
                    ? 'Reason: ${shop.rejectionReason}'
                    : 'Your shop registration was rejected. Please contact the administrator.',
                Icons.cancel_outlined,
                AppBadgeTone.error,
              )
            : (
                'Shop Deactivated',
                'Your shop "${shop.shopName}" is currently inactive. Product management is paused until reactivated by admin.',
                Icons.pause_circle_outline_rounded,
                AppBadgeTone.neutral,
              );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const AppBrandMark(size: 32),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () => ref.read(authProvider.notifier).logout(),
            icon: const Icon(Icons.logout_rounded, color: AppColors.icon),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (shop.photographPath != null &&
                        shop.photographPath!.isNotEmpty) ...[
                      AppCachedImage(
                        storagePath: shop.photographPath,
                        width: 120,
                        height: 88,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ] else ...[
                      Icon(icon, size: 52, color: AppColors.primary),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    AppStatusBadge(
                      label: isPending
                          ? 'Pending Approval'
                          : isRejected
                              ? 'Rejected'
                              : 'Inactive',
                      tone: tone,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      title,
                      style: AppFonts.pageTitle,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      subtitle,
                      style: AppFonts.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: [
                        AppButton(
                          label: 'Refresh Status',
                          icon: Icons.refresh_rounded,
                          onPressed: () =>
                              ref.read(authProvider.notifier).refreshProfile(),
                        ),
                        AppButton(
                          label: 'Sign Out',
                          variant: AppButtonVariant.outlined,
                          onPressed: () =>
                              ref.read(authProvider.notifier).logout(),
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
    );
  }
}
