import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/models.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_vfx_headers.dart';

/// Shared Stitch atmospheric VFX header + sequentially gated stage switcher
/// (`Proof | Printing | Pickup`). Admin cannot jump to Printing until Proof
/// Review is completed, and cannot jump to Pickup until Printing is completed.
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
    final printingUnlocked =
        order.status.stageIndex >= OrderStatus.printing.stageIndex;
    final pickupUnlocked =
        order.status.stageIndex >= OrderStatus.pickupReady.stageIndex;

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
                          color: AppColors.onDark,
                        ),
                      ),
                      Text(
                        '${order.orderCode} · ${order.customerName} · ${order.serviceType.label}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(
                          color: AppColors.vfxIce,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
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
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(bottom: BorderSide(color: AppColors.border)),
          ),
          child: AdaptivePageContainer(
            child: Row(
              children: [
                Expanded(
                  child: AppFilterChip(
                    label: '1. Proof',
                    icon: printingUnlocked
                        ? Icons.check_circle_outline
                        : Icons.fact_check_outlined,
                    selected: activeTab == 'proof',
                    onTap: () =>
                        context.go('/admin/orders/${order.id}/proof'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Opacity(
                    opacity: printingUnlocked ? 1.0 : 0.55,
                    child: AppFilterChip(
                      label: '2. Printing',
                      icon: !printingUnlocked
                          ? Icons.lock_outline
                          : (pickupUnlocked
                              ? Icons.check_circle_outline
                              : Icons.print_outlined),
                      selected: activeTab == 'printing',
                      onTap: () {
                        if (!printingUnlocked) {
                          showAppToast(
                            context,
                            'Finish & approve Stage 1 (Proof Review) before moving to Printing.',
                          );
                          return;
                        }
                        context.go('/admin/orders/${order.id}/printing');
                      },
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Opacity(
                    opacity: pickupUnlocked ? 1.0 : 0.55,
                    child: AppFilterChip(
                      label: '3. Pickup',
                      icon: !pickupUnlocked
                          ? Icons.lock_outline
                          : Icons.inventory_2_outlined,
                      selected: activeTab == 'pickup',
                      onTap: () {
                        if (!pickupUnlocked) {
                          showAppToast(
                            context,
                            'Finish Stage 2 (Mark ready for pickup) before opening Counter Release.',
                          );
                          return;
                        }
                        context.go('/admin/orders/${order.id}/pickup');
                      },
                    ),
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
