import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/layouts/app_profile_menu.dart';
import '../../../core/widgets/states/app_states.dart';
import '../../../services/connectivity/connectivity_service.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../dashboard/admin_dashboard_view.dart';
import '../shops/views/admin_shops_view.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final network = ref.watch(connectivityProvider);
    final isDesktop = AppBreakpoints.isDesktop(context);
    final isTablet = AppBreakpoints.isTablet(context);
    final userName = user?.name ?? 'Vegham Admin';
    final userEmail = user?.email ?? 'admin@vegham.demo';
    final sectionTitle = _selectedIndex == 0 ? 'Dashboard' : 'Shop Management';

    final pages = [
      AdminDashboardView(
        onViewShops: () => setState(() => _selectedIndex = 1),
      ),
      const AdminShopsView(),
    ];

    final pageBody = Column(
      children: [
        if (network.isOffline || network.isSlow)
          AppSlowInternetBanner(
            isOffline: network.isOffline,
            onRetry: () => ref.read(connectivityProvider.notifier).checkNow(),
          ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.topCenter,
              fit: StackFit.expand,
              children: [
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            ),
            child: KeyedSubtree(
              key: ValueKey(_selectedIndex),
              child: pages[_selectedIndex],
            ),
          ),
        ),
      ],
    );

    if (isDesktop) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Row(
          children: [
            _DesktopSidebar(
              selectedIndex: _selectedIndex,
              onSelect: (index) => setState(() => _selectedIndex = index),
            ),
            Expanded(
              child: Column(
                children: [
                  _AdminTopBar(
                    sectionTitle: sectionTitle,
                    userName: userName,
                    userEmail: userEmail,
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
              selectedIndex: _selectedIndex,
              indicatorColor: AppColors.selected,
              onDestinationSelected: (i) => setState(() => _selectedIndex = i),
              labelType: NavigationRailLabelType.all,
              leading: const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: AppBrandMark(showTitle: false, size: 36),
              ),
              destinations: const [
                NavigationRailDestination(
                  icon: AppFlatIcon(
                    url: AppFlatIcons.dashboard,
                    fallbackIcon: Icons.dashboard_outlined,
                    size: 22,
                  ),
                  selectedIcon: AppFlatIcon(
                    url: AppFlatIcons.dashboard,
                    fallbackIcon: Icons.dashboard_rounded,
                    size: 24,
                  ),
                  label: Text('Dashboard'),
                ),
                NavigationRailDestination(
                  icon: AppFlatIcon(
                    url: AppFlatIcons.shop,
                    fallbackIcon: Icons.storefront_outlined,
                    size: 22,
                  ),
                  selectedIcon: AppFlatIcon(
                    url: AppFlatIcons.shop,
                    fallbackIcon: Icons.storefront_rounded,
                    size: 24,
                  ),
                  label: Text('Shops'),
                ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Column(
                children: [
                  _AdminTopBar(
                    sectionTitle: sectionTitle,
                    userName: userName,
                    userEmail: userEmail,
                    compactProfile: true,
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.border),
        ),
        title: const AppBrandMark(size: 32),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: AppProfileMenuButton(
              name: userName,
              email: userEmail,
              roleLabel: 'Administrator',
              subtitle: 'Admin Panel',
              compact: true,
              onLogout: () => ref.read(authProvider.notifier).logout(),
            ),
          ),
        ],
      ),
      body: pageBody,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.selected,
          selectedIndex: _selectedIndex,
          onDestinationSelected: (i) => setState(() => _selectedIndex = i),
          destinations: const [
            NavigationDestination(
              icon: AppFlatIcon(
                url: AppFlatIcons.dashboard,
                fallbackIcon: Icons.dashboard_outlined,
                size: 22,
              ),
              selectedIcon: AppFlatIcon(
                url: AppFlatIcons.dashboard,
                fallbackIcon: Icons.dashboard_rounded,
                size: 24,
              ),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: AppFlatIcon(
                url: AppFlatIcons.shop,
                fallbackIcon: Icons.storefront_outlined,
                size: 22,
              ),
              selectedIcon: AppFlatIcon(
                url: AppFlatIcons.shop,
                fallbackIcon: Icons.storefront_rounded,
                size: 24,
              ),
              label: 'Shops',
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminTopBar extends StatelessWidget {
  const _AdminTopBar({
    required this.sectionTitle,
    required this.userName,
    required this.userEmail,
    required this.onLogout,
    this.compactProfile = false,
  });

  final String sectionTitle;
  final String userName;
  final String userEmail;
  final VoidCallback onLogout;
  final bool compactProfile;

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
                  Icons.admin_panel_settings_rounded,
                  size: 14,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: 6),
                Text(
                  'Admin Portal',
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
          AppProfileMenuButton(
            name: userName,
            email: userEmail,
            roleLabel: 'Administrator',
            subtitle: 'Zones 1–6',
            compact: compactProfile,
            onLogout: onLogout,
          ),
        ],
      ),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.selectedIndex,
    required this.onSelect,
  });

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
                  'WORKSPACE',
                  style: AppFonts.hint.copyWith(
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              _SidebarItem(
                iconUrl: AppFlatIcons.dashboard,
                fallbackIcon: Icons.dashboard_rounded,
                label: 'Dashboard',
                isSelected: selectedIndex == 0,
                onTap: () => onSelect(0),
              ),
              const SizedBox(height: 6),
              _SidebarItem(
                iconUrl: AppFlatIcons.shop,
                fallbackIcon: Icons.storefront_rounded,
                label: 'Shop Management',
                isSelected: selectedIndex == 1,
                onTap: () => onSelect(1),
              ),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: AppRadius.smAll,
                          ),
                          child: const Icon(
                            Icons.shield_outlined,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            'Encrypted API',
                            style: AppFonts.label.copyWith(
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'X25519 + AES-256-GCM transport security active across all admin requests.',
                      style: AppFonts.hint.copyWith(height: 1.35),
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

class _SidebarItem extends StatefulWidget {
  const _SidebarItem({
    required this.iconUrl,
    required this.fallbackIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String iconUrl;
  final IconData fallbackIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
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
                  AppFlatIcon(
                    url: widget.iconUrl,
                    fallbackIcon: widget.fallbackIcon,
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
