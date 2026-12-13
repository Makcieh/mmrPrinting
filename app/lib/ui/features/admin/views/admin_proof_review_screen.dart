import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../data/services/design_file_downloader.dart';
import '../../../../data/services/design_file_picker.dart';
import '../../../../domain/models/models.dart';
import '../../../../domain/services/stl_mesh_parser.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';
import '../../../core/widgets/app_studio_visuals.dart';
import 'admin_stage_header.dart';

/// Screen 18: Admin — Proof Review (`Admin — Proof Review`)
/// Strictly focused per service type:
/// - T-Shirt Printing: ONLY Apparel mockup, customer artwork, and T-shirt pre-flight checks.
/// - Standard 3D Printing: ONLY 3D model preview & 3D pre-flight checks.
/// - 3D Design & Polish (.blend): ONLY 3D preview & sequentially gated Blender Studio Workflow.
/// Enforces sequential stage completion + confirmation dialog before advancing to Printing.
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
  bool _uploadingRevision = false;
  bool _deliveringModel = false;
  bool _blendDownloaded = false;
  double _yawDegrees = 35;
  double _pitchDegrees = 24;

  static const _checkLabelsTee = [
    'Resolution & bleed ≥ 300 DPI',
    'Chest / back placement aligned accurately',
    'Shirt color stock & DTF/screen underbase ready',
  ];

  static const _checkLabels3d = [
    'Watertight / manifold 3D mesh verified',
    'Wall thickness ≥ 1.6 mm & overhangs checked',
    'Scale & millimeter dimensions match customer brief',
  ];

  @override
  void dispose() {
    if (_initialized) _noteController.dispose();
    super.dispose();
  }

  Future<void> _downloadCustomerSource(
    BuildContext context,
    PrintOrder order,
  ) async {
    final fileName = order.customerFileName ??
        '${order.title.replaceAll(RegExp(r'\s+'), '_')}.blend';
    final bytes = order.customerFileBytes ??
        StlMeshParser.buildDemoBlendBytes(order.title);
    final ok = await DesignFileDownloader.download(
      fileName: fileName,
      bytes: bytes,
      remoteUrl: order.customerFileUrl,
    );
    if (!context.mounted) return;
    setState(() => _blendDownloaded = true);
    showAppToast(
      context,
      ok
          ? 'Saved $fileName — open it in Blender to edit & polish.'
          : 'Unable to download $fileName.',
    );
  }

  Future<void> _uploadRevised3dProof(
    BuildContext context,
    MmrStore store,
    PrintOrder order,
  ) async {
    setState(() => _uploadingRevision = true);
    try {
      final picked = await DesignFilePicker.pickDesignFile(
        accept: DesignFilePicker.threeDRevisionAccept,
      );
      if (!mounted) return;

      final nextRev = order.revisionNumber + 1;
      final fileName = picked?.name ??
          '${order.title.replaceAll(RegExp(r'\s+'), '_')}_Polished_v$nextRev.stl';
      final bytes = picked?.bytes ?? StlMeshParser.buildSampleRoverStlBytes();
      final mime = picked?.mimeType ?? 'model/stl';

      final parsed = await store.uploadOrder3dRevision(
        order.id,
        fileName: fileName,
        bytes: bytes,
        mimeType: mime,
        note: _noteController.text,
      );
      if (!context.mounted) return;
      setState(() => _previewTab = 'Studio mockup');
      final dimNote =
          parsed != null ? ' (${parsed.formattedDimensions})' : '';
      showAppToast(
        context,
        'Uploaded $fileName$dimNote & sent 3D proof to ${order.customerName}!',
      );
    } finally {
      if (mounted) setState(() => _uploadingRevision = false);
    }
  }

  Future<void> _deliverFinalModel(
    BuildContext context,
    MmrStore store,
    PrintOrder order,
  ) async {
    final isPolishAndPrint =
        order.deliveryMode == DesignDeliveryMode.polishAndPrint;
    final confirmed = await showAppConfirmDialog(
      context,
      icon: Icons.send_to_mobile_outlined,
      title: 'Send final 3D model to customer?',
      message: isPolishAndPrint
          ? 'This sends the final print-ready 3D model to ${order.customerName} in Order Chat and moves ${order.orderCode} to the Printing Queue.'
          : 'This delivers the final 3D model file directly to ${order.customerName} in Order Chat and marks the digital order complete.',
      confirmLabel: 'Deliver 3D model',
      confirmTone: AppButtonTone.accent,
    );
    if (!confirmed || !context.mounted) return;

    setState(() => _deliveringModel = true);
    try {
      final picked = await DesignFilePicker.pickDesignFile(
        accept: DesignFilePicker.threeDRevisionAccept,
      );
      if (!mounted) return;

      final fileName = picked?.name ??
          order.revisedFileName ??
          '${order.title.replaceAll(RegExp(r'\s+'), '_')}_Final.stl';
      final bytes = picked?.bytes ??
          order.revisedFileBytes ??
          StlMeshParser.buildSampleRoverStlBytes();

      await store.deliverFinal3dModel(
        order.id,
        fileName: fileName,
        bytes: bytes,
        mimeType: picked?.mimeType ?? 'model/stl',
        alsoStartPrinting: isPolishAndPrint,
      );
      if (!context.mounted) return;
      setState(() => _approvedBanner = true);
      showAppToast(
        context,
        'Delivered $fileName to ${order.customerName} in Order Chat!',
      );
    } finally {
      if (mounted) setState(() => _deliveringModel = false);
    }
  }

  Future<void> _confirmAndApproveProof(
    BuildContext context,
    MmrStore store,
    PrintOrder order,
  ) async {
    final confirmed = await showAppConfirmDialog(
      context,
      icon: Icons.check_circle_outline,
      title: 'Proceed to Printing stage?',
      message:
          'All pre-flight checks for ${order.orderCode} (${order.title}) are complete. Approve this proof and advance to Stage 2: Printing Queue?',
      confirmLabel: 'Approve & proceed',
      confirmTone: AppButtonTone.accent,
    );
    if (!confirmed || !context.mounted) return;

    await store.updateOrderStatus(
      order.id,
      OrderStatus.printing,
    );
    if (!context.mounted) return;
    setState(() => _approvedBanner = true);
    showAppToast(
      context,
      '${order.orderCode} approved — Printing stage unlocked!',
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 860;
    final order = store.getOrderById(widget.orderId) ??
        store.allOrders.firstOrNull;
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
    final showBlenderWorkflow = order.hasBlenderWorkflow && is3d;
    final checkLabels = is3d ? _checkLabels3d : _checkLabelsTee;

    final checks = List<bool>.generate(
      checkLabels.length,
      (i) => i < order.preflightChecks.length ? order.preflightChecks[i] : false,
    );
    final completedChecks = checks.where((c) => c).length;
    final allPreflightDone = completedChecks == checkLabels.length;
    final alreadyAdvanced =
        order.status.stageIndex >= OrderStatus.printing.stageIndex;

    // Sequential gating inside Blender Studio Workflow
    final step1Done = _blendDownloaded || order.revisionNumber > 0 || order.finalModelDelivered;
    final step2Done = order.revisionNumber > 0 || order.finalModelDelivered;
    final step3Done = order.agreementSigned || order.finalModelDelivered;

    if (!_initialized) {
      _noteController = TextEditingController(text: order.proofNote);
      _initialized = true;
    }

    final proofTitle = showBlenderWorkflow
        ? '${order.title} — Blender 3D Polish'
        : (is3d
            ? '${order.title} — 3D Print Proof'
            : '${order.title} — T-Shirt Print Proof');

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
                    Text(proofTitle, style: AppTypography.h3),
                    Text(
                      '${order.specSummary} · Qty ${order.quantity} · ₱${order.pricePhp}',
                      style: AppTypography.bodySm,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppStatusBadge(
                label: order.finalModelDelivered
                    ? '3D model sent'
                    : (alreadyAdvanced
                        ? 'Proof approved'
                        : (order.agreementSigned
                            ? 'Design agreed'
                            : 'Stage 1 · Review')),
                tone: (order.finalModelDelivered ||
                        alreadyAdvanced ||
                        order.agreementSigned)
                    ? AppBadgeTone.success
                    : AppBadgeTone.warning,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppFilterChip(
                  label: is3d ? 'Studio 3D proof' : 'Apparel mockup',
                  selected: _previewTab == 'Studio mockup',
                  onTap: () => setState(() => _previewTab = 'Studio mockup'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppFilterChip(
                  label: showBlenderWorkflow
                      ? 'Customer .blend'
                      : (is3d ? 'Customer 3D file' : 'Customer artwork'),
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
            child: (showBlenderWorkflow && _previewTab == 'Customer file')
                ? MmrVfxBackdrop(
                    key: const ValueKey('proof_blend_source'),
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppColors.vfxIce.withValues(alpha: 0.16),
                                borderRadius: AppRadius.brSm,
                                border: Border.all(
                                  color:
                                      AppColors.vfxIce.withValues(alpha: 0.35),
                                ),
                              ),
                              child: const Icon(
                                Icons.auto_fix_high_outlined,
                                color: AppColors.vfxIce,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    order.customerFileName ??
                                        '${order.title}.blend',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.h3.copyWith(
                                      color: AppColors.onDark,
                                    ),
                                  ),
                                  Text(
                                    'Submitted by ${order.customerName} · ${order.deliveryMode.label}',
                                    style: AppTypography.bodySm.copyWith(
                                      color: AppColors.vfxIce,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (order.polishGoals.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          Wrap(
                            spacing: AppSpacing.xs + 2,
                            runSpacing: AppSpacing.xs + 2,
                            children: [
                              for (final g in order.polishGoals)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.sm + 2,
                                    vertical: AppSpacing.xs,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.onDark
                                        .withValues(alpha: 0.12),
                                    borderRadius: AppRadius.brFull,
                                    border: Border.all(
                                      color: AppColors.vfxIce
                                          .withValues(alpha: 0.35),
                                    ),
                                  ),
                                  child: Text(
                                    g,
                                    style: AppTypography.labelSm.copyWith(
                                      color: AppColors.onDark,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),
                        AppButton(
                          label:
                              'Download ${order.customerFileName ?? 'source.blend'}',
                          tone: AppButtonTone.secondary,
                          leadingIcon: Icons.download_outlined,
                          onPressed: () =>
                              _downloadCustomerSource(context, order),
                        ),
                      ],
                    ),
                  )
                : is3d
                    ? GestureDetector(
                        key: ValueKey(
                          'proof_3d_${_previewTab}_${order.revisionNumber}',
                        ),
                        onPanUpdate: (details) {
                          setState(() {
                            _yawDegrees =
                                (_yawDegrees + details.delta.dx * 0.9) % 360;
                            _pitchDegrees =
                                (_pitchDegrees + details.delta.dy * 0.5)
                                    .clamp(-40, 82);
                          });
                        },
                        child: Interactive3dModelCanvas(
                          filamentName: order.specSummary,
                          modelHint: order.title,
                          yawDegrees: _previewTab == 'Studio mockup'
                              ? _yawDegrees
                              : 0,
                          pitchDegrees: _pitchDegrees,
                          height: isWide ? 340 : 196,
                          badgeText: order.revisedStlMesh != null
                              ? '${order.proofVersion} · ${order.revisedStlMesh!.triangleSummary}'
                              : '$_previewTab · ${order.proofVersion}',
                          stlMesh: order.revisedStlMesh,
                        ),
                      )
                    : ApparelMockupCanvas(
                        key: ValueKey('proof_tee_$_previewTab'),
                        shirtColorName: order.specSummary
                                .toLowerCase()
                                .contains('white')
                            ? 'Off-White'
                            : (order.specSummary
                                    .toLowerCase()
                                    .contains('navy')
                                ? 'Navy'
                                : (order.specSummary
                                        .toLowerCase()
                                        .contains('charcoal')
                                    ? 'Charcoal'
                                    : 'Jet Black')),
                        placement: order.specSummary
                                .toLowerCase()
                                .contains('back')
                            ? 'Back'
                            : (order.specSummary
                                    .toLowerCase()
                                    .contains('full')
                                ? 'Full'
                                : 'Chest'),
                        side: order.specSummary.toLowerCase().contains('back')
                            ? 'Back'
                            : 'Front',
                        height: isWide ? 340 : 186,
                        badgeText: _previewTab == 'Customer file'
                            ? (order.customerFileName ?? 'Customer artwork')
                            : 'Apparel mockup · ${order.proofVersion}',
                        artworkBytes: order.customerFileBytes,
                        artworkUrl: order.customerFileUrl,
                      ),
          ),
          if (is3d && order.revisedStlMesh != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${order.revisedFileName ?? 'Revised 3D proof'} · ${order.revisedStlMesh!.formattedDimensions}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySm.copyWith(
                      fontFeatures: AppTypography.tabular,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                TextButton(
                  onPressed: () =>
                      context.push('/orders/${order.id}/preview-3d'),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('Full 3D view'),
                ),
              ],
            ),
          ],
          if (!is3d) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                const AppStatusBadge(
                  label: 'T-Shirt / Apparel Print',
                  tone: AppBadgeTone.accent,
                ),
                AppStatusBadge(
                  label: order.customerFileName ?? '300 DPI Artwork',
                  tone: AppBadgeTone.neutral,
                ),
              ],
            ),
          ],
        ],
      ),
    );

    final blenderStudioPipelineCard = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Blender Studio Workflow',
                  style: AppTypography.h3,
                ),
              ),
              AppStatusBadge(
                label: order.deliveryMode.label,
                tone: AppBadgeTone.accent,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Complete each step in order: download the .blend file -> upload polished 3D revision -> confirm Design Agreement -> deliver final 3D model.',
            style: AppTypography.bodySm,
          ),
          const SizedBox(height: AppSpacing.md),

          // Step 1: Download customer .blend
          _WorkflowStepTile(
            stepNumber: '1',
            title: 'Save customer file to edit in Blender',
            subtitle: order.customerFileName ??
                '${order.title.replaceAll(' ', '_')}.blend',
            done: step1Done,
            locked: false,
            actionLabel: step1Done ? 'Re-download .blend' : 'Download .blend',
            actionIcon: Icons.download_outlined,
            onAction: () => _downloadCustomerSource(context, order),
          ),
          const Divider(height: AppSpacing.lg),

          // Step 2: Upload revised .stl/.obj from Blender (locked until Step 1 done)
          _WorkflowStepTile(
            stepNumber: '2',
            title: 'Upload edited 3D revision (.stl / .obj)',
            subtitle: !step1Done
                ? 'Complete Step 1 (Download .blend) first to unlock revision upload.'
                : (order.revisedFileName != null
                    ? 'Current: ${order.revisedFileName} (${order.proofVersion})'
                    : 'Export .stl from Blender & send to customer for live 3D inspection'),
            done: step2Done,
            locked: !step1Done,
            actionLabel: _uploadingRevision
                ? 'Uploading...'
                : 'Upload 3D revision',
            actionIcon: Icons.upload_file_outlined,
            onAction: (!step1Done || _uploadingRevision)
                ? null
                : () => _uploadRevised3dProof(context, store, order),
          ),
          const Divider(height: AppSpacing.lg),

          // Step 3: Talk with customer & Design Agreement (locked until Step 2 done)
          _WorkflowStepTile(
            stepNumber: '3',
            title: 'Customer chat & Design Agreement',
            subtitle: !step2Done
                ? 'Upload a 3D revision in Step 2 before finalizing Design Agreement.'
                : (order.agreementSigned
                    ? 'Customer approved Design Agreement (${order.proofVersion})'
                    : 'Chat with customer & await agreement in Order Chat'),
            done: step3Done,
            locked: !step2Done,
            actionLabel: 'Open chat',
            actionIcon: Icons.chat_bubble_outline,
            onAction:
                !step2Done ? null : () => context.push('/chat/${order.id}'),
          ),
          const Divider(height: AppSpacing.lg),

          // Step 4: Deliver final 3D model (locked until Step 2 revision uploaded)
          AppButton(
            label: _deliveringModel
                ? 'Sending final 3D model...'
                : (order.finalModelDelivered
                    ? 'Resend final 3D model'
                    : 'Send final 3D model to customer'),
            tone: AppButtonTone.accent,
            leadingIcon: Icons.view_in_ar_outlined,
            onPressed: (!step2Done || _deliveringModel)
                ? null
                : () => _deliverFinalModel(context, store, order),
          ),
        ],
      ),
    );

    final reviewControls = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // STRICT SERVICE FOCUS: Blender workflow ONLY renders for Blender / 3D Polish orders!
        if (showBlenderWorkflow) ...[
          blenderStudioPipelineCard,
          const SizedBox(height: AppSpacing.md),
        ],
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      is3d ? '3D Pre-flight checks' : 'Apparel Pre-flight checks',
                      style: AppTypography.h3,
                    ),
                  ),
                  AppStatusBadge(
                    label: '$completedChecks/${checkLabels.length} done',
                    tone: allPreflightDone
                        ? AppBadgeTone.success
                        : AppBadgeTone.warning,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Finish every check below before advancing to Stage 2 (Printing).',
                style: AppTypography.bodySm,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (var i = 0; i < checkLabels.length; i++)
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: checks[i],
                  title: Text(checkLabels[i], style: AppTypography.bodyMd),
                  onChanged: (checked) {
                    final updated = List<bool>.from(checks);
                    updated[i] = checked ?? false;
                    store.updateProofReviewState(
                      order.id,
                      preflightChecks: updated,
                    );
                  },
                ),
              const SizedBox(height: AppSpacing.sm),
              AppLabeledField(
                label: 'Proof note for customer',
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
        if (_approvedBanner || alreadyAdvanced || order.finalModelDelivered) ...[
          AppInlineAlertBanner(
            message: order.finalModelDelivered
                ? 'Final 3D model (${order.finalDeliveryFileName ?? 'model.stl'}) delivered to ${order.customerName}.'
                : 'Stage 1 complete — Proof approved for printing.',
            actionLabel: order.deliveryMode == DesignDeliveryMode.digitalOnly &&
                    order.finalModelDelivered
                ? 'Open Chat'
                : 'Proceed to Printing',
            onAction: () => order.deliveryMode ==
                        DesignDeliveryMode.digitalOnly &&
                    order.finalModelDelivered
                ? context.push('/chat/${order.id}')
                : context.go('/admin/orders/${order.id}/printing'),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (!allPreflightDone && !alreadyAdvanced) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              'Complete all ${checkLabels.length} pre-flight checks ($completedChecks/${checkLabels.length}) to unlock Stage 2.',
              style: AppTypography.bodySm.copyWith(color: AppColors.warning),
            ),
          ),
        ],
        // Clean single primary action ("Request fix" removed as requested)
        AppButton(
          label: alreadyAdvanced
              ? 'Proof approved · Stage 1 complete'
              : 'Approve proof & proceed to Printing',
          tone: AppButtonTone.accent,
          leadingIcon: alreadyAdvanced
              ? Icons.verified_outlined
              : Icons.check_circle_outline,
          onPressed: (alreadyAdvanced || !allPreflightDone)
              ? null
              : () => _confirmAndApproveProof(context, store, order),
        ),
      ],
    );

    return Scaffold(
      body: Column(
        children: [
          AdminStageHeader(
            title: 'Proof review',
            order: order,
            stageLabel: 'Stage 1/3',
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

class _WorkflowStepTile extends StatelessWidget {
  const _WorkflowStepTile({
    required this.stepNumber,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.locked,
    required this.actionLabel,
    required this.actionIcon,
    required this.onAction,
  });

  final String stepNumber;
  final String title;
  final String subtitle;
  final bool done;
  final bool locked;
  final String actionLabel;
  final IconData actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: locked ? 0.6 : 1.0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: done
                      ? AppColors.successSubtle
                      : (locked ? AppColors.disabledBg : AppColors.accentSubtle),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: done
                        ? AppColors.success
                        : (locked ? AppColors.borderStrong : AppColors.accent),
                  ),
                ),
                child: done
                    ? Icon(Icons.check, size: 14, color: AppColors.success)
                    : (locked
                        ? Icon(
                            Icons.lock_outline,
                            size: 13,
                            color: AppColors.disabledFg,
                          )
                        : Text(
                            stepNumber,
                            style: AppTypography.labelSm.copyWith(
                              fontSize: 11,
                              color: AppColors.accent,
                            ),
                          )),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.labelMd),
                    const SizedBox(height: 2),
                    Text(subtitle, style: AppTypography.bodySm),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: actionLabel,
            tone: AppButtonTone.secondary,
            leadingIcon: locked ? Icons.lock_outline : actionIcon,
            compact: true,
            onPressed: locked ? null : onAction,
          ),
        ],
      ),
    );
  }
}
