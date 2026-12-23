import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../core/widgets/layouts/app_shell_navigation.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../../services/connectivity/connectivity_service.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../auth/widgets/change_password_dialog.dart';

const List<String> _adminRoutes = ['/admin', '/admin/shops', '/admin/roles'];

const String _adminSettingsRoute = '/admin/settings';

const List<AppNavItem> _adminNavItems = [
  AppNavItem(
    label: 'Dashboard',
    icon: Icons.space_dashboard_outlined,
    selectedIcon: Icons.space_dashboard_rounded,
  ),
  AppNavItem(
    label: 'Shops',
    icon: Icons.storefront_outlined,
    selectedIcon: Icons.storefront_rounded,
  ),
  AppNavItem(
    label: 'Roles & Access',
    shortLabel: 'Roles',
    icon: Icons.admin_panel_settings_outlined,
    selectedIcon: Icons.admin_panel_settings_rounded,
  ),
];

class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  int get _selectedIndex {
    if (location.startsWith('/admin/shops')) return 1;
    if (location.startsWith('/admin/roles')) return 2;
    if (location.startsWith(_adminSettingsRoute)) return -1;
    return 0;
  }

  List<String> get _breadcrumbs {
    if (_selectedIndex < 0) return const ['Settings'];
    final section = _adminNavItems[_selectedIndex].label;
    if (location.endsWith('/products')) return [section, 'Products'];
    return [section];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((s) => s.user));
    final network = ref.watch(connectivityProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < AppBreakpoints.tabletMin;
    final isDesktop = width >= AppBreakpoints.desktopMin;
    final userCollapsed = ref.watch(sidebarCollapsedProvider);
    final selected = _selectedIndex;
    void logout() => ref.read(authProvider.notifier).logout();
    void open(int i) => context.go(_adminRoutes[i]);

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
      name: user?.name ?? 'Admin',
      email: user?.email ?? '',
      roleLabel: 'Administrator',
      phone: user?.mobileNumber,
      compact: !isDesktop,
      onLogout: logout,
      onOpenSettings: () => context.go(_adminSettingsRoute),
      onChangePassword: () => ChangePasswordDialog.show(context),
    );

    if (isMobile) {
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
          title: const AppBrandMark(size: 30),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: profileMenu,
            ),
          ],
        ),
        body: pageBody,
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: NavigationBar(
            height: 64,
            backgroundColor: AppColors.surface,
            indicatorColor: selected < 0
                ? Colors.transparent
                : AppColors.selected,
            selectedIndex: selected < 0 ? 0 : selected,
            onDestinationSelected: open,
            destinations: [
              for (final item in _adminNavItems)
                NavigationDestination(
                  icon: Icon(item.icon, color: AppColors.icon),
                  selectedIcon: selected < 0
                      ? Icon(item.icon, color: AppColors.icon)
                      : Icon(item.selectedIcon, color: AppColors.primary),
                  label: item.shortLabel,
                ),
            ],
          ),
        ),
      );
    }

    final collapsed = !isDesktop || userCollapsed;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          AppSidebar(
            items: _adminNavItems,
            selectedIndex: selected,
            collapsed: collapsed,
            canToggle: isDesktop,
            onSelect: open,
            onToggle: () =>
                ref.read(sidebarCollapsedProvider.notifier).toggle(),
          ),
          Expanded(
            child: Column(
              children: [
                AppShellTopBar(
                  root: 'Admin',
                  breadcrumbs: _breadcrumbs,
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
}
