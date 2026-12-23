import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/responsive/app_breakpoints.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/icons/app_icon.dart';
import '../../shared/models/domain_models.dart';

class ViewSessionBanner extends StatefulWidget {
  const ViewSessionBanner({
    super.key,
    required this.session,
    required this.onExit,
    required this.onExpired,
  });

  final ViewSessionInfo session;
  final VoidCallback onExit;
  final VoidCallback onExpired;

  @override
  State<ViewSessionBanner> createState() => _ViewSessionBannerState();
}

class _ViewSessionBannerState extends State<ViewSessionBanner> {
  Timer? _ticker;
  late Duration _remaining;
  bool _expiredNotified = false;
  bool _exiting = false;

  @override
  void initState() {
    super.initState();
    _remaining = _computeRemaining();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void didUpdateWidget(covariant ViewSessionBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session.expiresAt != widget.session.expiresAt) {
      _expiredNotified = false;
      _remaining = _computeRemaining();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Duration _computeRemaining() =>
      widget.session.expiresAt.difference(DateTime.now());

  void _tick() {
    if (!mounted) return;
    setState(() => _remaining = _computeRemaining());
    if (_remaining <= Duration.zero && !_expiredNotified) {
      _expiredNotified = true;
      widget.onExpired();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = AppBreakpoints.isMobile(context);
    final lowTime = _remaining.inMinutes < 5;
    final countdown = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: lowTime ? AppColors.errorSurface : AppColors.surface,
        borderRadius: AppRadius.pillAll,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppIcon(AppIcons.timer, size: 16),
          const SizedBox(width: 6),
          Text(
            '${AppFormatters.countdown(_remaining)} left',
            style: AppFonts.label.copyWith(
              fontSize: 12,
              color: lowTime ? AppColors.error : AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
    final exit = AppButton(
      label: 'Exit shop view',
      icon: AppIcons.back,
      variant: AppButtonVariant.secondary,
      height: 38,
      isLoading: _exiting,
      onPressed: _exiting
          ? null
          : () {
              setState(() => _exiting = true);
              widget.onExit();
            },
    );

    return Semantics(
      liveRegion: true,
      label:
          'Viewing ${widget.session.shopName} as an administrator. Read-only.',
      child: Container(
        margin: EdgeInsets.fromLTRB(
          AppBreakpoints.horizontalPadding(context),
          AppSpacing.xs,
          AppBreakpoints.horizontalPadding(context),
          AppSpacing.xs,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: AppColors.amberSurface,
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: AppColors.amberBorder),
        ),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isMobile ? 520 : 640),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.mdAll,
                    ),
                    child: const AppIcon(AppIcons.visible, size: 20),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Viewing ${widget.session.shopName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.label,
                        ),
                        Text(
                          'Read-only admin session. Changes are disabled and this session is recorded in the audit log.',
                          style: AppFonts.hint,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                countdown,
                const SizedBox(width: AppSpacing.xs),
                exit,
              ],
            ),
          ],
        ),
      ),
    );
  }
}
