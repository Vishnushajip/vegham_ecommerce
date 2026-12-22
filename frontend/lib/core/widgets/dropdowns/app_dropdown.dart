import 'package:flutter/material.dart';

import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_tokens.dart';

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

  Future<void> _openPicker(BuildContext context) async {
    if (!enabled) return;
    final isMobile = AppBreakpoints.isMobile(context);

    if (isMobile) {
      final result = await showModalBottomSheet<T?>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
        builder: (ctx) => _DropdownSheetContent<T>(
          title: label ?? hint,
          items: items,
          selectedValue: value,
          searchable: searchable,
          allowClear: allowClear,
        ),
      );
      if (result != null || (allowClear && context.mounted)) {
        if (result == _clearSentinel) {
          onChanged(null);
        } else if (result != null) {
          onChanged(result);
        }
      }
      return;
    }

    final result = await showDialog<Object?>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgAll),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380, maxHeight: 460),
          child: _DropdownSheetContent<T>(
            title: label ?? hint,
            items: items,
            selectedValue: value,
            searchable: searchable,
            allowClear: allowClear,
          ),
        ),
      ),
    );

    if (result == _clearSentinel) {
      onChanged(null);
    } else if (result is T) {
      onChanged(result);
    }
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
          const SizedBox(height: 6),
        ],
        Material(
          color: enabled ? AppColors.surface : AppColors.disabledBackground,
          borderRadius: AppRadius.mdAll,
          child: InkWell(
            borderRadius: AppRadius.mdAll,
            onTap: enabled ? () => _openPicker(context) : null,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              decoration: BoxDecoration(
                borderRadius: AppRadius.mdAll,
                border: Border.all(
                  color: errorText != null ? AppColors.error : AppColors.border,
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
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: enabled ? AppColors.icon : AppColors.disabled,
                  ),
                ],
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

class _DropdownSheetContent<T> extends StatefulWidget {
  const _DropdownSheetContent({
    required this.title,
    required this.items,
    required this.selectedValue,
    required this.searchable,
    required this.allowClear,
  });

  final String title;
  final List<AppDropdownItem<T>> items;
  final T? selectedValue;
  final bool searchable;
  final bool allowClear;

  @override
  State<_DropdownSheetContent<T>> createState() =>
      _DropdownSheetContentState<T>();
}

class _DropdownSheetContentState<T> extends State<_DropdownSheetContent<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = _query.isEmpty
        ? widget.items
        : widget.items
              .where(
                (item) =>
                    item.label.toLowerCase().contains(_query.toLowerCase()),
              )
              .toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(widget.title, style: AppFonts.heading)),
                if (widget.allowClear)
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(_clearSentinel),
                    child: Text(
                      'Clear',
                      style: AppFonts.label.copyWith(color: AppColors.primary),
                    ),
                  ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
              ],
            ),
            if (widget.searchable) ...[
              const SizedBox(height: AppSpacing.xs),
              TextField(
                autofocus: false,
                onChanged: (v) => setState(() => _query = v.trim()),
                style: AppFonts.text,
                decoration: const InputDecoration(
                  hintText: 'Search options...',
                  prefixIcon: Icon(Icons.search_rounded, size: 18),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Flexible(
              child: filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Center(
                        child: Text(
                          'No matching options',
                          style: AppFonts.note,
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = filtered[index];
                        final isSelected = item.value == widget.selectedValue;
                        return InkWell(
                          onTap: () => Navigator.of(context).pop(item.value),
                          borderRadius: AppRadius.smAll,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.sm,
                            ),
                            color: isSelected
                                ? AppColors.selected
                                : Colors.transparent,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.label,
                                        style: AppFonts.text.copyWith(
                                          fontWeight: isSelected
                                              ? FontWeight.w600
                                              : FontWeight.w400,
                                          color: isSelected
                                              ? AppColors.primary
                                              : AppColors.textPrimary,
                                        ),
                                      ),
                                      if (item.subtitle != null)
                                        Text(
                                          item.subtitle!,
                                          style: AppFonts.hint,
                                        ),
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
