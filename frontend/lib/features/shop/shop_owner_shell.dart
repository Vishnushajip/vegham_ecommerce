import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/app_breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/dialogs/app_dialogs.dart';
import '../../core/widgets/layouts/app_layout_widgets.dart';
import '../../core/widgets/layouts/app_profile_menu.dart';
import '../../core/widgets/layouts/app_shell_navigation.dart';
import '../../core/widgets/states/app_states.dart';
import '../../services/connectivity/connectivity_service.dart';
import '../auth/viewmodels/auth_viewmodel.dart';
import '../auth/widgets/change_password_dialog.dart';
import '../shared/models/domain_models.dart';
import 'dashboard/shop_status_view.dart';
import 'registration/shop_registration_view.dart';

class _ShopDestination {
  const _ShopDestination(this.pageKey, this.nav);

  final String pageKey;
  final AppNavItem nav;

  String get route => ShopPage.routeFor(pageKey);
}

const List<_ShopDestination> _allDestinations = [
  _ShopDestination(
    ShopPage.dashboard,
    AppNavItem(
      label: 'Dashboard',
      shortLabel: 'Home',
      icon: Icons.space_dashboard_outlined,
      selectedIcon: Icons.space_dashboard_rounded,
    ),
  ),
  _ShopDestination(
    ShopPage.orders,
    AppNavItem(
      label: 'Purchases',
      icon: Icons.receipt_long_outlined,
      selectedIcon: Icons.receipt_long_rounded,
    ),
  ),
  _ShopDestination(
    ShopPage.products,
    AppNavItem(
      label: 'Products',
      icon: Icons.inventory_2_outlined,
      selectedIcon: Icons.inventory_2_rounded,
    ),
  ),
  _ShopDestination(
    ShopPage.customers,
    AppNavItem(
      label: 'Customers',
      icon: Icons.people_outline_rounded,
      selectedIcon: Icons.people_rounded,
    ),
  ),
  _ShopDestination(
    ShopPage.analytics,
    AppNavItem(
      label: 'Analytics',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
    ),
  ),
  _ShopDestination(
    ShopPage.staff,
    AppNavItem(
      label: 'Staff & Roles',
      shortLabel: 'Staff',
      icon: Icons.badge_outlined,
      selectedIcon: Icons.badge_rounded,
    ),
  ),
  _ShopDestination(
    ShopPage.profile,
    AppNavItem(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
    ),
  ),
];

const int _mobileDirectDestinations = 4;

class ShopOwnerShell extends ConsumerWidget {
  const ShopOwnerShell({
    super.key,
    required this.child,
    required this.location,
  });

  final Widget child;
  final String location;

  int _selectedIndexFor(List<_ShopDestination> items) {
    final page = ShopPage.pageForLocation(location);
    if (page == ShopPage.settings) return -1;
    final index = items.indexWhere((item) => item.pageKey == page);
    return index < 0 ? 0 : index;
  }

  List<String> _breadcrumbs(String section) {
    if (location.startsWith('/shop/products/new')) {
      return [section, 'Add product'];
    }
    if (location.startsWith('/shop/products/') && location.endsWith('/edit')) {
      return [section, 'Edit product'];
    }
    return [section];
  }

  Future<void> _openMoreMenu(
    BuildContext context,
    List<_ShopDestination> overflow,
    String? selectedPage,
  ) {
    return AppBottomSheet.show<void>(
      context: context,
      title: 'More',
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final item in overflow)
            _MoreTile(
              item: item.nav,
              selected: item.pageKey == selectedPage,
              onTap: () {
                Navigator.of(sheetContext).pop();
                context.go(item.route);
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final shop = auth.shop;
    if (shop == null) {
      return const ShopRegistrationView();
    }
    if (!shop.canManageProducts) {
      return ShopStatusView(shop: shop);
    }

    final user = auth.user;
    final visible = _allDestinations
        .where((item) => user == null || user.canAccessPage(item.pageKey))
        .toList();
    final destinations = visible.isEmpty ? [_allDestinations.first] : visible;
    final selected = _selectedIndexFor(destinations);
    final selectedPage = selected < 0 ? null : destinations[selected].pageKey;
    final sectionLabel = selected < 0
        ? 'Settings'
        : destinations[selected].nav.label;
    final canOpenSettings =
        user == null || user.canAccessPage(ShopPage.settings);
    final network = ref.watch(connectivityProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < AppBreakpoints.tabletMin;
    final isDesktop = width >= AppBreakpoints.desktopMin;
    final userCollapsed = ref.watch(sidebarCollapsedProvider);
    final userName = user?.name ?? shop.ownerName;
    final staffUsername = user != null && user.isStaff ? user.username : null;
    final userEmail = staffUsername != null
        ? '@$staffUsername'
        : (user?.email ?? shop.email);
    final roleLabel = user?.roleDisplayLabel ?? 'Shop Owner';
    void logout() => ref.read(authProvider.notifier).logout();
    void open(int i) => context.go(destinations[i].route);

    final pageBody = Column(
      children: [
        if (network.isOffline || network.isSlow)
          AppSlowInternetBanner(
            isOffline: network.isOffline,
            onRetry: () => ref.read(connectivityProvider.notifier).checkNow(),
          ),
        Expanded(child: child),
      ],
    );

    final profileMenu = AppProfileMenuButton(
      name: userName,
      email: userEmail,
      roleLabel: roleLabel,
      subtitle: shop.deliveryZone,
      shopName: shop.shopName,
      phone: shop.mobileNumber,
      address: shop.address,
      compact: !isDesktop,
      onLogout: logout,
      onOpenSettings: canOpenSettings
          ? () => context.go(ShopPage.routeFor(ShopPage.settings))
          : null,
      onChangePassword: () => ChangePasswordDialog.show(context),
    );

    if (!isMobile) {
      final collapsed = !isDesktop || userCollapsed;
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            AppSidebar(
              items: [for (final d in destinations) d.nav],
              selectedIndex: selected,
              collapsed: collapsed,
              canToggle: isDesktop,
              onSelect: open,
              onToggle: () =>
                  ref.read(sidebarCollapsedProvider.notifier).toggle(),
              footer: _ShopSidebarCard(shop: shop),
            ),
            Expanded(
              child: Column(
                children: [
                  AppShellTopBar(
                    root: shop.shopName,
                    breadcrumbs: _breadcrumbs(sectionLabel),
                    trailing: profileMenu,
                  ),
                  Expanded(child: pageBody),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final hasOverflow = destinations.length > _mobileDirectDestinations + 1;
    final mobileItems = hasOverflow
        ? destinations.take(_mobileDirectDestinations).toList()
        : destinations;
    final overflowItems = hasOverflow
        ? destinations.skip(_mobileDirectDestinations).toList()
        : <_ShopDestination>[];
    final noTabSelected = selected < 0;
    final mobileSelected = noTabSelected
        ? 0
        : selected < mobileItems.length
        ? selected
        : mobileItems.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: AppSpacing.md,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              shop.shopName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.label.copyWith(fontSize: 16),
            ),
            Text(
              user?.isShopOwner ?? true
                  ? shop.deliveryZone
                  : '${shop.deliveryZone} • $roleLabel',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.hint,
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: profileMenu,
          ),
        ],
      ),
      body: pageBody,
      bottomNavigationBar: destinations.length < 2
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: NavigationBar(
                height: 64,
                backgroundColor: AppColors.surface,
                indicatorColor: noTabSelected
                    ? Colors.transparent
                    : AppColors.selected,
                selectedIndex: mobileSelected,
                onDestinationSelected: (i) {
                  if (i < mobileItems.length) {
                    context.go(mobileItems[i].route);
                  } else {
                    _openMoreMenu(context, overflowItems, selectedPage);
                  }
                },
                destinations: [
                  for (final item in mobileItems)
                    NavigationDestination(
                      icon: Icon(item.nav.icon, color: AppColors.icon),
                      selectedIcon: noTabSelected
                          ? Icon(item.nav.icon, color: AppColors.icon)
                          : Icon(
                              item.nav.selectedIcon,
                              color: AppColors.primary,
                            ),
                      label: item.nav.shortLabel,
                    ),
                  if (hasOverflow)
                    NavigationDestination(
                      icon: const Icon(
                        Icons.more_horiz_rounded,
                        color: AppColors.icon,
                      ),
                      selectedIcon: const Icon(
                        Icons.more_horiz_rounded,
                        color: AppColors.primary,
                      ),
                      label: 'More',
                      tooltip: overflowItems
                          .map((item) => item.nav.label)
                          .join(', '),
                    ),
                ],
              ),
            ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.selected : Colors.transparent,
      borderRadius: AppRadius.mdAll,
      child: InkWell(
        borderRadius: AppRadius.mdAll,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 14,
          ),
          child: Row(
            children: [
              Icon(
                selected ? item.selectedIcon : item.icon,
                size: 22,
                color: selected ? AppColors.primary : AppColors.icon,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  item.label,
                  style: AppFonts.text.copyWith(
                    color: selected
                        ? AppColors.primaryDark
                        : AppColors.textPrimary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopSidebarCard extends StatelessWidget {
  const _ShopSidebarCard({required this.shop});

  final ShopModel shop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.mdAll,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: AppRadius.smAll,
            child: AppCachedImage(
              storagePath: shop.photographPath,
              width: 34,
              height: 34,
              placeholderIcon: Icons.storefront_rounded,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shop.shopName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.label,
                ),
                Text(
                  shop.deliveryZone,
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
