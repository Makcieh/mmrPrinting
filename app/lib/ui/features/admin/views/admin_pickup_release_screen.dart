import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../domain/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';
import 'admin_stage_header.dart';

/// Screen 20: Admin — Pickup & Release (`Admin — Pickup & Release`)
class AdminPickupReleaseScreen extends StatefulWidget {
  const AdminPickupReleaseScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<AdminPickupReleaseScreen> createState() =>
      _AdminPickupReleaseScreenState();
}

class _AdminPickupReleaseScreenState extends State<AdminPickupReleaseScreen> {
  bool _releasedBanner = false;

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final order = store.getOrderById(widget.orderId) ?? store.allOrders.first;
    final isCompleted = order.status == OrderStatus.completed;

    return Scaffold(
      body: SafeArea(
        child: MobileSafeBody(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              AdminStageHeader(
                title: 'Pickup & release',
                order: order,
                stageLabel: 'Stage 4/4',
                activeTab: 'pickup',
              ),
              const SizedBox(height: AppSpacing.lg),

              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppMediaSlot(
                          icon: order.serviceType ==
                                  PrintServiceType.threeDPrinting
                              ? Icons.view_in_ar_outlined
                              : Icons.checkroom_outlined,
                          caption: order.orderCode,
                          width: 56,
                          height: 56,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(order.title, style: AppTypography.h3),
                              Text(
                                '${order.specSummary} · ₱${order.pricePhp}',
                                style: AppTypography.bodySm,
                              ),
                            ],
                          ),
                        ),
                        AppStatusBadge.fromOrderStatus(order.status),
                      ],
                    ),
                    const Divider(height: AppSpacing.xl),
                    Row(
                      children: [
                        Expanded(
                          child: _MetaTile(
                            label: 'Shelf',
                            value: order.shelfLocation,
                          ),
                        ),
                        Expanded(
                          child: _MetaTile(
                            label: 'Payment',
                            value: order.paymentStatus,
                          ),
                        ),
                        Expanded(
                          child: _MetaTile(
                            label: 'Pickup code',
                            value: order.pickupCode,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: 'Notify customer ready for pickup',
                      tone: AppButtonTone.secondary,
                      leadingIcon: Icons.notifications_active_outlined,
                      onPressed: () async {
                        await store.sendMessage(
                          order.id,
                          'Your order ${order.orderCode} is ready for pickup at Apokon Studio (${order.shelfLocation}). Show pickup code ${order.pickupCode}.',
                          asStudio: true,
                        );
                        if (!context.mounted) return;
                        showAppToast(
                          context,
                          'Pickup notification sent to ${order.customerName}.',
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Counter release', style: AppTypography.h3),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Apokon Studio · Today, 9:00 AM – 6:00 PM. Confirm customer ID or pickup code before handing over the bag.',
                      style: AppTypography.bodyMd,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              if (_releasedBanner || isCompleted) ...[
                AppInlineAlertBanner(
                  message: 'Order ${order.orderCode} released & completed.',
                  actionLabel: 'All orders',
                  onAction: () => context.go('/admin/orders'),
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              AppButton(
                label: isCompleted
                    ? 'Order picked up'
                    : 'Confirm order picked up',
                tone: AppButtonTone.accent,
                leadingIcon: Icons.verified_outlined,
                onPressed: isCompleted
                    ? null
                    : () async {
                        final confirmed = await showAppConfirmDialog(
                          context,
                          icon: Icons.verified_outlined,
                          title: 'Confirm counter release?',
                          message:
                              'Mark ${order.orderCode} (${order.customerName}) as picked up and completed?',
                          confirmLabel: 'Confirm release',
                          confirmTone: AppButtonTone.accent,
                        );
                        if (!confirmed || !mounted) return;
                        await store.updateOrderStatus(
                          order.id,
                          OrderStatus.completed,
                        );
                        if (!mounted) return;
                        setState(() => _releasedBanner = true);
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaTile extends StatelessWidget {
  const _MetaTile({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.bodySm),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.labelMd.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
