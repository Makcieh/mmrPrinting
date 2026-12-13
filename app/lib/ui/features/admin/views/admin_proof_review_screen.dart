import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../domain/models/models.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';
import '../../../core/widgets/app_studio_visuals.dart';
import 'admin_stage_header.dart';

/// Screen 18: Admin — Proof Review (`Admin — Proof Review`)
class AdminProofReviewScreen extends StatefulWidget {
  const AdminProofReviewScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<AdminProofReviewScreen> createState() => _AdminProofReviewScreenState();
}

class _AdminProofReviewScreenState extends State<AdminProofReviewScreen> {
  String _previewTab = 'Studio mockup';
  late TextEditingController _noteController;
  bool _initialized = false;
  bool _approvedBanner = false;

  static const _checkLabels = [
    'Resolution & bleed ≥ 300 DPI',
    'Chest placement centered (8 cm below collar)',
    'Black tee stock & white underbase ready',
  ];

  @override
  void dispose() {
    if (_initialized) _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 860;
    final order = store.getOrderById(widget.orderId) ?? store.allOrders.first;
    if (!_initialized) {
      _noteController = TextEditingController(text: order.proofNote);
      _initialized = true;
    }

    final previewCard = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${order.title} — Front Print',
                      style: AppTypography.h3,
                    ),
                    Text(
                      '${order.specSummary} · Qty ${order.quantity} · ₱${order.pricePhp}',
                      style: AppTypography.bodySm,
                    ),
                  ],
                ),
              ),
              const AppStatusBadge(
                label: 'Needs review',
                tone: AppBadgeTone.warning,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppFilterChip(
                  label: 'Studio mockup',
                  selected: _previewTab == 'Studio mockup',
                  onTap: () => setState(() => _previewTab = 'Studio mockup'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppFilterChip(
                  label: 'Customer file',
                  selected: _previewTab == 'Customer file',
                  onTap: () => setState(() => _previewTab = 'Customer file'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AnimatedSwitcher(
            duration: AppMotion.normal,
            switchInCurve: AppMotion.emphasized,
            child: order.serviceType == PrintServiceType.threeDPrinting
                ? Interactive3dModelCanvas(
                    key: ValueKey('proof_3d_$_previewTab'),
                    filamentName: order.specSummary,
                    modelHint: order.title,
                    yawDegrees: _previewTab == 'Studio mockup' ? 35 : 0,
                    height: isWide ? 340 : 172,
                    badgeText: '$_previewTab · ${order.proofVersion}',
                  )
                : ApparelMockupCanvas(
                    key: ValueKey('proof_tee_$_previewTab'),
                    shirtColorName: _previewTab == 'Studio mockup'
                        ? 'Jet Black'
                        : 'Charcoal',
                    placement: 'Chest',
                    height: isWide ? 340 : 172,
                    badgeText: '$_previewTab · ${order.proofVersion}',
                  ),
          ),
        ],
      ),
    );

    final reviewControls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pre-flight checks', style: AppTypography.h3),
              const SizedBox(height: AppSpacing.sm),
              for (var i = 0; i < _checkLabels.length; i++)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: i < order.preflightChecks.length
                      ? order.preflightChecks[i]
                      : false,
                  title: Text(_checkLabels[i], style: AppTypography.bodyMd),
                  onChanged: (checked) {
                    final updated = List<bool>.from(order.preflightChecks);
                    updated[i] = checked ?? false;
                    store.updateProofReviewState(
                      order.id,
                      preflightChecks: updated,
                    );
                  },
                ),
              const SizedBox(height: AppSpacing.sm),
              AppLabeledField(
                label: 'Note to customer',
                child: TextField(
                  controller: _noteController,
                  maxLines: 3,
                  onChanged: (val) => store.updateProofReviewState(
                    order.id,
                    proofNote: val,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_approvedBanner) ...[
          AppInlineAlertBanner(
            message: 'Proof sent & approved for printing.',
            actionLabel: 'Open Printing',
            onAction: () => context.go('/admin/orders/${order.id}/printing'),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Request fix',
                tone: AppButtonTone.secondary,
                leadingIcon: Icons.edit_note_outlined,
                onPressed: () async {
                  await store.sendMessage(
                    order.id,
                    'Hi ${order.customerName}, we need a quick fix on your artwork before printing: ${_noteController.text}',
                    asStudio: true,
                  );
                  if (!context.mounted) return;
                  showAppToast(context, 'Fix request sent to customer chat.');
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppButton(
                label: 'Approve proof',
                tone: AppButtonTone.accent,
                leadingIcon: Icons.check_circle_outline,
                onPressed: () async {
                  await store.updateOrderStatus(
                    order.id,
                    OrderStatus.printing,
                  );
                  if (!mounted) return;
                  setState(() => _approvedBanner = true);
                },
              ),
            ),
          ],
        ),
      ],
    );

    return Scaffold(
      body: Column(
        children: [
          AdminStageHeader(
            title: 'Proof review',
            order: order,
            stageLabel: 'Stage 2/4',
            activeTab: 'proof',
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
                    primary: previewCard,
                    secondary: reviewControls,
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
