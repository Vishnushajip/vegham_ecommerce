import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../core/widgets/motion/app_fade_in.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../shared/models/domain_models.dart';
import '../../shared/repositories/category_repository.dart';
import '../widgets/shop_insight_widgets.dart';

class ShopOwnerProfileView extends ConsumerWidget {
  const ShopOwnerProfileView({super.key, required this.shop});

  final ShopModel shop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final categories = ref.watch(categoriesProvider).valueOrNull ?? [];
    final categoryName =
        categories
            .where((c) => c.id == shop.categoryId)
            .map((c) => c.name)
            .firstOrNull ??
        shop.categoryId;
    final name = user?.name ?? shop.ownerName;
    final email = user?.email ?? shop.email;
    final phone = user?.mobileNumber.isNotEmpty == true
        ? user!.mobileNumber
        : shop.mobileNumber;
    final role = user?.roleDisplayLabel ?? 'Shop owner';
    final isMobile = AppBreakpoints.isMobile(context);
    final gap = isMobile ? AppSpacing.sm : AppSpacing.md;

    final account = ShopSectionCard(
      title: 'Account',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primary,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'U',
                  style: AppFonts.heading.copyWith(
                    color: AppColors.textOnPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.sectionTitle,
                    ),
                    const SizedBox(height: 4),
                    AppStatusBadge(label: role, tone: AppBadgeTone.info),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _DetailRow(icon: Icons.phone_outlined, label: 'Mobile', value: phone),
          _DetailRow(
            icon: Icons.mail_outline_rounded,
            label: 'Email',
            value: email,
          ),
        ],
      ),
    );

    final store = ShopSectionCard(
      title: 'Shop',
      action: AppStatusBadge(
        label: shop.isActive ? 'Active' : 'Inactive',
        tone: shop.isActive ? AppBadgeTone.success : AppBadgeTone.neutral,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: AppRadius.mdAll,
                child: AppCachedImage(
                  storagePath: shop.photographPath,
                  width: 56,
                  height: 56,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shop.shopName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.sectionTitle,
                    ),
                    const SizedBox(height: 2),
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
          _DetailRow(
            icon: Icons.location_on_outlined,
            label: 'Address',
            value: shop.address,
          ),
          _DetailRow(
            icon: Icons.my_location_rounded,
            label: 'Location',
            value:
                '${shop.latitude.toStringAsFixed(5)}, ${shop.longitude.toStringAsFixed(5)}',
          ),
        ],
      ),
    );

    final signOut = Align(
      alignment: isMobile ? Alignment.center : Alignment.centerLeft,
      child: AppButton(
        label: 'Sign out',
        icon: Icons.logout_rounded,
        variant: AppButtonVariant.outlined,
        expandOnMobile: true,
        onPressed: () => confirmAndLogout(
          context,
          () => ref.read(authProvider.notifier).logout(),
        ),
      ),
    );

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: AppContentContainer(
        innerMaxWidth: 1100,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppPageHeader(title: 'Profile'),
            SizedBox(height: gap),
            AppFadeIn(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 860) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: account),
                        SizedBox(width: gap),
                        Expanded(child: store),
                      ],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      account,
                      SizedBox(height: gap),
                      store,
                    ],
                  );
                },
              ),
            ),
            SizedBox(height: gap + AppSpacing.xs),
            signOut,
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.icon),
          const SizedBox(width: AppSpacing.sm),
          SizedBox(width: 72, child: Text(label, style: AppFonts.note)),
          Expanded(child: Text(value, style: AppFonts.label)),
        ],
      ),
    );
  }
}
