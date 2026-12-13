import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../domain/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';

/// Screen 15: Admin — Customer Orders (`Admin — Customer Orders`)
class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final orders = store.allOrders;
    final filtered = orders.where((o) {
      return switch (_filter) {
        'proof_review' => o.status == OrderStatus.proofReview,
        'printing' => o.status == OrderStatus.printing,
        'pickup_ready' => o.status == OrderStatus.pickupReady,
        _ => true,
      };
    }).toList();

    final activeCount =
        orders.where((o) => o.status != OrderStatus.completed).length;
    final proofsDueCount =
        orders.where((o) => o.status == OrderStatus.proofReview).length;

    return Scaffold(
      body: SafeArea(
        child: MobileSafeBody(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              // Studio header
              Row(
                children: [
                  const MmrBrandMark(size: 36),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Admin orders', style: AppTypography.h2),
                        Text('Apokon Print Studio', style: AppTypography.bodySm),
                      ],
                    ),
                  ),
                  AppButton(
                    label: 'Store',
                    tone: AppButtonTone.secondary,
                    leadingIcon: Icons.storefront_outlined,
                    expanded: false,
                    compact: true,
                    onPressed: () {
                      store.toggleStudioAdminMode(false);
                      context.go('/home');
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // KPI metrics row
              Row(
                children: [
                  Expanded(
                    child: _KpiCard(label: 'Active', value: '$activeCount'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _KpiCard(
                      label: 'Proofs due',
                      value: '$proofsDueCount',
                      accentValue: true,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Expanded(
                    child: _KpiCard(label: 'Today', value: '₱4.2k'),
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
                      onTap: () => setState(() => _filter = 'proof_review'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppFilterChip(
                      label: 'Printing',
                      selected: _filter == 'printing',
                      onTap: () => setState(() => _filter = 'printing'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppFilterChip(
                      label: 'Pickup ready',
                      selected: _filter == 'pickup_ready',
                      onTap: () => setState(() => _filter = 'pickup_ready'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              for (final order in filtered) ...[
                _AdminOrderCard(order: order),
                const SizedBox(height: AppSpacing.md),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    this.accentValue = false,
  });

  final String label;
  final String value;
  final bool accentValue;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppTypography.bodySm),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTypography.h2.copyWith(
              color: accentValue ? AppColors.accent : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminOrderCard extends StatelessWidget {
  const _AdminOrderCard({required this.order});
  final PrintOrder order;

  Future<void> _onStatusChanged(
    BuildContext context,
    MmrStore store,
    OrderStatus? nextStatus,
  ) async {
    if (nextStatus == null || nextStatus == order.status) return;
    final confirmed = await showAppConfirmDialog(
      context,
      icon: Icons.sync_alt,
      title: 'Update order status?',
      message:
          'This notifies ${order.customerName} and updates their live order tracker to "${nextStatus.label}".',
      confirmLabel: 'Update status',
      confirmTone: AppButtonTone.accent,
    );
    if (!confirmed || !context.mounted) return;
    await store.updateOrderStatus(order.id, nextStatus);
    if (!context.mounted) return;
    showAppToast(
      context,
      '${order.orderCode} updated to ${nextStatus.label}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final dropdownStatus = switch (order.status) {
      OrderStatus.quoted || OrderStatus.proofReview => OrderStatus.proofReview,
      OrderStatus.printing => OrderStatus.printing,
      OrderStatus.pickupReady || OrderStatus.completed => OrderStatus.pickupReady,
    };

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
                icon: order.serviceType == PrintServiceType.threeDPrinting
                    ? Icons.view_in_ar_outlined
                    : Icons.checkroom_outlined,
                caption: order.orderCode,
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
          const SizedBox(height: AppSpacing.md),
          DropdownButtonFormField<OrderStatus>(
            key: ValueKey('${order.id}_${order.status.apiValue}'),
            initialValue: dropdownStatus,
            decoration: const InputDecoration(
              isDense: true,
              labelText: 'Order stage',
            ),
            items: const [
              DropdownMenuItem(
                value: OrderStatus.proofReview,
                child: Text('Proof review'),
              ),
              DropdownMenuItem(
                value: OrderStatus.printing,
                child: Text('Printing'),
              ),
              DropdownMenuItem(
                value: OrderStatus.pickupReady,
                child: Text('Pickup ready'),
              ),
            ],
            onChanged: (next) => _onStatusChanged(context, store, next),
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
