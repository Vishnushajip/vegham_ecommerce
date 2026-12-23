import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_fonts.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/buttons/app_button.dart';
import '../../../core/widgets/icons/app_icon.dart';
import '../../../core/widgets/layouts/app_layout_widgets.dart';
import '../../../core/widgets/motion/app_fade_in.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../widgets/change_password_dialog.dart';

class ForcePasswordChangeView extends ConsumerWidget {
  const ForcePasswordChangeView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider.select((s) => s.user));
    final firstName = (user?.name ?? '').trim().split(RegExp(r'\s+')).first;

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.pageGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: AppFadeIn(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: AppBrandMark(size: 44)),
                      const SizedBox(height: AppSpacing.lg),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: AppRadius.xlAll,
                          boxShadow: AppColors.raisedShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Center(
                              child: AppIconBubble(
                                icon: AppIcons.password,
                                tone: AppTone.mint,
                                size: 64,
                                circle: true,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              firstName.isEmpty
                                  ? 'Set your password'
                                  : 'Welcome, $firstName',
                              textAlign: TextAlign.center,
                              style: AppFonts.title.copyWith(fontSize: 24),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Your account was created with a temporary password. Choose your own password to continue.',
                              textAlign: TextAlign.center,
                              style: AppFonts.note,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            ChangePasswordForm(
                              onCompleted: () {},
                              currentPasswordLabel: 'Temporary password',
                              submitLabel: 'Save and continue',
                              intro: 'Use 10 or more characters with upper and lower case letters, a number and a symbol.',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Center(
                        child: AppButton(
                          label: 'Sign out',
                          icon: AppIcons.signOut,
                          variant: AppButtonVariant.ghost,
                          onPressed: () =>
                              ref.read(authProvider.notifier).logout(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
