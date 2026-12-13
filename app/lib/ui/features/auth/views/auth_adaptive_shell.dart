import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_vfx_headers.dart';

/// Shared 2-column desktop split showcase for Auth screens (`>= 860px`).
/// Left: Full-height atmospheric VFX studio panel with glowing MMR logo and
/// product showcase. Right: Clean elevated form card on `#F8FAFC`.
class DesktopAuthSplitLayout extends StatelessWidget {
  const DesktopAuthSplitLayout({
    super.key,
    required this.eyebrow,
    required this.headline,
    required this.subtitle,
    required this.formPanel,
    this.topLeftAction,
  });

  final String eyebrow;
  final String headline;
  final String subtitle;
  final Widget formPanel;
  final Widget? topLeftAction;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.neutralBg,
      body: Row(
        children: [
          // Left atmospheric VFX studio showcase
          Expanded(
            flex: 5,
            child: MmrVfxFullBackdrop(
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (topLeftAction != null)
                            topLeftAction!
                          else
                            Row(
                              children: [
                                const MmrBrandMark(size: 38, onDark: true),
                                const SizedBox(width: AppSpacing.sm + 2),
                                Text(
                                  'MMR Printing',
                                  style: AppTypography.h3.copyWith(
                                    color: AppColors.surface,
                                  ),
                                ),
                              ],
                            ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 15,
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
                      const Spacer(),
                      const Center(child: MmrGlowingEmblem(size: 156)),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        eyebrow.toUpperCase(),
                        style: AppTypography.labelSm.copyWith(
                          color: AppColors.vfxIce,
                          letterSpacing: 0.9,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        headline,
                        style: AppTypography.h1.copyWith(
                          color: AppColors.surface,
                          fontSize: 34,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        subtitle,
                        style: AppTypography.bodyLg.copyWith(
                          color: AppColors.surface.withValues(alpha: 0.84),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      const Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          _ShowcasePill(
                            icon: Icons.view_in_ar_outlined,
                            label: '3D Models · STL & 3MF',
                          ),
                          _ShowcasePill(
                            icon: Icons.checkroom_outlined,
                            label: 'Custom Tees · DTF',
                          ),
                          _ShowcasePill(
                            icon: Icons.verified_outlined,
                            label: 'Local Proof & Pickup',
                          ),
                        ],
                      ),
                      const Spacer(),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Right elevated white form workspace
          Expanded(
            flex: 4,
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.xxl),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: AppRadius.brLg,
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppShadows.cardHover,
                      ),
                      child: formPanel,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShowcasePill extends StatelessWidget {
  const _ShowcasePill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.1),
        borderRadius: AppRadius.brFull,
        border: Border.all(color: AppColors.surface.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.vfxIce),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTypography.labelSm.copyWith(
              color: AppColors.surface,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
