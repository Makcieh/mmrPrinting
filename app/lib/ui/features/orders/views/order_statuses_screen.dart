import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../domain/models/models.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/motion/app_motion_widgets.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';
import '../../../core/widgets/app_vfx_headers.dart';
import '../../../core/widgets/payment_pickup_sheets.dart';

/// Screen 05: Order Statuses (`Order Statuses — MMR Printing`)
class OrderStatusesScreen extends StatefulWidget {
  const OrderStatusesScreen({super.key});

  @override
  State<OrderStatusesScreen> createState() => _OrderStatusesScreenState();
}

class _OrderStatusesScreenState extends State<OrderStatusesScreen> {
  String _selectedFilter = 'all';

  List<PrintOrder> _applyFilter(List<PrintOrder> orders) {
    return switch (_selectedFilter) {
      'in_progress' => orders
          .where(
            (o) =>
                o.status == OrderStatus.quoted ||
                o.status == OrderStatus.proofReview ||
                o.status == OrderStatus.printing,
          )
          .toList(),
      'pickup_ready' =>
        orders.where((o) => o.status == OrderStatus.pickupReady).toList(),
      'completed' =>
        orders.where((o) => o.status == OrderStatus.completed).toList(),
      _ => orders,
    };
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final orders = store.customerOrders;
    final filtered = _applyFilter(orders);

    return Scaffold(
      body: MobileSafeBody(
        child: Column(
          children: [
            // Sticky Atmospheric VFX Header
            MmrVfxHeader(
              child: AdaptivePageContainer(
                child: Row(
                  children: [
                    if (AppBreakpoints.isCompact(context)) ...[
                      MmrGlassIconButton(
                        icon: Icons.arrow_back,
                        tooltip: 'Home',
                        onPressed: () => context.go('/home'),
                      ),
                      const SizedBox(width: AppSpacing.md),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your orders',
                            style: AppTypography.h3.copyWith(
                              color: AppColors.onDark,
                            ),
                          ),
                          Text(
                            'Track proofs, printing & pickup',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.vfxIce,
                            ),
                          ),
                        ],
                      ),
                    ),
                    MmrHeaderActionPill(
                      label: 'Chat',
                      icon: Icons.chat_bubble,
                      accent: true,
                      onPressed: () async {
                        final allowed = await requireCustomerAccount(
                          context,
                          actionTitle: 'Sign up to chat with studio',
                          actionMessage:
                              'Create a free MMR Printing account to message Apokon Studio about your orders.',
                        );
                        if (!allowed || !context.mounted) return;
                        final first = orders.firstOrNull;
                        if (first == null) {
                          showAppToast(
                            context,
                            'Place an order or quote request to open an order chat.',
                          );
                          context.go('/print');
                          return;
                        }
                        context.push('/chat/${first.id}');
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

              // Filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    AppFilterChip(
                      label: 'All (${orders.length})',
                      selected: _selectedFilter == 'all',
                      onTap: () => setState(() => _selectedFilter = 'all'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppFilterChip(
                      label: 'In progress',
                      selected: _selectedFilter == 'in_progress',
                      onTap: () =>
                          setState(() => _selectedFilter = 'in_progress'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppFilterChip(
                      label: 'Pickup ready',
                      selected: _selectedFilter == 'pickup_ready',
                      onTap: () =>
                          setState(() => _selectedFilter = 'pickup_ready'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppFilterChip(
                      label: 'Completed',
                      selected: _selectedFilter == 'completed',
                      onTap: () =>
                          setState(() => _selectedFilter = 'completed'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              if (store.isGuest)
                AppCard(
                  child: Column(
                    children: [
                      Icon(
                        Icons.person_add_alt_1_outlined,
                        size: 36,
                        color: AppColors.accent,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Sign up to place & track orders',
                        style: AppTypography.h3,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'You are browsing as Guest. Create a free account to submit print quotes, review live proofs, and get your Apokon pickup pass.',
                        style: AppTypography.bodySm,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'Create free account',
                              tone: AppButtonTone.accent,
                              trailingIcon: Icons.arrow_forward,
                              onPressed: () => context.push('/sign-up'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppButton(
                              label: 'Sign in',
                              tone: AppButtonTone.secondary,
                              onPressed: () => context.push('/sign-in'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else if (filtered.isEmpty)
                AppCard(
                  child: Column(
                    children: [
                      Icon(
                        Icons.inventory_2_outlined,
                        size: 32,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text('No orders in this filter', style: AppTypography.h3),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Start a new custom print or browse ready-made designs.',
                        style: AppTypography.bodySm,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                AdaptiveResponsiveRows(
                  twoColumnMinWidth: 680,
                  spacing: AppSpacing.md,
                  children: [
                    for (var i = 0; i < filtered.length; i++)
                      AppEntrance(
                        index: i,
                        child: _OrderStatusCard(order: filtered[i]),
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
      ),
    );
  }
}

class _OrderStatusCard extends StatelessWidget {
  const _OrderStatusCard({required this.order});
  final PrintOrder order;

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppMediaSlot(
                icon: order.serviceType.is3dFamily
                    ? Icons.view_in_ar_outlined
                    : Icons.checkroom_outlined,
                caption: order.title,
                width: 56,
                height: 56,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs + 2,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(order.title, style: AppTypography.h3),
                        if (order.isDesignPolish)
                          const AppStatusBadge(
                            label: '3D Polish',
                            tone: AppBadgeTone.accent,
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${order.orderCode} · ${order.specSummary} · ₱${order.pricePhp}',
                      style: AppTypography.bodySm,
                    ),
                  ],
                ),
              ),
              AppStatusBadge.fromOrderStatus(order.status),
            ],
          ),
          if (order.status != OrderStatus.completed) ...[
            const SizedBox(height: AppSpacing.md),
            AppOrderTrackerBar(status: order.status),
          ],
          if (order.etaOrNote.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    order.etaOrNote,
                    style: AppTypography.bodySm.copyWith(
                      color: order.status == OrderStatus.pickupReady
                          ? AppColors.success
                          : AppColors.secondary,
                      fontWeight: order.status == OrderStatus.pickupReady
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
                if (order.status == OrderStatus.pickupReady)
                  AppStatusBadge(
                    label: 'Code ${order.pickupCode}',
                    tone: AppBadgeTone.success,
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          _buildActionRow(context, store),
        ],
      ),
    );
  }

  Widget _buildActionRow(BuildContext context, MmrStore store) {
    switch (order.status) {
      case OrderStatus.proofReview:
        return Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Review proof',
                leadingIcon: Icons.fact_check_outlined,
                compact: true,
                onPressed: () => context.push('/chat/${order.id}'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppButton(
                label: order.isDesignPolish ? 'Inspect 3D' : 'View proof',
                tone: AppButtonTone.secondary,
                leadingIcon: Icons.visibility_outlined,
                compact: true,
                onPressed: () {
                  final route = order.serviceType.is3dFamily
                      ? '/orders/${order.id}/preview-3d'
                      : '/orders/${order.id}/preview-tee';
                  context.push(route);
                },
              ),
            ),
          ],
        );
      case OrderStatus.quoted:
      case OrderStatus.printing:
        return AppButton(
          label: 'Message studio',
          tone: AppButtonTone.secondary,
          leadingIcon: Icons.chat_bubble_outline,
          compact: true,
          onPressed: () => context.push('/chat/${order.id}'),
        );
      case OrderStatus.pickupReady:
        return Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Pickup pass',
                tone: AppButtonTone.accent,
                leadingIcon: Icons.qr_code_2,
                compact: true,
                onPressed: () => showPickupPassSheet(context, order: order),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppButton(
                label: 'Chat studio',
                tone: AppButtonTone.secondary,
                leadingIcon: Icons.chat_bubble_outline,
                compact: true,
                onPressed: () => context.push('/chat/${order.id}'),
              ),
            ),
          ],
        );
      case OrderStatus.completed:
        return AppButton(
          label: 'Reorder',
          tone: AppButtonTone.secondary,
          leadingIcon: Icons.refresh,
          compact: true,
          onPressed: () async {
            final confirmed = await showAppConfirmDialog(
              context,
              icon: Icons.refresh,
              title: 'Confirm reorder?',
              message:
                  'Reorder ${order.title} (${order.specSummary} · Qty ${order.quantity} · ₱${order.pricePhp})? You will be taken straight to the preview screen to check your design.',
              confirmLabel: 'Confirm reorder',
              confirmTone: AppButtonTone.accent,
            );
            if (!confirmed || !context.mounted) return;
            final newOrder = await store.reorderExisting(order);
            if (!context.mounted) return;
            showAppToast(
              context,
              'Reorder ${newOrder.orderCode} created — opening preview.',
            );
            final previewRoute = newOrder.serviceType.is3dFamily
                ? '/orders/${newOrder.id}/preview-3d'
                : '/orders/${newOrder.id}/preview-tee';
            context.push(previewRoute);
          },
        );
    }
  }
}
