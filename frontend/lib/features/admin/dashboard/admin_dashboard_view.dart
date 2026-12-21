import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/loaders/app_loading.dart';
import '../../../core/widgets/states/app_states.dart';
import 'admin_dashboard_viewmodel.dart';

class AdminDashboardView extends ConsumerWidget {
  const AdminDashboardView({super.key, required this.onViewShops});

  final VoidCallback onViewShops;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminDashboardProvider);

    return AppRefreshIndicator(
      onRefresh: () => ref.read(adminDashboardProvider.notifier).refresh(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AppContentContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppPageHeader(
                title: 'Dashboard',
                subtitle: 'Live overview of registered shops and catalog inventory.',
                trailing: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    AppButton(
                      label: 'Refresh',
                      variant: AppButtonVariant.outlined,
                      icon: Icons.refresh_rounded,
                      onPressed: () =>
                          ref.read(adminDashboardProvider.notifier).refresh(),
                    ),
                    AppButton(
                      label: 'Manage Shops',
                      icon: Icons.storefront_outlined,
                      onPressed: onViewShops,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              statsAsync.when(
                loading: () => const AppLoading(label: 'Loading dashboard metrics...'),
                error: (err, _) => AppError(
                  message: err.toString(),
                  onRetry: () =>
                      ref.read(adminDashboardProvider.notifier).refresh(),
                ),
                data: (stats) {
                  final cards = [
                    _MetricCard(
                      label: 'Total Registered Shops',
                      value: stats.totalShops,
                      icon: Icons.store_mall_directory_outlined,
                      accentColor: AppColors.primary,
                      accentBg: AppColors.primarySurface,
                    ),
                    _MetricCard(
                      label: 'Active Shops',
                      value: stats.activeShops,
                      icon: Icons.verified_outlined,
                      accentColor: AppColors.success,
                      accentBg: AppColors.successSurface,
                    ),
                    _MetricCard(
                      label: 'Pending Shop Approvals',
                      value: stats.pendingShops,
                      icon: Icons.pending_actions_outlined,
                      accentColor: AppColors.warning,
                      accentBg: AppColors.warningSurface,
                    ),
                    _MetricCard(
                      label: 'Rejected Shops',
                      value: stats.rejectedShops,
                      icon: Icons.block_outlined,
                      accentColor: AppColors.error,
                      accentBg: AppColors.errorSurface,
                    ),
                    _MetricCard(
                      label: 'Total Products',
                      value: stats.totalProducts,
                      icon: Icons.inventory_2_outlined,
                      accentColor: AppColors.info,
                      accentBg: AppColors.infoSurface,
                    ),
                  ];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.maxWidth;
                          final cols = width >= 960
                              ? 5
                              : width >= 720
                                  ? 3
                                  : width >= 480
                                      ? 2
                                      : 1;
                          final spacing = AppSpacing.md;
                          final cardWidth =
                              (width - spacing * (cols - 1)) / cols;
                          return Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: cards
                                .map((c) => SizedBox(width: cardWidth, child: c))
                                .toList(),
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Quick Actions',
                                style: AppFonts.sectionTitle,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Review pending registrations, toggle shop status, or inspect products listed under each partner store.',
                                style: AppFonts.bodySmall,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.sm,
                                children: [
                                  AppButton(
                                    label: 'Open Shop Directory',
                                    icon: Icons.arrow_forward_rounded,
                                    onPressed: onViewShops,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
    required this.accentBg,
  });

  final String label;
  final int value;
  final IconData icon;
  final Color accentColor;
  final Color accentBg;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accentBg,
                borderRadius: AppRadius.mdAll,
              ),
              child: Icon(icon, size: 20, color: accentColor),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(value.toString(), style: AppFonts.metricValue),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
