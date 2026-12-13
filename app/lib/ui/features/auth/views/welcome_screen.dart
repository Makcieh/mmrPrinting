import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_inputs.dart';

/// Screen 01: Sign In Landing (`Sign In — MMR Printing`)
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);

    return Scaffold(
      body: SafeArea(
        child: MobileSafeBody(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - AppSpacing.xl * 2)
                        .clamp(0, double.infinity),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header location pill
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const AppStatusBadge(
                            label: 'Apokon, Tagum',
                            icon: Icons.location_on_outlined,
                          ),
                          TextButton(
                            onPressed: () {
                              store.toggleStudioAdminMode(true);
                              context.go('/admin/orders');
                            },
                            child: Text(
                              'Admin Studio',
                              style: AppTypography.labelSm.copyWith(
                                color: AppColors.accent,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      // Hero brand & showcase card
                      // PHASE 2 (Claude Opus 5.5): Elevate hero surface with atmospheric VFX tokens
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppCard(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const MmrBrandMark(size: 44),
                                    const SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'MMR Printing',
                                            style: AppTypography.h3,
                                          ),
                                          Text(
                                            'Local 3D & Apparel Print Studio',
                                            style: AppTypography.bodySm,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xl),
                                const Row(
                                  children: [
                                    Expanded(
                                      child: AppMediaSlot(
                                        icon: Icons.view_in_ar_outlined,
                                        caption: '3D Models · STL / 3MF',
                                        height: 96,
                                      ),
                                    ),
                                    SizedBox(width: AppSpacing.md),
                                    Expanded(
                                      child: AppMediaSlot(
                                        icon: Icons.checkroom_outlined,
                                        caption: 'Custom Tees · DTF',
                                        height: 96,
                                        tintColor: AppColors.borderSubtle,
                                        iconColor: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          Text(
                            'Custom prints made in Tagum',
                            style: AppTypography.h1,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Upload 3D models or custom tee artwork — preview files, request fast quotes, and track proofs locally.',
                            style: AppTypography.bodyLg.copyWith(
                              color: AppColors.secondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Column(
                        children: [
                          AppButton(
                            label: 'Sign in',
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
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
