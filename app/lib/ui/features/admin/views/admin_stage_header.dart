import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/models.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_vfx_headers.dart';

/// Shared Stitch atmospheric VFX header + stage switcher (`Proof | Printing | Pickup`)
/// used across Admin Proof Review, Printing Queue, and Pickup & Release screens.
class AdminStageHeader extends StatelessWidget {
  const AdminStageHeader({
    super.key,
    required this.title,
    required this.order,
    required this.stageLabel,
    required this.activeTab,
  });

  final String title;
  final PrintOrder order;
  final String stageLabel;
  final String activeTab; // 'proof' | 'printing' | 'pickup'

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MmrVfxHeader(
          child: AdaptivePageContainer(
            child: Row(
              children: [
                MmrGlassIconButton(
                  icon: Icons.arrow_back,
                  tooltip: 'Admin orders',
                  onPressed: () => context.canPop()
                      ? context.pop()
                      : context.go('/admin/orders'),
                ),
                const SizedBox(width: AppSpacing.md),
                const MmrBrandMark(size: 34, onDark: true),
                const SizedBox(width: AppSpacing.sm + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.h3.copyWith(
                          color: AppColors.surface,
                        ),
                      ),
                      Text(
                        '${order.orderCode} · ${order.customerName}',
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.vfxIce,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.vfxIce.withValues(alpha: 0.16),
                    borderRadius: AppRadius.brFull,
                    border: Border.all(
                      color: AppColors.vfxIce.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    stageLabel,
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.vfxIce,
                      fontSize: 11,
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm + 2,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: AdaptivePageContainer(
            child: Row(
              children: [
                Expanded(
                  child: AppFilterChip(
                    label: 'Proof',
                    icon: Icons.fact_check_outlined,
                    selected: activeTab == 'proof',
                    onTap: () =>
                        context.go('/admin/orders/${order.id}/proof'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppFilterChip(
                    label: 'Printing',
                    icon: Icons.print_outlined,
                    selected: activeTab == 'printing',
                    onTap: () =>
                        context.go('/admin/orders/${order.id}/printing'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppFilterChip(
                    label: 'Pickup',
                    icon: Icons.inventory_2_outlined,
                    selected: activeTab == 'pickup',
                    onTap: () =>
                        context.go('/admin/orders/${order.id}/pickup'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
