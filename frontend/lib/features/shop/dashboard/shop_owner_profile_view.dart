import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../shared/models/domain_models.dart';
import '../../shared/repositories/category_repository.dart';

class ShopOwnerProfileView extends ConsumerWidget {
  const ShopOwnerProfileView({super.key, required this.shop});

  final ShopModel shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final categoryName = categories
            .where((c) => c.id == shop.categoryId)
            .map((c) => c.name)
            .firstOrNull ??
        shop.categoryId;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: AppContentContainer(
        maxWidth: 760,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppPageHeader(
              title: 'Profile',
              subtitle: 'Your account details and registered store summary.',
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.xlAll,
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.softShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          gradient: AppColors.brandGradient,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          (user?.name ?? shop.ownerName).isNotEmpty
                              ? (user?.name ?? shop.ownerName)[0].toUpperCase()
                              : 'O',
                          style: AppFonts.title.copyWith(
                            color: AppColors.textOnPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.name ?? shop.ownerName,
                              style: AppFonts.sectionTitle,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user?.email ?? shop.email,
                              style: AppFonts.note,
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                const AppStatusBadge(
                                  label: 'Shop Owner',
                                  tone: AppBadgeTone.info,
                                ),
                                AppStatusBadge(
                                  label: shop.isActive ? 'Active' : 'Inactive',
                                  tone: shop.isActive
                                      ? AppBadgeTone.success
                                      : AppBadgeTone.neutral,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.md),
                  _InfoRow(
                    icon: Icons.phone_outlined,
                    label: 'Mobile Number',
                    value: user?.mobileNumber.isNotEmpty == true
                        ? user!.mobileNumber
                        : shop.mobileNumber,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _InfoRow(
                    icon: Icons.mail_outline_rounded,
                    label: 'Email / Username',
                    value: user?.email ?? shop.email,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.xlAll,
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.softShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppCachedImage(
                        storagePath: shop.photographPath,
                        width: 60,
                        height: 60,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(shop.shopName, style: AppFonts.sectionTitle),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                AppStatusBadge(
                                  label: 'Approved',
                                  tone: AppBadgeTone.success,
                                ),
                                AppStatusBadge(
                                  label: shop.deliveryZone,
                                  tone: AppBadgeTone.neutral,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(height: 1),
                  const SizedBox(height: AppSpacing.md),
                  _InfoRow(
                    icon: Icons.category_outlined,
                    label: 'Category',
                    value: categoryName,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Address',
                    value: shop.address,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _InfoRow(
                    icon: Icons.my_location_rounded,
                    label: 'GPS Coordinates',
                    value:
                        '${shop.latitude.toStringAsFixed(5)}, ${shop.longitude.toStringAsFixed(5)}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton(
                label: 'Sign Out',
                variant: AppButtonVariant.danger,
                icon: Icons.logout_rounded,
                expandOnMobile: true,
                onPressed: () => confirmAndLogout(
                  context,
                  () => ref.read(authProvider.notifier).logout(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.primarySurface,
            borderRadius: AppRadius.smAll,
          ),
          child: Icon(icon, size: 17, color: AppColors.primaryDark),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppFonts.hint),
              const SizedBox(height: 2),
              Text(value, style: AppFonts.label),
            ],
          ),
        ),
      ],
    );
  }
}
