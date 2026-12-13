import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../domain/models/models.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/motion/app_motion_widgets.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_inputs.dart';
import '../../../core/widgets/app_vfx_headers.dart';
import 'admin_studio_settings_sheet.dart';

/// Screen 15: Admin — Customer Orders (`Admin — Customer Orders`)
/// Clean order queue with KPI counters, filters, and direct stage links
/// (no manual "Order stage" dropdown — orders progress cleanly through gated stages).
class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  String _filter = 'all';

  String _formatPesoShort(int amount) {
    if (amount >= 1000) {
      return '₱${(amount / 1000).toStringAsFixed(1)}k';
    }
    return '₱$amount';
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final hasSideNav = AppBreakpoints.isMediumOrWider(context);
    final isWide = MediaQuery.sizeOf(context).width >= 820;
    final orders = store.allOrders;
    final filtered = orders.where((o) {
      return switch (_filter) {
        'proof_review' =>
          o.status == OrderStatus.proofReview || o.status == OrderStatus.quoted,
        'printing' => o.status == OrderStatus.printing,
        'pickup_ready' => o.status == OrderStatus.pickupReady,
        'completed' => o.status == OrderStatus.completed,
        _ => true,
      };
    }).toList();

    final activeCount =
        orders.where((o) => o.status != OrderStatus.completed).length;
    final proofsDueCount = orders
        .where(
          (o) =>
              o.status == OrderStatus.proofReview ||
              o.status == OrderStatus.quoted,
        )
        .length;
    final pickupReadyCount =
        orders.where((o) => o.status == OrderStatus.pickupReady).length;
    final totalSales = orders.fold<int>(0, (sum, o) => sum + o.pricePhp);

    return Scaffold(
      body: Column(
        children: [
          // Sticky Atmospheric Admin Header
          MmrVfxHeader(
            child: AdaptivePageContainer(
              child: Row(
                children: [
                  if (!hasSideNav) ...[
                    const MmrBrandMark(size: 36, onDark: true),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Admin orders',
                          style: AppTypography.h3.copyWith(
                            color: AppColors.onDark,
                          ),
                        ),
                        Text(
                          'Apokon Print Studio',
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.vfxIce,
                          ),
                        ),
                      ],
                    ),
                  ),
                  MmrGlassIconButton(
                    icon: store.isDarkMode
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                    tooltip:
                        store.isDarkMode ? 'Switch to Light Mode' : 'Switch to Dark Mode',
                    onPressed: store.toggleThemeMode,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  MmrGlassIconButton(
                    icon: Icons.tune_outlined,
                    tooltip: 'Studio settings',
                    onPressed: () => showAdminStudioSettingsSheet(context),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  MmrHeaderActionPill(
                    label: 'Sign out',
                    icon: Icons.logout,
                    onPressed: () {
                      store.signOut();
                      context.go('/welcome');
                    },
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => store.syncWithBackend(),
              child: ListView(
                padding: AppBreakpoints.pagePadding(context),
                children: [
                  AdaptivePageContainer(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // KPI metrics row with smooth count-up animations
                        Row(
                          children: [
                            Expanded(
                              child: _KpiCard(
                                label: 'Active',
                                numericValue: activeCount,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: _KpiCard(
                                label: 'Proofs due',
                                numericValue: proofsDueCount,
                                accentValue: true,
                              ),
                            ),
                            if (isWide) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: _KpiCard(
                                  label: 'Pickup ready',
                                  numericValue: pickupReadyCount,
                                ),
                              ),
                            ],
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: _KpiCard(
                                label: 'Total sales',
                                value: _formatPesoShort(totalSales),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        // Filter chips
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              AppFilterChip(
                                label: 'All orders',
                                selected: _filter == 'all',
                                onTap: () => setState(() => _filter = 'all'),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              AppFilterChip(
                                label: 'Proof review',
                                selected: _filter == 'proof_review',
                                onTap: () =>
                                    setState(() => _filter = 'proof_review'),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              AppFilterChip(
                                label: 'Printing',
                                selected: _filter == 'printing',
                                onTap: () =>
                                    setState(() => _filter = 'printing'),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              AppFilterChip(
                                label: 'Pickup ready',
                                selected: _filter == 'pickup_ready',
                                onTap: () =>
                                    setState(() => _filter = 'pickup_ready'),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              AppFilterChip(
                                label: 'Completed',
                                selected: _filter == 'completed',
                                onTap: () =>
                                    setState(() => _filter = 'completed'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        if (filtered.isEmpty)
                          AppCard(
                            child: Column(
                              children: [
                                Icon(
                                  Icons.inbox_outlined,
                                  size: 32,
                                  color: AppColors.secondary,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text('No orders in this filter', style: AppTypography.h3),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'New customer quotes and shop orders will sync here automatically.',
                                  style: AppTypography.bodySm,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        else
                          AdaptiveResponsiveRows(
                            twoColumnMinWidth: 700,
                            children: [
                              for (var i = 0; i < filtered.length; i++)
                                AppEntrance(
                                  index: i,
                                  child: _AdminOrderCard(order: filtered[i]),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    this.value,
    this.numericValue,
    this.accentValue = false,
  });

  final String label;
  final String? value;
  final int? numericValue;
  final bool accentValue;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.h2.copyWith(
      color: accentValue ? AppColors.accent : AppColors.primary,
      fontFeatures: AppTypography.tabular,
    );
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.bodySm),
          const SizedBox(height: 4),
          if (numericValue != null)
            AnimatedCount(value: numericValue!, style: style)
          else
            Text(value ?? '', style: style),
        ],
      ),
    );
  }
}

class _AdminOrderCard extends StatelessWidget {
  const _AdminOrderCard({required this.order});
  final PrintOrder order;

  @override
  Widget build(BuildContext context) {
    final (stageLabel, stageIcon, stageRoute) = switch (order.status) {
      OrderStatus.quoted || OrderStatus.proofReview => (
          'Open proof review',
          Icons.fact_check_outlined,
          '/admin/orders/${order.id}/proof',
        ),
      OrderStatus.printing => (
          'Open print queue',
          Icons.print_outlined,
          '/admin/orders/${order.id}/printing',
        ),
      OrderStatus.pickupReady || OrderStatus.completed => (
          'Open pickup release',
          Icons.inventory_2_outlined,
          '/admin/orders/${order.id}/pickup',
        ),
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppMediaSlot(
                icon: order.serviceType.is3dFamily
                    ? Icons.view_in_ar_outlined
                    : Icons.checkroom_outlined,
                caption: order.title,
                width: 52,
                height: 52,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(order.customerName, style: AppTypography.h3),
                        AppStatusBadge(label: order.customerBadge),
                        AppStatusBadge(
                          label: order.serviceType.label,
                          tone: order.serviceType.is3dFamily
                              ? AppBadgeTone.accent
                              : AppBadgeTone.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.orderCode} · ${order.title} · ₱${order.pricePhp}',
                      style: AppTypography.bodySm,
                    ),
                  ],
                ),
              ),
              AppStatusBadge.fromOrderStatus(order.status),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppOrderTrackerBar(status: order.status),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  order.specSummary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySm,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppStatusBadge(
                label: order.paymentStatus,
                tone: order.isPaid ? AppBadgeTone.success : AppBadgeTone.warning,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Message',
                  tone: AppButtonTone.secondary,
                  leadingIcon: Icons.chat_bubble_outline,
                  compact: true,
                  onPressed: () => context.push('/chat/${order.id}'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 2,
                child: AppButton(
                  label: stageLabel,
                  leadingIcon: stageIcon,
                  compact: true,
                  onPressed: () => context.push(stageRoute),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
