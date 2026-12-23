import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/icons/app_icon.dart';
import '../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../core/widgets/layouts/app_shell_navigation.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../../services/connectivity/connectivity_service.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../auth/widgets/change_password_dialog.dart';
import '../../shared/models/domain_models.dart';

class _AdminDestination {
  const _AdminDestination(this.page, this.nav);

  final String page;
  final AppNavItem nav;

  String get route => AdminPage.routeFor(page);
}

const List<_AdminDestination> _allDestinations = [
  _AdminDestination(
    AdminPage.dashboard,
    AppNavItem(
      label: 'Dashboard',
      shortLabel: 'Home',
      icon: AppIcons.dashboard,
    ),
  ),
  _AdminDestination(
    AdminPage.analytics,
    AppNavItem(label: 'Analytics', icon: AppIcons.analytics),
  ),
  _AdminDestination(
    AdminPage.shops,
    AppNavItem(label: 'Shops', icon: AppIcons.shop),
  ),
  _AdminDestination(
    AdminPage.team,
    AppNavItem(label: 'Team & Roles', shortLabel: 'Team', icon: AppIcons.roles),
  ),
];

class AdminShell extends ConsumerWidget {
  const AdminShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((s) => s.user));
    final network = ref.watch(connectivityProvider);
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < AppBreakpoints.tabletMin;
    final isDesktop = width >= AppBreakpoints.desktopMin;
    final userCollapsed = ref.watch(sidebarCollapsedProvider);

    final destinations = _allDestinations
        .where((d) => user == null || user.canAccessAdminPage(d.page))
        .toList();
    final currentPage = AdminPage.pageForLocation(location);
    final selected = destinations.indexWhere((d) => d.page == currentPage);
    void open(int i) => context.go(destinations[i].route);

    final name = user?.name ?? '';
    final greeting = name.isEmpty
        ? appGreeting()
        : '${appGreeting()}, ${appFirstName(name)}';

    final profileMenu = AppProfileMenuButton(
      profile: AppProfileInfo(
        name: name.isEmpty ? 'Administrator' : name,
        email: user?.contactEmail ?? '',
        roleLabel: user?.roleDisplayLabel ?? 'Administrator',
        username: user?.username,
        phone: user?.mobileNumber,
      ),
      compact: !isDesktop,
      onLogout: () => ref.read(authProvider.notifier).logout(),
      onChangePassword: () => ChangePasswordDialog.show(context),
    );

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

    if (isMobile) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppMobileTopBar(
          title: greeting,
          subtitle: 'Vegham Admin',
          trailing: profileMenu,
        ),
        body: pageBody,
        bottomNavigationBar: destinations.length < 2
            ? null
            : AppBottomNav(
                items: [for (final d in destinations) d.nav],
                selectedIndex: selected,
                onSelect: open,
              ),
      );
    }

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
            sectionLabel: 'Admin',
          ),
          Expanded(
            child: Column(
              children: [
                AppShellTopBar(
                  title: greeting,
                  subtitle: AppFormatters.longDate(DateTime.now()),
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
