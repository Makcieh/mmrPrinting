import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../domain/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';

/// Shared header + stage switcher (`Proof | Printing | Pickup`) used across
/// Admin Proof Review, Printing Queue, and Pickup & Release screens.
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
        Row(
          children: [
            AppIconButton(
              icon: Icons.arrow_back,
              tooltip: 'Admin orders',
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/admin/orders'),
            ),
            const SizedBox(width: AppSpacing.md),
            const MmrBrandMark(size: 34),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTypography.h2),
                  Text(
                    '${order.orderCode} · ${order.customerName}',
                    style: AppTypography.bodySm,
                  ),
                ],
              ),
            ),
            AppStatusBadge(label: stageLabel, tone: AppBadgeTone.accent),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: AppFilterChip(
                label: 'Proof',
                icon: Icons.fact_check_outlined,
                selected: activeTab == 'proof',
                onTap: () => context.go('/admin/orders/${order.id}/proof'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppFilterChip(
                label: 'Printing',
                icon: Icons.print_outlined,
                selected: activeTab == 'printing',
                onTap: () => context.go('/admin/orders/${order.id}/printing'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppFilterChip(
                label: 'Pickup',
                icon: Icons.inventory_2_outlined,
                selected: activeTab == 'pickup',
                onTap: () => context.go('/admin/orders/${order.id}/pickup'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
