import 'dart:async';

import 'package:flutter/material.dart';

import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_tokens.dart';
import '../buttons/app_button.dart';

class AppDialog {
  AppDialog._();

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required Widget child,
    double maxWidth = AppBreakpoints.dialogMaxWidth,
  }) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.90;
    return showDialog<T>(
      context: context,
      barrierColor: AppColors.overlay,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(AppSpacing.md),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: maxHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(title, style: AppFonts.sectionTitle),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                const Divider(height: 1),
                const SizedBox(height: AppSpacing.md),
                Flexible(
                  child: SingleChildScrollView(
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppConfirmationDialog {
  AppConfirmationDialog._();

  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.overlay,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: AppFonts.sectionTitle),
                const SizedBox(height: AppSpacing.xs),
                Text(message, style: AppFonts.text),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    AppButton(
                      label: cancelLabel,
                      variant: AppButtonVariant.outlined,
                      onPressed: () => Navigator.of(ctx).pop(false),
                    ),
                    AppButton(
                      label: confirmLabel,
                      variant: isDestructive
                          ? AppButtonVariant.danger
                          : AppButtonVariant.primary,
                      onPressed: () => Navigator.of(ctx).pop(true),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return result ?? false;
  }
}

class AppSnackbar {
  AppSnackbar._();

  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;

  static void show(
    BuildContext context,
    String message, {
    bool isError = false,
    bool isSuccess = false,
  }) {
    _dismissTimer?.cancel();
    _activeEntry?.remove();
    _activeEntry = null;

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final isDesktop = !AppBreakpoints.isMobile(context);
    final entry = OverlayEntry(
      builder: (ctx) => _CustomMessengerToast(
        message: message,
        isError: isError,
        isSuccess: isSuccess,
        isDesktop: isDesktop,
        onDismiss: () {
          _dismissTimer?.cancel();
          _activeEntry?.remove();
          _activeEntry = null;
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
    _dismissTimer = Timer(const Duration(seconds: 3), () {
      _activeEntry?.remove();
      _activeEntry = null;
    });
  }
}

class _CustomMessengerToast extends StatefulWidget {
  const _CustomMessengerToast({
    required this.message,
    required this.isError,
    required this.isSuccess,
    required this.isDesktop,
    required this.onDismiss,
  });

  final String message;
  final bool isError;
  final bool isSuccess;
  final bool isDesktop;
  final VoidCallback onDismiss;

  @override
  State<_CustomMessengerToast> createState() => _CustomMessengerToastState();
}

class _CustomMessengerToastState extends State<_CustomMessengerToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (accent, bg, icon, title) = widget.isError
        ? (
            AppColors.error,
            AppColors.errorSurface,
            Icons.error_outline_rounded,
            'Action Failed',
          )
        : widget.isSuccess
        ? (
            AppColors.success,
            AppColors.successSurface,
            Icons.check_circle_outline_rounded,
            'Success',
          )
        : (
            AppColors.primary,
            AppColors.primarySurface,
            Icons.info_outline_rounded,
            'Notice',
          );

    final card = Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: widget.isDesktop ? 390 : double.infinity,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.lgAll,
            border: Border.all(color: accent.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                color: AppColors.secondary.withValues(alpha: 0.12),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: AppRadius.smAll,
                ),
                child: Icon(icon, size: 18, color: accent),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppFonts.label.copyWith(color: accent)),
                    const SizedBox(height: 2),
                    Text(
                      widget.message,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppFonts.note.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              IconButton(
                onPressed: widget.onDismiss,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppColors.textMuted,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
              ),
            ],
          ),
        ),
      ),
    );

    final offsetTween = Tween<Offset>(
      begin: Offset(0, widget.isDesktop ? -0.25 : 0.25),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));

    if (widget.isDesktop) {
      return Positioned(
        top: 20,
        right: 24,
        child: SafeArea(
          child: FadeTransition(
            opacity: _anim,
            child: SlideTransition(position: offsetTween, child: card),
          ),
        ),
      );
    }

    return Positioned(
      left: 16,
      right: 16,
      bottom: 20,
      child: SafeArea(
        child: FadeTransition(
          opacity: _anim,
          child: SlideTransition(position: offsetTween, child: card),
        ),
      ),
    );
  }
}
