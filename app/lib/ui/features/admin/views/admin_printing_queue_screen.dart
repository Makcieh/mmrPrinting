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
import 'admin_stage_header.dart';

/// Screen 19: Admin — Printing Queue (`Admin — Printing Queue`)
/// Strictly focused per service type (3D printers vs T-shirt heat-press stations).
/// Enforces QC checklist completion + confirmation dialog, and disables/greys out
/// the "Mark ready for pickup" button once tapped / marked ready.
class AdminPrintingQueueScreen extends StatefulWidget {
  const AdminPrintingQueueScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<AdminPrintingQueueScreen> createState() =>
      _AdminPrintingQueueScreenState();
}

class _AdminPrintingQueueScreenState extends State<AdminPrintingQueueScreen> {
  bool _markingReady = false;
  bool _movedToPickupBanner = false;

  static const _stations3d = [
    'Bambu Lab P1S · Bay 02',
    'Prusa MK4 · Bay 01',
    'Resin SLA · Bay 03',
  ];

  static const _stationsTee = [
    'DTF Heat Press · Station A',
    'Screen Print Carousel · Bay B',
    'Vinyl Cutter & Press · Station C',
  ];

  static const _substages3d = ['Slicing', 'Printing', 'Cooling / QC'];
  static const _substagesTee = ['Pre-Press', 'Pressing', 'Curing / QC'];

  Future<void> _confirmMarkReadyForPickup(
    BuildContext context,
    MmrStore store,
    PrintOrder order,
  ) async {
    final confirmed = await showAppConfirmDialog(
      context,
      icon: Icons.inventory_2_outlined,
      title: 'Mark ready for pickup?',
      message:
          'Confirm all quality checks are done for ${order.orderCode} (${order.title}) and move to Stage 3: Counter Pickup & Release?',
      confirmLabel: 'Mark ready',
      confirmTone: AppButtonTone.accent,
    );
    if (!confirmed || !context.mounted) return;

    setState(() => _markingReady = true);
    try {
      await store.updateOrderStatus(
        order.id,
        OrderStatus.pickupReady,
      );
      if (!context.mounted) return;
      setState(() => _movedToPickupBanner = true);
      showAppToast(
        context,
        '${order.orderCode} marked ready for pickup! Stage 3 unlocked.',
      );
    } finally {
      if (mounted) setState(() => _markingReady = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final order =
        store.getOrderById(widget.orderId) ?? store.allOrders.firstOrNull;
    if (order == null) {
      return Scaffold(
        body: Center(
          child: AppButton(
            label: 'Back to Admin orders',
            expanded: false,
            onPressed: () => context.go('/admin/orders'),
          ),
        ),
      );
    }

    final is3d = order.serviceType.is3dFamily;
    final stations = is3d ? _stations3d : _stationsTee;
    final substages = is3d ? _substages3d : _substagesTee;
    final qcLabels = is3d
        ? [
            'Supports removed & 3D surface edges clean',
            'Millimeter dimensions & tolerances verified',
            'Packed & tagged ${order.orderCode}',
          ]
        : [
            'Artwork vibrancy & chest/back alignment verified',
            'Heat cure & garment wash-fastness checked',
            'Folded, bagged & tagged ${order.orderCode}',
          ];

    final qcChecks = List<bool>.generate(
      qcLabels.length,
      (i) => i < order.qcChecks.length ? order.qcChecks[i] : false,
    );
    final qcDoneCount = qcChecks.where((c) => c).length;
    final allQcDone = qcDoneCount == qcLabels.length;

    final isAlreadyReady = _markingReady ||
        order.status.stageIndex >= OrderStatus.pickupReady.stageIndex;

    final activeStation = stations.contains(order.assignedStation)
        ? order.assignedStation
        : stations.first;
    final activeSubstage = substages.contains(order.printSubstage)
        ? order.printSubstage
        : substages.first;

    final stationCard = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppMediaSlot(
                icon: is3d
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
            label: is3d ? 'Assigned 3D printer bay' : 'Assigned apparel press station',
            child: DropdownButtonFormField<String>(
              key: ValueKey('${order.id}_$activeStation'),
              initialValue: activeStation,
              items: [
                for (final s in stations)
                  DropdownMenuItem(value: s, child: Text(s)),
              ],
              onChanged: isAlreadyReady
                  ? null
                  : (station) {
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
              AnimatedCount(
                value: order.printProgressPct,
                suffix: '%',
                style: AppTypography.labelSm.copyWith(
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AnimatedProgressBar(
            value: order.printProgressPct / 100,
            height: 8,
            color: order.printProgressPct >= 100
                ? AppColors.success
                : AppColors.accent,
          ),
          const SizedBox(height: AppSpacing.md),

          Row(
            children: [
              for (final sub in substages) ...[
                Expanded(
                  child: AppFilterChip(
                    label: sub,
                    selected: activeSubstage == sub,
                    onTap: () {
                      if (isAlreadyReady) return;
                      store.updatePrintingQueueState(
                        order.id,
                        printSubstage: sub,
                      );
                    },
                  ),
                ),
                if (sub != substages.last)
                  const SizedBox(width: AppSpacing.xs + 2),
              ],
            ],
          ),
        ],
      ),
    );

    final qcColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      is3d
                          ? '3D Quality check before pickup'
                          : 'Apparel Quality check before pickup',
                      style: AppTypography.h3,
                    ),
                  ),
                  AppStatusBadge(
                    label: '$qcDoneCount/${qcLabels.length} done',
                    tone: allQcDone
                        ? AppBadgeTone.success
                        : AppBadgeTone.warning,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              for (var i = 0; i < qcLabels.length; i++)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: qcChecks[i],
                  title: Text(qcLabels[i], style: AppTypography.bodyMd),
                  onChanged: isAlreadyReady
                      ? null
                      : (checked) {
                          final updated = List<bool>.from(qcChecks);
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
        if (_movedToPickupBanner ||
            order.status.stageIndex >= OrderStatus.pickupReady.stageIndex) ...[
          AppInlineAlertBanner(
            message: order.status == OrderStatus.completed
                ? 'Order already released & picked up.'
                : 'Stage 2 complete — Ready for Counter Pickup & Release.',
            actionLabel: 'Open Pickup',
            onAction: () => context.go('/admin/orders/${order.id}/pickup'),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (!allQcDone && !isAlreadyReady)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'Complete all ${qcLabels.length} quality checks ($qcDoneCount/${qcLabels.length}) to unlock Ready for Pickup.',
              style: AppTypography.bodySm.copyWith(color: AppColors.warning),
            ),
          ),
        AppButton(
          label: order.status == OrderStatus.completed
              ? 'Order picked up'
              : (isAlreadyReady
                  ? 'Marked ready for pickup'
                  : 'Mark ready for pickup'),
          tone: AppButtonTone.accent,
          leadingIcon: isAlreadyReady
              ? Icons.check_circle_outline
              : Icons.inventory_2_outlined,
          onPressed: (isAlreadyReady || !allQcDone)
              ? null
              : () => _confirmMarkReadyForPickup(context, store, order),
        ),
      ],
    );

    return Scaffold(
      body: Column(
        children: [
          AdminStageHeader(
            title: is3d ? '3D Printing queue' : 'Apparel Print queue',
            order: order,
            stageLabel: 'Stage 2/3',
            activeTab: 'printing',
          ),
          Expanded(
            child: ListView(
              padding: AppBreakpoints.pagePadding(context),
              children: [
                AdaptivePageContainer(
                  child: AdaptiveSplitPane(
                    breakpoint: 860,
                    primaryFlex: 6,
                    secondaryFlex: 5,
                    primary: stationCard,
                    secondary: qcColumn,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
