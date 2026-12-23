import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/responsive/app_breakpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/dialogs/app_dialogs.dart';
import '../../core/widgets/icons/app_icon.dart';
import '../../core/widgets/layouts/app_layout_widgets.dart';
import '../../core/widgets/layouts/app_profile_menu.dart';
import '../../core/widgets/layouts/app_shell_navigation.dart';
import '../../core/widgets/states/app_states.dart';
import '../../services/connectivity/connectivity_service.dart';
import '../auth/viewmodels/auth_viewmodel.dart';
import '../auth/widgets/change_password_dialog.dart';
import '../shared/models/domain_models.dart';
import '../shared/widgets/shop_form_dialog.dart';
import 'dashboard/shop_status_view.dart';
import 'profile/viewmodels/shop_details_viewmodel.dart';
import 'registration/shop_registration_view.dart';
import 'widgets/view_session_banner.dart';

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
      icon: AppIcons.dashboard,
    ),
  ),
  _ShopDestination(
    ShopPage.orders,
    AppNavItem(label: 'Purchases', icon: AppIcons.receipt),
  ),
  _ShopDestination(
    ShopPage.products,
    AppNavItem(label: 'Products', icon: AppIcons.products),
  ),
  _ShopDestination(
    ShopPage.customers,
    AppNavItem(label: 'Customers', icon: AppIcons.customers),
  ),
  _ShopDestination(
    ShopPage.analytics,
    AppNavItem(label: 'Analytics', icon: AppIcons.analytics),
  ),
  _ShopDestination(
    ShopPage.staff,
    AppNavItem(
      label: 'Staff & Roles',
      shortLabel: 'Staff',
      icon: AppIcons.staff,
    ),
  ),
];

const int _mobileDirectDestinations = 4;

const AppNavItem _moreItem = AppNavItem(label: 'More', icon: AppIcons.more);

Future<void> openShopDetailsEditor(
  BuildContext context,
  WidgetRef ref,
  ShopModel shop,
) async {
  final edits = await ShopFormDialog.show(
    context,
    existingShop: shop,
    title: 'Edit shop details',
    subtitle: 'Address, location and contact details customers see.',
  );
  if (edits == null || !context.mounted) return;
  final error = await ref.read(shopDetailsControllerProvider).save(shop, edits);
  if (!context.mounted) return;
  AppSnackbar.show(
    context,
    error ?? 'Shop details saved.',
    isError: error != null,
    isSuccess: error == null,
  );
}

class ShopOwnerShell extends ConsumerWidget {
  const ShopOwnerShell({
    super.key,
    required this.child,
    required this.location,
  });

  final Widget child;
  final String location;

  Future<void> _openMoreMenu(
    BuildContext context,
    List<_ShopDestination> overflow,
    String? selectedPage,
  ) {
    return AppBottomSheet.show<void>(
      context: context,
      title: 'More',
      icon: AppIcons.menu,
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

  Future<void> _exitViewSession(
    BuildContext context,
    WidgetRef ref,
    String shopId,
  ) async {
    final router = GoRouter.of(context);
    await ref.read(authProvider.notifier).exitViewSession();
    router.go('/admin/shops/$shopId');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final shop = auth.shop;
    final user = auth.user;
    final viewSession = user?.viewSession;
    if (shop == null) {
      return const ShopRegistrationView();
    }
    if (!shop.canManageProducts && viewSession == null) {
      return ShopStatusView(shop: shop);
    }

    final visible = _allDestinations
        .where((item) => user == null || user.canAccessPage(item.pageKey))
        .toList();
    final destinations = visible.isEmpty ? [_allDestinations.first] : visible;
    final currentPage = ShopPage.pageForLocation(location);
    final selected = destinations.indexWhere((d) => d.pageKey == currentPage);
    final network = ref.watch(connectivityProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < AppBreakpoints.tabletMin;
    final isDesktop = width >= AppBreakpoints.desktopMin;
    final userCollapsed = ref.watch(sidebarCollapsedProvider);
    final userName = user?.name ?? shop.ownerName;
    final staffUsername = user != null && user.hasSyntheticLogin
        ? user.username
        : null;
    final roleLabel = user?.roleDisplayLabel ?? 'Shop Owner';
    final canEditShop =
        viewSession == null && (user?.can('settings.edit') ?? false);
    void open(int i) => context.go(destinations[i].route);

    final greeting = viewSession != null
        ? shop.shopName
        : '${appGreeting()}, ${appFirstName(userName)}';

    final profileMenu = AppProfileMenuButton(
      profile: AppProfileInfo(
        name: viewSession?.adminName.isNotEmpty == true
            ? viewSession!.adminName
            : userName,
        email: viewSession != null
            ? 'Viewing ${shop.shopName}'
            : (user?.contactEmail ?? shop.email),
        roleLabel: roleLabel,
        username: staffUsername,
        phone: viewSession != null ? null : user?.mobileNumber,
      ),
      shop: AppProfileShopInfo(
        name: shop.shopName,
        address: shop.address,
        phone: shop.mobileNumber,
        email: shop.email,
        zone: shop.deliveryZone,
        photoPath: shop.photographPath,
      ),
      compact: !isDesktop,
      onEditShop: canEditShop
          ? () => openShopDetailsEditor(context, ref, shop)
          : null,
      onChangePassword: viewSession != null
          ? null
          : () => ChangePasswordDialog.show(context),
      onLogout: viewSession != null
          ? () => _exitViewSession(context, ref, viewSession.shopId)
          : () => ref.read(authProvider.notifier).logout(),
      confirmLogout: viewSession == null,
      logoutLabel: viewSession != null ? 'Exit shop view' : 'Sign out',
      logoutDescription: viewSession != null
          ? 'Return to the admin panel'
          : 'End your session on this device',
    );

    final pageBody = Column(
      children: [
        if (viewSession != null)
          ViewSessionBanner(
            session: viewSession,
            onExit: () => _exitViewSession(context, ref, viewSession.shopId),
            onExpired: () => ref
                .read(authProvider.notifier)
                .exitViewSession(notifyServer: false),
          ),
        if (network.isOffline || network.isSlow)
          AppSlowInternetBanner(
            isOffline: network.isOffline,
            onRetry: () => ref.read(connectivityProvider.notifier).checkNow(),
          ),
        Expanded(child: child),
      ],
    );

    if (!isMobile) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            AppSidebar(
              items: [for (final d in destinations) d.nav],
              selectedIndex: selected,
              collapsed: !isDesktop || userCollapsed,
              canToggle: isDesktop,
              onSelect: open,
              onToggle: () =>
                  ref.read(sidebarCollapsedProvider.notifier).toggle(),
              sectionLabel: 'My shop',
              footer: _ShopSidebarCard(shop: shop),
            ),
            Expanded(
              child: Column(
                children: [
                  AppShellTopBar(
                    title: greeting,
                    subtitle: viewSession != null
                        ? 'Read-only view · ${shop.deliveryZone}'
                        : '${shop.shopName} · ${shop.deliveryZone}',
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
    final mobileSelected = selected < 0
        ? -1
        : selected < mobileItems.length
        ? selected
        : mobileItems.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppMobileTopBar(
        title: greeting,
        subtitle: viewSession != null ? 'Read-only view' : shop.shopName,
        leading: ClipRRect(
          borderRadius: AppRadius.mdAll,
          child: AppCachedImage(
            storagePath: shop.photographPath,
            width: 38,
            height: 38,
            placeholderIcon: AppIcons.shop,
          ),
        ),
        trailing: profileMenu,
      ),
      body: pageBody,
      bottomNavigationBar: destinations.length < 2
          ? null
          : AppBottomNav(
              items: [
                for (final item in mobileItems) item.nav,
                if (hasOverflow) _moreItem,
              ],
              selectedIndex: mobileSelected,
              onSelect: (i) {
                if (i < mobileItems.length) {
                  context.go(mobileItems[i].route);
                } else {
                  _openMoreMenu(context, overflowItems, currentPage);
                }
              },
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected ? AppColors.selected : AppColors.surfaceMuted,
        borderRadius: AppRadius.lgAll,
        child: InkWell(
          borderRadius: AppRadius.lgAll,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 12,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.mdAll,
                    boxShadow: AppColors.softShadow,
                  ),
                  child: AppIcon(item.icon, size: 22),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    item.label,
                    style: AppFonts.text.copyWith(
                      color: selected
                          ? AppColors.primaryDark
                          : AppColors.textPrimary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                const AppIcon(
                  AppIcons.chevronRight,
                  size: 16,
                  color: AppColors.textMuted,
                ),
              ],
            ),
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
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: AppColors.selectedGradient,
        borderRadius: AppRadius.lgAll,
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: AppRadius.mdAll,
            child: AppCachedImage(
              storagePath: shop.photographPath,
              width: 40,
              height: 40,
              placeholderIcon: AppIcons.shop,
            ),
          ),
          const SizedBox(width: 10),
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
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: shop.isActive
                            ? AppColors.success
                            : AppColors.warning,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        shop.isActive
                            ? 'Open · ${shop.deliveryZone}'
                            : shop.deliveryZone,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.hint,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
