import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_tokens.dart';
import '../icons/app_icon.dart';
import 'app_layout_widgets.dart';

class AppNavItem {
  const AppNavItem({
    required this.label,
    required this.icon,
    String? shortLabel,
  }) : shortLabel = shortLabel ?? label;

  final String label;
  final String shortLabel;
  final AppIconData icon;
}

class SidebarCollapsedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final sidebarCollapsedProvider =
    NotifierProvider<SidebarCollapsedNotifier, bool>(
      SidebarCollapsedNotifier.new,
    );

class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.collapsed,
    required this.canToggle,
    required this.onSelect,
    required this.onToggle,
    this.footer,
    this.sectionLabel = 'Menu',
  });

  final List<AppNavItem> items;
  final int selectedIndex;
  final bool collapsed;
  final bool canToggle;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggle;
  final Widget? footer;
  final String sectionLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotion.state),
        curve: AppMotion.emphasized,
        width: collapsed ? 84 : 256,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.xlAll,
          boxShadow: AppColors.softShadow,
        ),
        child: ClipRRect(
          borderRadius: AppRadius.xlAll,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 200;
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 44,
                        child: Align(
                          alignment: wide
                              ? Alignment.centerLeft
                              : Alignment.center,
                          child: Padding(
                            padding: EdgeInsets.only(left: wide ? 6 : 0),
                            child: AppBrandMark(size: 38, showTitle: wide),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      if (wide)
                        Padding(
                          padding: const EdgeInsets.only(
                            left: 12,
                            bottom: AppSpacing.xs,
                          ),
                          child: Text(
                            sectionLabel.toUpperCase(),
                            style: AppFonts.overline,
                          ),
                        ),
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < items.length; i++) ...[
                                if (i > 0) const SizedBox(height: 4),
                                AppSidebarItem(
                                  item: items[i],
                                  isSelected: selectedIndex == i,
                                  collapsed: !wide,
                                  onTap: () => onSelect(i),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (footer != null && wide)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: footer,
                        ),
                      if (canToggle)
                        _SidebarToggle(collapsed: !wide, onTap: onToggle),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarToggle extends StatelessWidget {
  const _SidebarToggle({required this.collapsed, required this.onTap});

  final bool collapsed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = collapsed ? 'Expand sidebar' : 'Collapse sidebar';
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: Material(
          color: AppColors.surfaceMuted,
          borderRadius: AppRadius.mdAll,
          child: InkWell(
            borderRadius: AppRadius.mdAll,
            onTap: onTap,
            child: SizedBox(
              height: 40,
              child: Row(
                mainAxisAlignment: collapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.start,
                children: [
                  if (!collapsed) const SizedBox(width: 12),
                  AppIcon(
                    collapsed
                        ? AppIcons.expandSidebar
                        : AppIcons.collapseSidebar,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  if (!collapsed) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Text('Collapse', style: AppFonts.note),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppSidebarItem extends StatefulWidget {
  const AppSidebarItem({
    super.key,
    required this.item,
    required this.isSelected,
    required this.collapsed,
    required this.onTap,
  });

  final AppNavItem item;
  final bool isSelected;
  final bool collapsed;
  final VoidCallback onTap;

  @override
  State<AppSidebarItem> createState() => _AppSidebarItemState();
}

class _AppSidebarItemState extends State<AppSidebarItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.isSelected;
    final duration = AppMotion.of(context, AppMotion.state);
    final tile = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Semantics(
        button: true,
        selected: selected,
        label: widget.item.label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: duration,
            curve: AppMotion.enter,
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              gradient: selected ? AppColors.selectedGradient : null,
              color: selected
                  ? null
                  : (_hovered ? AppColors.hover : Colors.transparent),
              borderRadius: AppRadius.mdAll,
            ),
            child: Row(
              mainAxisAlignment: widget.collapsed
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: duration,
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.surface : Colors.transparent,
                    borderRadius: AppRadius.smAll,
                    boxShadow: selected ? AppColors.softShadow : null,
                  ),
                  alignment: Alignment.center,
                  child: AnimatedScale(
                    scale: _hovered && !selected ? 1.08 : 1,
                    duration: duration,
                    child: AppIcon(widget.item.icon, size: 22),
                  ),
                ),
                if (!widget.collapsed) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      widget.item.label,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: AppFonts.text.copyWith(
                        color: selected
                            ? AppColors.primaryDark
                            : AppColors.textSecondary,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  AnimatedContainer(
                    duration: duration,
                    width: 6,
                    height: selected ? 6 : 0,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (!widget.collapsed) return tile;
    return Tooltip(
      message: widget.item.label,
      preferBelow: false,
      verticalOffset: 0,
      margin: const EdgeInsets.only(left: 72),
      child: tile,
    );
  }
}

String appGreeting([DateTime? now]) {
  final hour = (now ?? DateTime.now()).hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}

String appFirstName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  return parts.isEmpty ? '' : parts.first;
}

class AppShellTopBar extends StatelessWidget {
  const AppShellTopBar({
    super.key,
    required this.title,
    required this.trailing,
    this.subtitle,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      padding: EdgeInsets.only(
        left: AppBreakpoints.horizontalPadding(context),
        right: AppBreakpoints.horizontalPadding(context),
        top: 12,
      ),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Semantics(
              header: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppFonts.sectionTitle.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.note,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          trailing,
        ],
      ),
    );
  }
}

class AppMobileTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppMobileTopBar({
    super.key,
    required this.title,
    required this.trailing,
    this.subtitle,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget trailing;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: 64,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: [
              leading ?? const AppBrandMark(size: 36, showTitle: false),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.heading.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppFonts.hint,
                      ),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 0),
        child: Container(
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.xlAll,
            boxShadow: AppColors.raisedShadow,
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _BottomNavTile(
                    item: items[i],
                    selected: i == selectedIndex,
                    onTap: () => onSelect(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavTile extends StatelessWidget {
  const _BottomNavTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final AppNavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.of(context, AppMotion.state);
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: InkWell(
        borderRadius: AppRadius.lgAll,
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: duration,
              curve: AppMotion.emphasized,
              width: selected ? 56 : 40,
              height: 32,
              decoration: BoxDecoration(
                color: selected ? AppColors.primarySurface : Colors.transparent,
                borderRadius: AppRadius.pillAll,
              ),
              alignment: Alignment.center,
              child: AnimatedScale(
                scale: selected ? 1.1 : 1,
                duration: duration,
                child: AppIcon(item.icon, size: 22),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.shortLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppFonts.hint.copyWith(
                fontSize: 11,
                color: selected ? AppColors.primaryDark : AppColors.textMuted,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
