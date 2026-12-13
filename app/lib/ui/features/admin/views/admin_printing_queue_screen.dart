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

/// Screen 19: Admin — Printing Queue (`Admin — Printing Queue`)
class AdminPrintingQueueScreen extends StatefulWidget {
  const AdminPrintingQueueScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<AdminPrintingQueueScreen> createState() =>
      _AdminPrintingQueueScreenState();
}

class _AdminPrintingQueueScreenState extends State<AdminPrintingQueueScreen> {
  bool _movedToPickupBanner = false;

  static const _stations = [
    'Bambu Lab P1S · Bay 02',
    'Prusa MK4 · Bay 01',
    'DTF Heat Press · Station A',
  ];

  static const _substages = ['Slicing', 'Printing', 'Cooling / QC'];

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final order = store.getOrderById(widget.orderId) ?? store.allOrders.first;
    final qcLabels = [
      'Supports removed & edges clean',
      'Dimensions & port cutouts verified',
      'Bagged & tagged ${order.orderCode}',
    ];

    return Scaffold(
      body: SafeArea(
        child: MobileSafeBody(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              AdminStageHeader(
                title: 'Printing queue',
                order: order,
                stageLabel: 'Stage 3/4',
                activeTab: 'printing',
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
                    const SizedBox(height: AppSpacing.lg),

                    AppLabeledField(
                      label: 'Assigned station',
                      child: DropdownButtonFormField<String>(
                        key: ValueKey(order.assignedStation),
                        initialValue: _stations.contains(order.assignedStation)
                            ? order.assignedStation
                            : _stations.first,
                        items: [
                          for (final s in _stations)
                            DropdownMenuItem(value: s, child: Text(s)),
                        ],
                        onChanged: (station) {
                          if (station != null) {
                            store.updatePrintingQueueState(
                              order.id,
                              assignedStation: station,
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            order.layerProgressLabel,
                            style: AppTypography.labelMd.copyWith(fontSize: 13),
                          ),
                        ),
                        Text(
                          '${order.printProgressPct}%',
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ClipRRect(
                      borderRadius: AppRadius.brFull,
                      child: LinearProgressIndicator(
                        value: order.printProgressPct / 100,
                        minHeight: 8,
                        backgroundColor: AppColors.borderSubtle,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    Row(
                      children: [
                        for (final sub in _substages) ...[
                          Expanded(
                            child: AppFilterChip(
                              label: sub,
                              selected: order.printSubstage == sub,
                              onTap: () => store.updatePrintingQueueState(
                                order.id,
                                printSubstage: sub,
                              ),
                            ),
                          ),
                          if (sub != _substages.last)
                            const SizedBox(width: AppSpacing.xs + 2),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Quality check before pickup', style: AppTypography.h3),
                    const SizedBox(height: AppSpacing.sm),
                    for (var i = 0; i < qcLabels.length; i++)
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        value: i < order.qcChecks.length
                            ? order.qcChecks[i]
                            : false,
                        title: Text(qcLabels[i], style: AppTypography.bodyMd),
                        onChanged: (checked) {
                          final updated = List<bool>.from(order.qcChecks);
                          updated[i] = checked ?? false;
                          store.updatePrintingQueueState(
                            order.id,
                            qcChecks: updated,
                          );
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              if (_movedToPickupBanner) ...[
                AppInlineAlertBanner(
                  message: 'Moved to Pickup ready.',
                  actionLabel: 'Open Pickup',
                  onAction: () =>
                      context.go('/admin/orders/${order.id}/pickup'),
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              AppButton(
                label: 'Mark ready for pickup',
                tone: AppButtonTone.accent,
                leadingIcon: Icons.inventory_2_outlined,
                onPressed: () async {
                  await store.updateOrderStatus(
                    order.id,
                    OrderStatus.pickupReady,
                  );
                  if (!mounted) return;
                  setState(() => _movedToPickupBanner = true);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
