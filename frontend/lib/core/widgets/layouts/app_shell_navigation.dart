import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_tokens.dart';
import 'app_layout_widgets.dart';

class AppNavItem {
  const AppNavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    String? shortLabel,
  }) : shortLabel = shortLabel ?? label;

  final String label;
  final String shortLabel;
  final IconData icon;
  final IconData selectedIcon;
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
  });

  final List<AppNavItem> items;
  final int selectedIndex;
  final bool collapsed;
  final bool canToggle;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggle;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.of(context, AppMotion.state),
      curve: AppMotion.standard,
      width: collapsed ? 76 : 240,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 40,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 180;
                    return Align(
                      alignment: wide ? Alignment.centerLeft : Alignment.center,
                      child: Padding(
                        padding: EdgeInsets.only(left: wide ? 6 : 0),
                        child: AppBrandMark(size: 34, showTitle: wide),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.xxs),
                        AppSidebarItem(
                          item: items[i],
                          isSelected: selectedIndex == i,
                          collapsed: collapsed,
                          onTap: () => onSelect(i),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (footer != null)
                LayoutBuilder(
                  builder: (context, constraints) => constraints.maxWidth >= 180
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                          child: footer,
                        )
                      : const SizedBox.shrink(),
                ),
              if (canToggle)
                AppSidebarItem(
                  item: AppNavItem(
                    label: collapsed ? 'Expand sidebar' : 'Collapse sidebar',
                    icon: collapsed
                        ? Icons.keyboard_double_arrow_right_rounded
                        : Icons.keyboard_double_arrow_left_rounded,
                    selectedIcon: Icons.menu_open_rounded,
                  ),
                  isSelected: false,
                  collapsed: collapsed,
                  onTap: onToggle,
                ),
            ],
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
    final bg = selected
        ? AppColors.selected
        : (_hovered ? AppColors.hover : Colors.transparent);
    final fg = selected ? AppColors.primaryDark : AppColors.textSecondary;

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
            duration: AppMotion.of(context, AppMotion.hover),
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            decoration: BoxDecoration(color: bg, borderRadius: AppRadius.mdAll),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final showLabel = constraints.maxWidth >= 120;
                return Row(
                  mainAxisAlignment: showLabel
                      ? MainAxisAlignment.start
                      : MainAxisAlignment.center,
                  children: [
                    Icon(
                      selected ? widget.item.selectedIcon : widget.item.icon,
                      size: 20,
                      color: selected ? AppColors.primary : AppColors.icon,
                    ),
                    if (showLabel) ...[
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          widget.item.label,
                          maxLines: 1,
                          overflow: TextOverflow.fade,
                          softWrap: false,
                          style: AppFonts.text.copyWith(
                            color: fg,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ],
                );
              },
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
      margin: const EdgeInsets.only(left: 64),
      child: tile,
    );
  }
}

class AppShellTopBar extends StatelessWidget {
  const AppShellTopBar({
    super.key,
    required this.root,
    required this.breadcrumbs,
    required this.trailing,
  });

  final String root;
  final List<String> breadcrumbs;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      padding: EdgeInsets.symmetric(
        horizontal: AppBreakpoints.horizontalPadding(context),
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      root,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.note.copyWith(color: AppColors.textMuted),
                    ),
                  ),
                  for (var i = 0; i < breadcrumbs.length; i++) ...[
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: AppColors.textMuted,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        breadcrumbs[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: i == breadcrumbs.length - 1
                            ? AppFonts.label
                            : AppFonts.note,
                      ),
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
