import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_tokens.dart';

import '../icons/app_icon.dart';

class AppDropdownItem<T> {
  const AppDropdownItem({
    required this.value,
    required this.label,
    this.subtitle,
  });

  final T value;
  final String label;
  final String? subtitle;
}

class AppDropdown<T> extends StatelessWidget {
  const AppDropdown({
    super.key,
    required this.items,
    required this.value,
    required this.onChanged,
    this.label,
    this.hint = 'Select an option',
    this.errorText,
    this.searchable = false,
    this.allowClear = false,
    this.enabled = true,
    this.maxWidth,
  });

  final List<AppDropdownItem<T>> items;
  final T? value;
  final ValueChanged<T?> onChanged;
  final String? label;
  final String hint;
  final String? errorText;
  final bool searchable;
  final bool allowClear;
  final bool enabled;
  final double? maxWidth;

  AppDropdownItem<T>? get _selected {
    for (final item in items) {
      if (item.value == value) {
        return item;
      }
    }
    return null;
  }

  Future<void> _openPicker(BuildContext fieldContext) async {
    if (!enabled) return;
    final result = AppBreakpoints.isMobile(fieldContext)
        ? await _showBottomSheet(fieldContext)
        : await _showAnchoredMenu(fieldContext);
    if (result == _clearSentinel) {
      onChanged(null);
    } else if (result is T) {
      onChanged(result);
    }
  }

  Future<Object?> _showBottomSheet(BuildContext context) {
    return showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => _DropdownOptions<T>(
        title: label ?? hint,
        items: items,
        selectedValue: value,
        searchable: searchable,
        allowClear: allowClear,
        anchored: false,
      ),
    );
  }

  Future<Object?> _showAnchoredMenu(BuildContext fieldContext) {
    final navigator = Navigator.of(fieldContext, rootNavigator: true);
    final field = fieldContext.findRenderObject()! as RenderBox;
    final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
    final anchor = Rect.fromPoints(
      field.localToGlobal(Offset.zero, ancestor: overlay),
      field.localToGlobal(
        field.size.bottomRight(Offset.zero),
        ancestor: overlay,
      ),
    );
    return navigator.push<Object?>(
      _AnchoredMenuRoute(
        anchor: anchor,
        viewSize: MediaQuery.sizeOf(fieldContext),
        barrierLabel: MaterialLocalizations.of(fieldContext)
            .modalBarrierDismissLabel,
        duration: AppMotion.of(fieldContext, AppMotion.fast),
        child: _DropdownOptions<T>(
          title: label ?? hint,
          items: items,
          selectedValue: value,
          searchable: searchable,
          allowClear: allowClear,
          anchored: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final selected = _selected;

    final control = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(label!, style: AppFonts.label),
          const SizedBox(height: 8),
        ],
        Builder(
          builder: (fieldContext) => Semantics(
            button: true,
            enabled: enabled,
            label: label ?? hint,
            value: selected?.label,
            child: Material(
              color: enabled
                  ? AppColors.surfaceSunken
                  : AppColors.disabledBackground,
              borderRadius: AppRadius.mdAll,
              child: InkWell(
                borderRadius: AppRadius.mdAll,
                hoverColor: AppColors.hover,
                onTap: enabled ? () => _openPicker(fieldContext) : null,
                child: Container(
                  height: 50,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: AppRadius.mdAll,
                    border: Border.all(
                      color: errorText != null
                          ? AppColors.error
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selected?.label ?? hint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.text.copyWith(
                            color: selected != null
                                ? AppColors.textPrimary
                                : AppColors.textMuted,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      AppIcon(
                        AppIcons.chevronDown,
                        size: 20,
                        color: enabled ? AppColors.icon : AppColors.disabled,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Text(
            errorText!,
            style: AppFonts.hint.copyWith(color: AppColors.error),
          ),
        ],
      ],
    );

    if (!isMobile) {
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? AppBreakpoints.dropdownMaxWidth,
        ),
        child: control,
      );
    }
    return control;
  }
}

const Object _clearSentinel = Object();

class _AnchoredMenuRoute extends PopupRoute<Object?> {
  _AnchoredMenuRoute({
    required this.anchor,
    required this.viewSize,
    required this.barrierLabel,
    required this.duration,
    required this.child,
  });

  final Rect anchor;
  final Size viewSize;
  final Duration duration;
  final Widget child;

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => duration;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final size = MediaQuery.sizeOf(context);
    if (size != viewSize) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (isActive && isCurrent) navigator?.pop();
      });
    }
    return CustomSingleChildLayout(
      delegate: _AnchoredMenuLayout(
        anchor: anchor,
        safeArea: MediaQuery.paddingOf(context),
      ),
      child: child,
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: AppMotion.enter,
        reverseCurve: AppMotion.exit,
      ),
      child: child,
    );
  }
}

class _AnchoredMenuLayout extends SingleChildLayoutDelegate {
  _AnchoredMenuLayout({required this.anchor, required this.safeArea});

  final Rect anchor;
  final EdgeInsets safeArea;

  static const double _gap = 6;
  static const double _margin = 8;
  static const double _minWidth = 240;
  static const double _maxWidth = 380;
  static const double _maxHeight = 360;
  static const double _preferredBelow = 220;

  double _spaceBelow(Size size) =>
      size.height - safeArea.bottom - anchor.bottom - _gap - _margin;

  double _spaceAbove() => anchor.top - safeArea.top - _gap - _margin;

  bool _opensAbove(Size size) {
    final below = _spaceBelow(size);
    return below < _preferredBelow && _spaceAbove() > below;
  }

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final size = constraints.biggest;
    final widthLimit = math.max(0.0, size.width - _margin * 2);
    final width = math.min(
      widthLimit,
      anchor.width.clamp(_minWidth, _maxWidth).toDouble(),
    );
    final space = _opensAbove(size) ? _spaceAbove() : _spaceBelow(size);
    final height = math.max(0.0, math.min(_maxHeight, space));
    return BoxConstraints(minWidth: width, maxWidth: width, maxHeight: height);
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxLeft = math.max(_margin, size.width - childSize.width - _margin);
    final left = anchor.left.clamp(_margin, maxLeft).toDouble();
    final top = _opensAbove(size)
        ? anchor.top - _gap - childSize.height
        : anchor.bottom + _gap;
    return Offset(left, top);
  }

  @override
  bool shouldRelayout(_AnchoredMenuLayout oldDelegate) =>
      anchor != oldDelegate.anchor || safeArea != oldDelegate.safeArea;
}

class _DropdownOptions<T> extends StatefulWidget {
  const _DropdownOptions({
    required this.title,
    required this.items,
    required this.selectedValue,
    required this.searchable,
    required this.allowClear,
    required this.anchored,
  });

  final String title;
  final List<AppDropdownItem<T>> items;
  final T? selectedValue;
  final bool searchable;
  final bool allowClear;
  final bool anchored;

  @override
  State<_DropdownOptions<T>> createState() => _DropdownOptionsState<T>();
}

class _DropdownOptionsState<T> extends State<_DropdownOptions<T>> {
  String _query = '';

  List<AppDropdownItem<T>> get _filtered {
    if (_query.isEmpty) return widget.items;
    final query = _query.toLowerCase();
    return widget.items
        .where((item) => item.label.toLowerCase().contains(query))
        .toList();
  }

  void _close([Object? result]) => Navigator.of(context).pop(result);

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final hasSelection = widget.selectedValue != null;
    final autofocusSelected = widget.anchored && !widget.searchable;
    final focusSelected =
        autofocusSelected &&
        filtered.any((item) => item.value == widget.selectedValue);

    final options = filtered.isEmpty
        ? Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Center(
              child: Text('No matching options', style: AppFonts.note),
            ),
          )
        : ListView.separated(
            shrinkWrap: true,
            padding: widget.anchored
                ? const EdgeInsets.symmetric(vertical: AppSpacing.xxs)
                : EdgeInsets.zero,
            itemCount: filtered.length,
            separatorBuilder: (_, _) => widget.anchored
                ? const SizedBox.shrink()
                : const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = filtered[index];
              final isSelected = item.value == widget.selectedValue;
              return _OptionTile(
                label: item.label,
                subtitle: item.subtitle,
                selected: isSelected,
                dense: widget.anchored,
                autofocus: focusSelected
                    ? isSelected
                    : autofocusSelected && index == 0,
                onTap: () => _close(item.value),
              );
            },
          );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!widget.anchored)
          Row(
            children: [
              Expanded(child: Text(widget.title, style: AppFonts.heading)),
              if (widget.allowClear)
                TextButton(
                  onPressed: () => _close(_clearSentinel),
                  child: Text(
                    'Clear',
                    style: AppFonts.label.copyWith(color: AppColors.primary),
                  ),
                ),
              IconButton(
                tooltip: 'Close',
                onPressed: _close,
                icon: const AppIcon(AppIcons.close, size: 20),
              ),
            ],
          ),
        if (widget.searchable) ...[
          if (!widget.anchored) const SizedBox(height: AppSpacing.xs),
          TextField(
            autofocus: widget.anchored && AppBreakpoints.isDesktop(context),
            onChanged: (v) => setState(() => _query = v.trim()),
            onSubmitted: (_) {
              if (filtered.isNotEmpty) _close(filtered.first.value);
            },
            textInputAction: TextInputAction.done,
            style: AppFonts.text,
            decoration: InputDecoration(
              hintText: 'Search options...',
              prefixIcon: const AppIcon(AppIcons.search, size: 18),
              isDense: widget.anchored,
            ),
          ),
        ],
        if (widget.anchored && widget.allowClear && hasSelection)
          _OptionTile(
            label: 'Clear selection',
            selected: false,
            dense: true,
            muted: true,
            onTap: () => _close(_clearSentinel),
          ),
        if (!widget.anchored || widget.searchable)
          const SizedBox(height: AppSpacing.xs),
        Flexible(child: options),
      ],
    );

    if (!widget.anchored) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: content,
        ),
      );
    }

    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.arrowDown): NextFocusIntent(),
        SingleActivator(LogicalKeyboardKey.arrowUp): PreviousFocusIntent(),
      },
      child: FocusTraversalGroup(
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: widget.title,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: AppRadius.mdAll,
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondary.withValues(alpha: 0.14),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Material(
              color: AppColors.surface,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.mdAll,
                side: const BorderSide(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: content,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.label,
    required this.selected,
    required this.dense,
    required this.onTap,
    this.subtitle,
    this.autofocus = false,
    this.muted = false,
  });

  final String label;
  final String? subtitle;
  final bool selected;
  final bool dense;
  final bool autofocus;
  final bool muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = muted
        ? AppColors.textSecondary
        : selected
        ? AppColors.primary
        : AppColors.textPrimary;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        autofocus: autofocus,
        onTap: onTap,
        borderRadius: AppRadius.smAll,
        focusColor: AppColors.selected,
        hoverColor: AppColors.surfaceMuted,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: dense ? 10 : AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.selected : Colors.transparent,
            borderRadius: dense ? AppRadius.smAll : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.text.copyWith(
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: textColor,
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
              if (selected)
                const AppIcon(
                  AppIcons.check,
                  size: 18,
                  color: AppColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
