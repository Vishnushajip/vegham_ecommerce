import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/app_breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/layouts/app_layout_widgets.dart';
import '../../core/widgets/layouts/app_profile_menu.dart';
import '../../core/widgets/states/app_states.dart';
import '../../services/connectivity/connectivity_service.dart';
import '../auth/viewmodels/auth_viewmodel.dart';
import '../shared/models/domain_models.dart';
import 'dashboard/shop_status_view.dart';
import 'products/viewmodels/products_viewmodel.dart';
import 'registration/shop_registration_view.dart';

class _ShopNavItem {
  const _ShopNavItem({
    required this.pageKey,
    required this.label,
    required this.fallbackIcon,
    this.iconUrl,
  });

  final String pageKey;
  final String label;
  final IconData fallbackIcon;
  final String? iconUrl;

  String get route => ShopPage.routeFor(pageKey);
}

class _NavIcon extends StatelessWidget {
  const _NavIcon({required this.item, required this.size, this.color});

  final _ShopNavItem item;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final url = item.iconUrl;
    if (url == null) {
      return Icon(
        item.fallbackIcon,
        size: size,
        color: color ?? AppColors.icon,
      );
    }
    return AppFlatIcon(
      url: url,
      fallbackIcon: item.fallbackIcon,
      size: size,
      color: color,
    );
  }
}

const List<_ShopNavItem> _allShopNavItems = [
  _ShopNavItem(
    pageKey: ShopPage.dashboard,
    label: 'Dashboard',
    iconUrl: AppFlatIcons.dashboard,
    fallbackIcon: Icons.dashboard_rounded,
  ),
  _ShopNavItem(
    pageKey: ShopPage.orders,
    label: 'Purchases',
    fallbackIcon: Icons.receipt_long_rounded,
  ),
  _ShopNavItem(
    pageKey: ShopPage.products,
    label: 'Products',
    iconUrl: AppFlatIcons.products,
    fallbackIcon: Icons.inventory_2_rounded,
  ),
  _ShopNavItem(
    pageKey: ShopPage.customers,
    label: 'Customers',
    iconUrl: AppFlatIcons.user,
    fallbackIcon: Icons.people_rounded,
  ),
  _ShopNavItem(
    pageKey: ShopPage.analytics,
    label: 'Analytics',
    fallbackIcon: Icons.insights_rounded,
  ),
  _ShopNavItem(
    pageKey: ShopPage.staff,
    label: 'Staff & Roles',
    iconUrl: AppFlatIcons.roles,
    fallbackIcon: Icons.badge_rounded,
  ),
  _ShopNavItem(
    pageKey: ShopPage.profile,
    label: 'Profile',
    iconUrl: AppFlatIcons.shop,
    fallbackIcon: Icons.person_rounded,
  ),
  _ShopNavItem(
    pageKey: ShopPage.settings,
    label: 'Settings',
    iconUrl: AppFlatIcons.settings,
    fallbackIcon: Icons.settings_rounded,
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

  int _selectedIndexFor(List<_ShopNavItem> items) {
    final page = ShopPage.pageForLocation(location);
    final index = items.indexWhere((item) => item.pageKey == page);
    return index < 0 ? 0 : index;
  }

  Future<void> _openMoreMenu(
    BuildContext context,
    List<_ShopNavItem> overflow,
    int selectedPageIndex,
    List<_ShopNavItem> all,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('More pages', style: AppFonts.sectionTitle),
              const SizedBox(height: AppSpacing.xs),
              for (final item in overflow)
                ListTile(
                  leading: _NavIcon(item: item, size: 22),
                  title: Text(item.label, style: AppFonts.text),
                  selected: all.indexOf(item) == selectedPageIndex,
                  selectedTileColor: AppColors.selected,
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.mdAll),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    context.go(item.route);
                  },
                ),
            ],
          ),
        ),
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
    final visibleItems = _allShopNavItems
        .where((item) => user == null || user.canAccessPage(item.pageKey))
        .toList();
    final navItems = visibleItems.isEmpty
        ? [_allShopNavItems.first]
        : visibleItems;
    final selected = _selectedIndexFor(navItems);
    final network = ref.watch(connectivityProvider);
    final isDesktop = AppBreakpoints.isDesktop(context);
    final isTablet = AppBreakpoints.isTablet(context);
    final userName = user?.name ?? shop.ownerName;
    final userEmail = user?.email ?? shop.email;
    final roleLabel = user?.roleDisplayLabel ?? 'Shop Owner';
    final sectionTitle = location.startsWith('/shop/products/new')
        ? 'Add Product'
        : location.contains('/edit')
        ? 'Edit Product'
        : navItems[selected].label;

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

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            _ShopDesktopSidebar(
              shop: shop,
              roleLabel: roleLabel,
              items: navItems,
              selectedIndex: selected,
              onSelect: (index) => context.go(navItems[index].route),
            ),
            Expanded(
              child: Column(
                children: [
                  _ShopTopBar(
                    shop: shop,
                    sectionTitle: sectionTitle,
                    userName: userName,
                    userEmail: userEmail,
                    roleLabel: roleLabel,
                    showRefresh: location == '/shop/products',
                    onRefresh: () =>
                        ref.read(shopProductsProvider.notifier).refresh(),
                    onLogout: () => ref.read(authProvider.notifier).logout(),
                  ),
                  Expanded(child: pageBody),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (isTablet) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: AppColors.surface,
              selectedIndex: selected,
              indicatorColor: AppColors.selected,
              onDestinationSelected: (i) => context.go(navItems[i].route),
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: AppBrandMark(showTitle: false, size: 36),
              ),
              destinations: navItems
                  .map(
                    (item) => NavigationRailDestination(
                      icon: _NavIcon(item: item, size: 22),
                      selectedIcon: _NavIcon(item: item, size: 24),
                      label: Text(item.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                children: [
                  _ShopTopBar(
                    shop: shop,
                    sectionTitle: sectionTitle,
                    userName: userName,
                    userEmail: userEmail,
                    roleLabel: roleLabel,
                    compactProfile: true,
                    showRefresh: location == '/shop/products',
                    onRefresh: () =>
                        ref.read(shopProductsProvider.notifier).refresh(),
                    onLogout: () => ref.read(authProvider.notifier).logout(),
                  ),
                  Expanded(child: pageBody),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final hasOverflow = navItems.length > _mobileDirectDestinations + 1;
    final mobileItems = hasOverflow
        ? navItems.take(_mobileDirectDestinations).toList()
        : navItems;
    final overflowItems = hasOverflow
        ? navItems.skip(_mobileDirectDestinations).toList()
        : <_ShopNavItem>[];
    final mobileSelected = selected < mobileItems.length
        ? selected
        : mobileItems.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              shop.shopName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.heading,
            ),
            Text(
              '${shop.deliveryZone} • $roleLabel',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.hint,
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: AppProfileMenuButton(
              name: userName,
              email: userEmail,
              roleLabel: roleLabel,
              subtitle: shop.deliveryZone,
              shopName: shop.shopName,
              phone: shop.mobileNumber,
              address: shop.address,
              compact: true,
              onLogout: () => ref.read(authProvider.notifier).logout(),
            ),
          ),
        ],
      ),
      body: pageBody,
      bottomNavigationBar: navItems.length < 2
          ? null
          : Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: NavigationBar(
                backgroundColor: AppColors.surface,
                indicatorColor: AppColors.selected,
                selectedIndex: mobileSelected,
                onDestinationSelected: (i) {
                  if (i < mobileItems.length) {
                    context.go(mobileItems[i].route);
                  } else {
                    _openMoreMenu(context, overflowItems, selected, navItems);
                  }
                },
                destinations: [
                  for (final item in mobileItems)
                    NavigationDestination(
                      icon: _NavIcon(item: item, size: 20),
                      selectedIcon: _NavIcon(item: item, size: 22),
                      label: item.label,
                    ),
                  if (hasOverflow)
                    const NavigationDestination(
                      icon: Icon(Icons.apps_rounded, size: 22),
                      label: 'More',
                    ),
                ],
              ),
            ),
    );
  }
}

class _ShopTopBar extends StatelessWidget {
  const _ShopTopBar({
    required this.shop,
    required this.sectionTitle,
    required this.userName,
    required this.userEmail,
    required this.roleLabel,
    required this.onRefresh,
    required this.onLogout,
    this.compactProfile = false,
    this.showRefresh = true,
  });

  final ShopModel shop;
  final String sectionTitle;
  final String userName;
  final String userEmail;
  final String roleLabel;
  final VoidCallback onRefresh;
  final VoidCallback onLogout;
  final bool compactProfile;
  final bool showRefresh;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: EdgeInsets.symmetric(
        horizontal: AppBreakpoints.horizontalPadding(context),
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primarySurface,
              borderRadius: AppRadius.pillAll,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.storefront_rounded,
                  size: 14,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: 6),
                Text(
                  shop.shopName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppFonts.hint.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              sectionTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.note.copyWith(color: AppColors.textMuted),
            ),
          ),
          if (showRefresh) ...[
            IconButton(
              tooltip: 'Refresh',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, color: AppColors.icon),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          AppProfileMenuButton(
            name: userName,
            email: userEmail,
            roleLabel: roleLabel,
            subtitle: shop.deliveryZone,
            shopName: shop.shopName,
            phone: shop.mobileNumber,
            address: shop.address,
            compact: compactProfile,
            onLogout: onLogout,
          ),
        ],
      ),
    );
  }
}

class _ShopDesktopSidebar extends StatelessWidget {
  const _ShopDesktopSidebar({
    required this.shop,
    required this.roleLabel,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  final ShopModel shop;
  final String roleLabel;
  final List<_ShopNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 248,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xs,
                ),
                child: AppBrandMark(size: 38),
              ),
              const SizedBox(height: AppSpacing.xl),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Text(
                  roleLabel.toUpperCase(),
                  style: AppFonts.hint.copyWith(
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: 6),
                _ShopSidebarItem(
                  item: items[i],
                  label: items[i].label,
                  isSelected: selectedIndex == i,
                  onTap: () => onSelect(i),
                ),
              ],
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primarySurface, AppColors.surfaceMuted],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: AppRadius.lgAll,
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    AppCachedImage(
                      storagePath: shop.photographPath,
                      width: 38,
                      height: 38,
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
                            style: AppFonts.label.copyWith(
                              color: AppColors.primaryDark,
                            ),
                          ),
                          Text(
                            '${shop.deliveryZone} • Approved',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppFonts.hint,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopSidebarItem extends StatefulWidget {
  const _ShopSidebarItem({
    required this.item,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final _ShopNavItem item;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_ShopSidebarItem> createState() => _ShopSidebarItemState();
}

class _ShopSidebarItemState extends State<_ShopSidebarItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isSelected
        ? AppColors.selected
        : _hovered
        ? AppColors.hover
        : Colors.transparent;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadius.mdAll,
          border: widget.isSelected
              ? Border.all(color: AppColors.primary.withValues(alpha: 0.22))
              : Border.all(color: Colors.transparent),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: AppRadius.mdAll,
          child: InkWell(
            borderRadius: AppRadius.mdAll,
            onTap: widget.onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 11,
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 3,
                    height: widget.isSelected ? 18 : 0,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: AppRadius.pillAll,
                    ),
                  ),
                  _NavIcon(
                    item: widget.item,
                    size: 20,
                    color: widget.isSelected
                        ? AppColors.primary
                        : AppColors.icon,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.text.copyWith(
                        color: widget.isSelected
                            ? AppColors.primaryDark
                            : AppColors.textSecondary,
                        fontWeight: widget.isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
