import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/motion/app_motion_widgets.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_vfx_headers.dart';
import 'auth_adaptive_shell.dart';

/// Screen 01: Sign In Landing (`Sign In — MMR Printing`)
/// Adapts between Stitch full-bleed mobile canvas (`< 860px`) and 2-column
/// split studio showcase (`>= 860px`) on tablet/desktop.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 860) {
          return DesktopAuthSplitLayout(
            eyebrow: 'Apokon Print Studio',
            headline: 'Custom prints made in Tagum',
            subtitle:
                'Upload 3D models or custom tee artwork — preview files, request fast quotes, and track proofs locally.',
            formPanel: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppStatusBadge(
                  label: '3D Printing & Custom Apparel',
                  tone: AppBadgeTone.accent,
                ),
                const SizedBox(height: AppSpacing.md),
                Text('Get started', style: AppTypography.h1),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Sign in to manage quotes, live proofs, and saved STL/PNG designs — or jump right into the catalog.',
                  style: AppTypography.bodyMd,
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton(
                  label: 'Sign in',
                  trailingIcon: Icons.arrow_forward,
                  onPressed: () => context.push('/sign-in'),
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'Continue as Guest',
                  tone: AppButtonTone.secondary,
                  onPressed: () {
                    store.continueAsGuest();
                    context.go('/home');
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'Open Admin Studio',
                  tone: AppButtonTone.tertiary,
                  leadingIcon: Icons.admin_panel_settings_outlined,
                  onPressed: () {
                    store.toggleStudioAdminMode(true);
                    context.go('/admin/orders');
                  },
                ),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.vfxAbyss,
          body: MmrVfxFullBackdrop(
            child: SafeArea(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight -
                        MediaQuery.paddingOf(context).vertical,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top bar: Admin Studio quick link + Apokon, Tagum
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.lg,
                          AppSpacing.md,
                          AppSpacing.lg,
                          AppSpacing.sm,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: () {
                                store.toggleStudioAdminMode(true);
                                context.go('/admin/orders');
                              },
                              style: TextButton.styleFrom(
                                foregroundColor:
                                    AppColors.surface.withValues(alpha: 0.78),
                              ),
                              child: Text(
                                'Admin Studio',
                                style: AppTypography.labelSm.copyWith(
                                  color:
                                      AppColors.surface.withValues(alpha: 0.78),
                                ),
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 14,
                                  color: AppColors.vfxIce,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Apokon, Tagum',
                                  style: AppTypography.labelSm.copyWith(
                                    color: AppColors.vfxIce,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Centered glowing MMR Printing emblem
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                          vertical: AppSpacing.xl,
                        ),
                        child: AppEntrance(
                          index: 0,
                          child: Center(child: MmrGlowingEmblem(size: 164)),
                        ),
                      ),

                      // Lower atmospheric dark-fade headline + inverted CTA buttons
                      Container(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          AppSpacing.xl,
                          AppSpacing.xl,
                          AppSpacing.xxl,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            stops: const [0.0, 0.72, 1.0],
                            colors: [
                              AppColors.vfxAbyss,
                              AppColors.vfxAbyss.withValues(alpha: 0.88),
                              Colors.transparent,
                            ],
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppEntrance(
                              index: 1,
                              child: Text(
                                'Custom prints made in Tagum',
                                style: AppTypography.h1.copyWith(
                                  color: AppColors.surface,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            AppEntrance(
                              index: 2,
                              child: Text(
                                'Upload 3D models or custom tee artwork — preview files, request fast quotes, and track proofs locally.',
                                style: AppTypography.bodyMd.copyWith(
                                  color:
                                      AppColors.surface.withValues(alpha: 0.86),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xl),
                            AppEntrance(
                              index: 3,
                              child: Column(
                                children: [
                                  AppButton(
                                    label: 'Sign in',
                                    tone: AppButtonTone.secondary,
                                    trailingIcon: Icons.arrow_forward,
                                    onPressed: () => context.push('/sign-in'),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  SizedBox(
                                    width: double.infinity,
                                    child: TextButton(
                                      onPressed: () {
                                        store.continueAsGuest();
                                        context.go('/home');
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.surface,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: AppSpacing.md,
                                        ),
                                      ),
                                      child: Text(
                                        'Continue as Guest',
                                        style: AppTypography.labelMd.copyWith(
                                          color: AppColors.surface,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
