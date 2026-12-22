import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
import '../products/viewmodels/products_viewmodel.dart';

class ShopOwnerProfileView extends ConsumerWidget {
  const ShopOwnerProfileView({super.key, required this.shop});

  final ShopModel shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final productsCount = ref.watch(shopProductsProvider).items.length;
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final categoryName = categories
            .where((c) => c.id == shop.categoryId)
            .map((c) => c.name)
            .firstOrNull ??
        shop.categoryId;
    final ownerName = user?.name ?? shop.ownerName;
    final ownerEmail = user?.email ?? shop.email;
    final ownerPhone = user?.mobileNumber.isNotEmpty == true
        ? user!.mobileNumber
        : shop.mobileNumber;

    final heroBanner = Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primarySurface, AppColors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.xlAll,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.18),
        ),
        boxShadow: AppColors.softShadow,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.md,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Text(
                  ownerName.isNotEmpty ? ownerName[0].toUpperCase() : 'O',
                  style: AppFonts.display.copyWith(
                    color: AppColors.textOnPrimary,
                    fontSize: 28,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ownerName, style: AppFonts.title),
                    const SizedBox(height: 2),
                    Text(ownerEmail, style: AppFonts.note),
                    const SizedBox(height: 8),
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
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              AppButton(
                label: 'Manage Products',
                variant: AppButtonVariant.outlined,
                icon: Icons.inventory_2_outlined,
                onPressed: () => context.go('/shop/products'),
              ),
              AppButton(
                label: 'Sign Out',
                variant: AppButtonVariant.danger,
                icon: Icons.logout_rounded,
                onPressed: () => confirmAndLogout(
                  context,
                  () => ref.read(authProvider.notifier).logout(),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final accountCard = _DetailCard(
      title: 'Account Details',
      icon: Icons.person_outline_rounded,
      children: [
        _InfoRow(
          icon: Icons.badge_outlined,
          label: 'Full Name',
          value: ownerName,
        ),
        const SizedBox(height: AppSpacing.md),
        _InfoRow(
          icon: Icons.phone_outlined,
          label: 'Mobile Number',
          value: ownerPhone,
        ),
        const SizedBox(height: AppSpacing.md),
        _InfoRow(
          icon: Icons.mail_outline_rounded,
          label: 'Email / Username',
          value: ownerEmail,
        ),
        const SizedBox(height: AppSpacing.md),
        const _InfoRow(
          icon: Icons.shield_outlined,
          label: 'Session Security',
          value: 'JWT Verified • X25519 + AES-256-GCM',
        ),
      ],
    );

    final shopCard = _DetailCard(
      title: 'Registered Store',
      icon: Icons.storefront_outlined,
      headerTrailing: AppStatusBadge(
        label: 'Approved',
        tone: AppBadgeTone.success,
      ),
      children: [
        Row(
          children: [
            AppCachedImage(
              storagePath: shop.photographPath,
              width: 64,
              height: 64,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(shop.shopName, style: AppFonts.sectionTitle),
                  const SizedBox(height: 4),
                  Text(
                    '$categoryName • ${shop.deliveryZone}',
                    style: AppFonts.note,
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
          icon: Icons.location_on_outlined,
          label: 'Address',
          value: shop.address,
        ),
        const SizedBox(height: AppSpacing.md),
        _InfoRow(
          icon: Icons.my_location_rounded,
          label: 'GPS Coordinates',
          value:
              '${shop.latitude.toStringAsFixed(5)}, ${shop.longitude.toStringAsFixed(5)}',
        ),
      ],
    );

    final statsStrip = LayoutBuilder(
      builder: (context, constraints) {
        final cards = [
          _StatTile(
            label: 'Listed Products',
            value: '$productsCount',
            icon: Icons.inventory_2_outlined,
            color: AppColors.primary,
            bg: AppColors.primarySurface,
          ),
          _StatTile(
            label: 'Delivery Zone',
            value: shop.deliveryZone,
            icon: Icons.local_shipping_outlined,
            color: AppColors.info,
            bg: AppColors.infoSurface,
          ),
          _StatTile(
            label: 'Approval Status',
            value: 'Approved',
            icon: Icons.verified_outlined,
            color: AppColors.success,
            bg: AppColors.successSurface,
          ),
          _StatTile(
            label: 'Store Category',
            value: categoryName,
            icon: Icons.category_outlined,
            color: AppColors.warning,
            bg: AppColors.warningSurface,
          ),
        ];
        final isWide = constraints.maxWidth >= 780;
        if (isWide) {
          return Row(
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.md),
                Expanded(child: cards[i]),
              ],
            ],
          );
        }
        return Column(
          children: [
            Row(
              children: [
                Expanded(child: cards[0]),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: cards[1]),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(child: cards[2]),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: cards[3]),
              ],
            ),
          ],
        );
      },
    );

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: AppContentContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppPageHeader(
              title: 'Profile',
              subtitle: 'Your account details and registered store summary.',
            ),
            const SizedBox(height: AppSpacing.md),
            heroBanner,
            const SizedBox(height: AppSpacing.md),
            statsStrip,
            const SizedBox(height: AppSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 860) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: accountCard),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: shopCard),
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    accountCard,
                    const SizedBox(height: AppSpacing.md),
                    shopCard,
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.title,
    required this.icon,
    required this.children,
    this.headerTrailing,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final Widget? headerTrailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.xlAll,
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: AppRadius.smAll,
                ),
                child: Icon(icon, size: 18, color: AppColors.primaryDark),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(title, style: AppFonts.sectionTitle)),
              if (headerTrailing != null) headerTrailing!,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),
          ...children,
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: bg, borderRadius: AppRadius.mdAll),
            child: Icon(icon, size: 19, color: color),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.heading,
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.hint,
                ),
              ],
            ),
          ),
        ],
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
            color: AppColors.surfaceMuted,
            borderRadius: AppRadius.smAll,
          ),
          child: Icon(icon, size: 17, color: AppColors.icon),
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
