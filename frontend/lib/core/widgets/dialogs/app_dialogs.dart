import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../responsive/app_breakpoints.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_fonts.dart';
import '../../theme/app_motion.dart';
import '../../theme/app_tokens.dart';
import '../buttons/app_button.dart';
import '../icons/app_icon.dart';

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
        curve: AppMotion.emphasized,
        reverseCurve: AppMotion.exit,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.03),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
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
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: AppRadius.xlAll,
              boxShadow: AppColors.raisedShadow,
            ),
            child: Material(
              color: AppColors.surface,
              surfaceTintColor: Colors.transparent,
              borderRadius: AppRadius.xlAll,
              clipBehavior: Clip.antiAlias,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class AppSheetHeader extends StatelessWidget {
  const AppSheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.tone = AppTone.mint,
    this.onClose,
  });

  final String title;
  final String? subtitle;
  final AppIconData? icon;
  final AppTone tone;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (icon != null) ...[
          AppIconBubble(icon: icon!, tone: tone, size: 44),
          const SizedBox(width: AppSpacing.sm),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                style: AppFonts.sectionTitle.copyWith(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: AppFonts.note, maxLines: 2),
              ],
            ],
          ),
        ),
        if (onClose != null) ...[
          const SizedBox(width: AppSpacing.xs),
          AppIconButton(
            icon: AppIcons.close,
            tooltip: 'Close',
            size: 36,
            backgroundColor: AppColors.surfaceMuted,
            color: AppColors.textSecondary,
            onPressed: onClose,
          ),
        ],
      ],
    );
  }
}

class AppDialog {
  AppDialog._();

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required Widget child,
    String? subtitle,
    AppIconData? icon,
    AppTone tone = AppTone.mint,
    double maxWidth = AppBreakpoints.dialogMaxWidth,
  }) {
    if (AppBreakpoints.isMobile(context)) {
      return AppBottomSheet.show<T>(
        context: context,
        title: title,
        subtitle: subtitle,
        icon: icon,
        tone: tone,
        builder: (_) => child,
      );
    }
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
                AppSpacing.lg,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: AppSheetHeader(
                title: title,
                subtitle: subtitle,
                icon: icon,
                tone: tone,
                onClose: () => Navigator.of(ctx).pop(),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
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
    AppIconData? icon,
  }) async {
    final tone = isDestructive ? AppTone.rose : AppTone.mint;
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
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _PulseBubble(
                    child: AppIconBubble(
                      icon:
                          icon ??
                          (isDestructive ? AppIcons.warning : AppIcons.help),
                      tone: tone,
                      size: 64,
                      circle: true,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppFonts.sectionTitle.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: AppFonts.note.copyWith(height: 1.5),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: cancelLabel,
                          variant: AppButtonVariant.outlined,
                          expand: true,
                          onPressed: () => Navigator.of(ctx).pop(false),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppButton(
                          label: confirmLabel,
                          expand: true,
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

class _PulseBubble extends StatefulWidget {
  const _PulseBubble({required this.child});

  final Widget child;

  @override
  State<_PulseBubble> createState() => _PulseBubbleState();
}

class _PulseBubbleState extends State<_PulseBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.value = 1;
    } else if (!_controller.isAnimating && _controller.value == 0) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: CurvedAnimation(parent: _controller, curve: AppMotion.pop),
      child: widget.child,
    );
  }
}

class AppBottomSheet {
  AppBottomSheet._();

  static Future<T?> show<T>({
    required BuildContext context,
    required String title,
    required WidgetBuilder builder,
    String? subtitle,
    AppIconData? icon,
    AppTone tone = AppTone.mint,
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
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AppSheetHandle(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.md,
                AppSpacing.xs,
              ),
              child: AppSheetHeader(
                title: title,
                subtitle: subtitle,
                icon: icon,
                tone: tone,
                onClose: () => Navigator.of(ctx).pop(),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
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

class AppSheetHandle extends StatelessWidget {
  const AppSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        width: 40,
        height: 5,
        decoration: BoxDecoration(
          color: AppColors.borderStrong,
          borderRadius: AppRadius.pillAll,
        ),
      ),
    );
  }
}

class AppSnackbar {
  AppSnackbar._();

  static OverlayEntry? _activeEntry;
  static Timer? _dismissTimer;
  static const Duration _visibleFor = Duration(milliseconds: 3200);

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
        visibleFor: _visibleFor,
        onDismiss: () {
          _dismissTimer?.cancel();
          _activeEntry?.remove();
          _activeEntry = null;
        },
      ),
    );

    _activeEntry = entry;
    overlay.insert(entry);
    _dismissTimer = Timer(_visibleFor, () {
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
    required this.visibleFor,
    required this.onDismiss,
  });

  final String message;
  final bool isError;
  final bool isSuccess;
  final bool isDesktop;
  final Duration visibleFor;
  final VoidCallback onDismiss;

  @override
  State<_CustomMessengerToast> createState() => _CustomMessengerToastState();
}

class _CustomMessengerToastState extends State<_CustomMessengerToast>
    with TickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  )..forward();
  late final AnimationController _countdown = AnimationController(
    vsync: this,
    duration: widget.visibleFor,
  )..forward();

  @override
  void dispose() {
    _anim.dispose();
    _countdown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (tone, icon, title) = widget.isError
        ? (AppTone.rose, AppIcons.error, 'Something went wrong')
        : widget.isSuccess
        ? (AppTone.mint, AppIcons.success, 'Done')
        : (AppTone.sky, AppIcons.info, 'Heads up');

    final card = Material(
      color: Colors.transparent,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: widget.isDesktop ? 400 : double.infinity,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppRadius.lgAll,
            boxShadow: AppColors.raisedShadow,
          ),
          child: ClipRRect(
            borderRadius: AppRadius.lgAll,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.sm,
                    AppSpacing.xs,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      AppIconBubble(icon: icon, tone: tone, size: 40),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: AppFonts.label),
                            const SizedBox(height: 2),
                            Text(
                              widget.message,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: AppFonts.note,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Dismiss',
                        onPressed: widget.onDismiss,
                        icon: const AppIcon(
                          AppIcons.close,
                          size: 16,
                          color: AppColors.textMuted,
                        ),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedBuilder(
                  animation: _countdown,
                  builder: (context, _) => Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: 1 - _countdown.value,
                      child: Container(height: 3, color: tone.foreground),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final offsetTween = Tween<Offset>(
      begin: Offset(widget.isDesktop ? 0.2 : 0, widget.isDesktop ? 0 : 0.4),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _anim, curve: AppMotion.emphasized));

    final animated = FadeTransition(
      opacity: _anim,
      child: SlideTransition(position: offsetTween, child: card),
    );

    if (widget.isDesktop) {
      return Positioned(top: 20, right: 24, child: SafeArea(child: animated));
    }

    return Positioned(
      left: 16,
      right: 16,
      bottom: 92,
      child: SafeArea(child: animated),
    );
  }
}
