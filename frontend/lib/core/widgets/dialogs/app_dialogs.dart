import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_tokens.dart';
import '../buttons/app_button.dart';

Future<T?> _presentDialog<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool dismissible = true,
}) {
  final reduced = AppMotion.reduced(context);
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.overlay,
    transitionDuration: reduced ? Duration.zero : AppMotion.dialog,
    pageBuilder: (ctx, _, _) => SafeArea(child: Builder(builder: builder)),
    transitionBuilder: (ctx, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.enter,
        reverseCurve: AppMotion.exit,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween(begin: 0.96, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _DialogFrame extends StatelessWidget {
  const _DialogFrame({required this.maxWidth, required this.child});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.md,
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: size.height * 0.9,
          ),
          child: Material(
            color: AppColors.surface,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            shadowColor: Colors.transparent,
            borderRadius: AppRadius.lgAll,
            clipBehavior: Clip.antiAlias,
            child: child,
          ),
        ),
      ),
    );
  }
}

class AppDialog {
  AppDialog._();

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required Widget child,
    double maxWidth = AppBreakpoints.dialogMaxWidth,
  }) {
    return _presentDialog<T>(
      context,
      (ctx) => _DialogFrame(
        maxWidth: maxWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppFonts.sectionTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: AppColors.icon,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: child,
              ),
            ),
          ],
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
    IconData? icon,
  }) async {
    final tone = isDestructive ? AppColors.error : AppColors.primary;
    final toneSurface = isDestructive
        ? AppColors.errorSurface
        : AppColors.primarySurface;
    final result = await _presentDialog<bool>(
      context,
      (ctx) => CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter): () =>
              Navigator.of(ctx).pop(true),
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              Navigator.of(ctx).pop(false),
        },
        child: Focus(
          autofocus: true,
          child: _DialogFrame(
            maxWidth: 420,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: toneSurface,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon ??
                          (isDestructive
                              ? Icons.warning_amber_rounded
                              : Icons.help_outline_rounded),
                      size: 20,
                      color: tone,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(title, style: AppFonts.sectionTitle),
                  const SizedBox(height: AppSpacing.xs),
                  Text(message, style: AppFonts.note),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
                        child: AppButton(
                          label: cancelLabel,
                          variant: AppButtonVariant.outlined,
                          onPressed: () => Navigator.of(ctx).pop(false),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Flexible(
                        child: AppButton(
                          label: confirmLabel,
                          variant: isDestructive
                              ? AppButtonVariant.danger
                              : AppButtonVariant.primary,
                          onPressed: () => Navigator.of(ctx).pop(true),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return result ?? false;
  }
}

class AppBottomSheet {
  AppBottomSheet._();

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required WidgetBuilder builder,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.overlay,
      sheetAnimationStyle: AppMotion.reduced(context)
          ? AnimationStyle.noAnimation
          : null,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: AppSpacing.xs),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: AppRadius.pillAll,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.sm,
                AppSpacing.xs,
              ),
              child: Row(
                children: [
                  Expanded(child: Text(title, style: AppFonts.sectionTitle)),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.xs,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Builder(builder: builder),
              ),
            ),
          ],
        ),
      ),
    );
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
