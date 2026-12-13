import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../data/services/design_file_downloader.dart';
import '../../../../domain/models/models.dart';
import '../../../../domain/services/stl_mesh_parser.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/motion/app_motion_widgets.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';
import '../../../core/widgets/app_studio_visuals.dart';
import '../../../core/widgets/app_vfx_headers.dart';
import '../../../core/widgets/payment_pickup_sheets.dart';

/// Screen 14: Order Chat (`Order Chat — MMR-0241`)
/// Shared cleanly by both Customer and Studio Admin roles, including interactive
/// Blender `.blend` source downloads, live 3D revisions, Design Agreement
/// approval, and final 3D model delivery cards.
class OrderChatScreen extends StatefulWidget {
  const OrderChatScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<OrderChatScreen> createState() => _OrderChatScreenState();
}

class _OrderChatScreenState extends State<OrderChatScreen> {
  final _messageController = TextEditingController();

  static const _quickRepliesCustomer = [
    'Confirm Saturday pickup?',
    'Send GCash QR',
    'Add 1 more tee',
  ];

  static const _quickRepliesCustomerPolish = [
    'Can we adjust the beveled edges?',
    'Send GCash QR',
    'Looks great — ready to agree!',
  ];

  static const _quickRepliesAdmin = [
    'Proof uploaded — ready for your check.',
    'Here is our GCash QR for confirmation.',
    'Ready for Apokon studio pickup!',
  ];

  static const _quickRepliesAdminPolish = [
    'Saved your .blend — polishing in Blender now.',
    'Uploaded a new 3D revision — please inspect!',
    'Final 3D model is ready to download.',
  ];

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _send(MmrStore store, String text) async {
    final allowed = await requireCustomerAccount(
      context,
      actionTitle: 'Sign up to message Apokon Studio',
      actionMessage:
          'Create a free MMR Printing account to chat with our studio team and confirm print proofs.',
    );
    if (!allowed || !mounted) return;
    if (text.trim().isEmpty) return;
    await store.sendMessage(
      widget.orderId,
      text,
      asStudio: store.isAdminMode,
    );
    _messageController.clear();
  }

  Future<void> _downloadBlendSource(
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
    showAppToast(
      context,
      ok
          ? 'Saved $fileName for Blender editing.'
          : 'Unable to download $fileName.',
    );
  }

  Future<void> _downloadFinal3dModel(
    BuildContext context,
    PrintOrder order,
  ) async {
    final fileName = order.finalDeliveryFileName ??
        order.revisedFileName ??
        '${order.title.replaceAll(RegExp(r'\s+'), '_')}_Final.stl';
    final bytes = order.finalDeliveryBytes ??
        order.revisedFileBytes ??
        StlMeshParser.buildSampleRoverStlBytes();
    final ok = await DesignFileDownloader.download(
      fileName: fileName,
      bytes: bytes,
      remoteUrl: order.finalDeliveryUrl ?? order.revisedFileUrl,
    );
    if (!context.mounted) return;
    showAppToast(
      context,
      ok
          ? 'Downloaded final 3D model ($fileName)!'
          : 'Unable to download $fileName.',
    );
  }

  Future<void> _confirmDesignAgreement(
    BuildContext context,
    MmrStore store,
    PrintOrder order,
  ) async {
    final confirmed = await showAppConfirmDialog(
      context,
      icon: Icons.handshake_outlined,
      title: 'Confirm Design Agreement?',
      message:
          'Approve ${order.proofVersion} of ${order.title} (${order.deliveryMode.label} · ₱${order.pricePhp}). Apokon Studio will deliver your final 3D model${order.deliveryMode == DesignDeliveryMode.polishAndPrint ? ' and queue it for 3D printing' : ''}.',
      confirmLabel: 'Approve Agreement',
      confirmTone: AppButtonTone.accent,
    );
    if (!confirmed || !context.mounted) return;
    await store.approveDesignAgreement(order.id);
    if (!context.mounted) return;
    showAppToast(context, 'Design Agreement confirmed!');
  }

  void _openProofOr3d(BuildContext context, MmrStore store, PrintOrder order) {
    if (store.isAdminMode) {
      context.push('/admin/orders/${order.id}/proof');
    } else if (order.revisedStlMesh != null || order.hasBlenderWorkflow) {
      context.push('/orders/${order.id}/preview-3d');
    } else {
      final route = order.serviceType.is3dFamily
          ? '/designs/des_wave/preview-3d'
          : '/designs/des_campus_tee/preview-tee';
      context.push(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final order = store.getOrderById(widget.orderId) ?? store.allOrders.first;
    final messages = store.getMessagesForOrder(order.id);
    final quickReplies = store.isAdminMode
        ? (order.isDesignPolish ? _quickRepliesAdminPolish : _quickRepliesAdmin)
        : (order.isDesignPolish
            ? _quickRepliesCustomerPolish
            : _quickRepliesCustomer);

    final isDesktop = MediaQuery.sizeOf(context).width >= 900;

    final threadAndComposer = Column(
      children: [
        // Message thread
        Expanded(
          child: ListView(
            padding: AppBreakpoints.pagePadding(context),
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: Text('Today', style: AppTypography.bodySm),
                ),
              ),
              for (var i = 0; i < messages.length; i++) ...[
                AppEntrance(
                  index: i,
                  offsetY: 8,
                  child: _MessageBubble(
                    message: messages[i],
                    order: order,
                    isAdminMode: store.isAdminMode,
                    alignRight: store.isAdminMode
                        ? messages[i].isFromStudio
                        : !messages[i].isFromStudio,
                    onApproveProof: () =>
                        _confirmApproveProof(context, store, order),
                    onApproveAgreement: () =>
                        _confirmDesignAgreement(context, store, order),
                    onInspect3d: () =>
                        context.push('/orders/${order.id}/preview-3d'),
                    onDownloadBlend: () => _downloadBlendSource(context, order),
                    onDownloadFinalModel: () =>
                        _downloadFinal3dModel(context, order),
                    onRequestEdit: () {
                      _messageController.text = order.isDesignPolish
                          ? 'Could we tweak the bevels and wall thickness slightly in Blender?'
                          : 'Could we adjust the print placement slightly?';
                      showAppToast(
                        context,
                        'Drafted edit request in message box.',
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],
          ),
        ),

        // Quick attachments & reply chips + composer
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!store.isAdminMode && !isDesktop)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    children: [
                      AppFilterChip(
                        label: 'Upload file',
                        icon: Icons.upload_file_outlined,
                        selected: false,
                        onTap: () => context.push('/print/add-file'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      AppFilterChip(
                        label: 'Saved designs',
                        icon: Icons.folder_open_outlined,
                        selected: false,
                        onTap: () => context.go('/designs'),
                      ),
                    ],
                  ),
                ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final chip in quickReplies) ...[
                      ActionChip(
                        label: Text(
                          chip,
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                        backgroundColor: AppColors.neutralBg,
                        side: const BorderSide(color: AppColors.border),
                        onPressed: () {
                          if (chip == 'Send GCash QR') {
                            showGcashPaymentSheet(context, order: order);
                          } else {
                            _send(store, chip);
                          }
                        },
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  AppIconButton(
                    icon: Icons.attach_file,
                    tooltip: 'Attach file',
                    onPressed: () => context.push('/print/add-file'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (v) => _send(store, v),
                      decoration: InputDecoration(
                        hintText: store.isAdminMode
                            ? 'Message ${order.customerName}'
                            : 'Message MMR Printing',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppIconButton(
                    icon: Icons.send,
                    tooltip: 'Send',
                    onPressed: () => _send(store, _messageController.text),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      body: Column(
        children: [
          // Persistent Atmospheric Thread Header
          MmrVfxHeader(
            child: AdaptivePageContainer(
              child: Row(
                children: [
                  MmrGlassIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go(
                            store.isAdminMode ? '/admin/messages' : '/orders',
                          ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  const MmrBrandMark(size: 34, onDark: true),
                  const SizedBox(width: AppSpacing.sm + 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.isAdminMode
                              ? order.customerName
                              : 'MMR Printing',
                          style: AppTypography.h3.copyWith(
                            color: AppColors.surface,
                          ),
                        ),
                        Text(
                          '${order.title} · ${order.orderCode}',
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.vfxIce,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppStatusBadge.fromOrderStatus(order.status),
                ],
              ),
            ),
          ),

          if (!isDesktop)
            // Compact summary strip beneath header
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm + 2,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Icon(
                    order.isDesignPolish
                        ? Icons.auto_fix_high_outlined
                        : Icons.local_mall_outlined,
                    size: 16,
                    color: AppColors.secondary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      '${order.specSummary} · ₱${order.pricePhp}',
                      style: AppTypography.labelMd.copyWith(fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _openProofOr3d(context, store, order),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      order.hasBlenderWorkflow && !store.isAdminMode
                          ? 'Inspect 3D'
                          : 'View proof',
                    ),
                  ),
                ],
              ),
            ),

          Expanded(
            child: isDesktop
                ? Row(
                    children: [
                      // Left Desktop Order Context Panel
                      Container(
                        width: 320,
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          border: Border(
                            right: BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: ListView(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          children: [
                            if (order.revisedStlMesh != null)
                              Interactive3dModelCanvas(
                                filamentName: 'Ice Blue PLA',
                                modelHint: order.title,
                                height: 164,
                                badgeText: order.proofVersion,
                                stlMesh: order.revisedStlMesh,
                              )
                            else
                              AppMediaSlot(
                                icon: order.serviceType.is3dFamily
                                    ? Icons.view_in_ar_outlined
                                    : Icons.checkroom_outlined,
                                caption: order.title,
                                height: 156,
                                badgeText: order.orderCode,
                              ),
                            const SizedBox(height: AppSpacing.lg),
                            Wrap(
                              spacing: AppSpacing.xs + 2,
                              runSpacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(order.title, style: AppTypography.h2),
                                if (order.isDesignPolish)
                                  const AppStatusBadge(
                                    label: '3D Polish',
                                    tone: AppBadgeTone.accent,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${order.specSummary} · ₱${order.pricePhp}',
                              style: AppTypography.bodyMd.copyWith(
                                fontFeatures: AppTypography.tabular,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppOrderTrackerBar(status: order.status),
                            if (order.hasBlenderWorkflow) ...[
                              const SizedBox(height: AppSpacing.md),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: AppStatusBadge(
                                  label: order.finalModelDelivered
                                      ? 'Final 3D Model Delivered'
                                      : (order.agreementSigned
                                          ? 'Design Agreement Confirmed'
                                          : 'Blender Polish · ${order.proofVersion}'),
                                  tone: (order.finalModelDelivered ||
                                          order.agreementSigned)
                                      ? AppBadgeTone.success
                                      : AppBadgeTone.accent,
                                ),
                              ),
                            ],
                            const Divider(height: AppSpacing.xl),
                            if (order.hasBlenderWorkflow &&
                                store.isAdminMode) ...[
                              AppButton(
                                label: 'Download .blend',
                                tone: AppButtonTone.secondary,
                                leadingIcon: Icons.download_outlined,
                                compact: true,
                                onPressed: () =>
                                    _downloadBlendSource(context, order),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              AppButton(
                                label: 'Open Blender Workbench',
                                tone: AppButtonTone.accent,
                                leadingIcon: Icons.auto_fix_high_outlined,
                                compact: true,
                                onPressed: () => context
                                    .push('/admin/orders/${order.id}/proof'),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ] else if (order.hasBlenderWorkflow) ...[
                              AppButton(
                                label: 'Inspect 3D Revision',
                                tone: AppButtonTone.secondary,
                                leadingIcon: Icons.view_in_ar_outlined,
                                compact: true,
                                onPressed: () => context
                                    .push('/orders/${order.id}/preview-3d'),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              if (order.finalModelDelivered) ...[
                                AppButton(
                                  label: 'Download Final 3D Model',
                                  tone: AppButtonTone.accent,
                                  leadingIcon: Icons.download_outlined,
                                  compact: true,
                                  onPressed: () =>
                                      _downloadFinal3dModel(context, order),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                              ] else if (!order.agreementSigned) ...[
                                AppButton(
                                  label: 'Approve Design Agreement',
                                  tone: AppButtonTone.accent,
                                  leadingIcon: Icons.handshake_outlined,
                                  compact: true,
                                  onPressed: () => _confirmDesignAgreement(
                                    context,
                                    store,
                                    order,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                              ],
                            ] else ...[
                              AppButton(
                                label: 'View proof',
                                tone: AppButtonTone.secondary,
                                leadingIcon: Icons.visibility_outlined,
                                compact: true,
                                onPressed: () =>
                                    _openProofOr3d(context, store, order),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                            ],
                            AppButton(
                              label: 'Pay via GCash QR',
                              tone: order.hasBlenderWorkflow
                                  ? AppButtonTone.secondary
                                  : AppButtonTone.accent,
                              leadingIcon: Icons.qr_code_2,
                              compact: true,
                              onPressed: () =>
                                  showGcashPaymentSheet(context, order: order),
                            ),
                            if (!store.isAdminMode) ...[
                              const SizedBox(height: AppSpacing.sm),
                              AppButton(
                                label: 'Upload print file',
                                tone: AppButtonTone.secondary,
                                leadingIcon: Icons.upload_file_outlined,
                                compact: true,
                                onPressed: () =>
                                    context.push('/print/add-file'),
                              ),
                            ],
                          ],
                        ),
                      ),
                      // Right Live Thread + Composer
                      Expanded(child: threadAndComposer),
                    ],
                  )
                : threadAndComposer,
          ),
        ],
      ),
    );
  }

  Future<void> _confirmApproveProof(
    BuildContext context,
    MmrStore store,
    PrintOrder order,
  ) async {
    final approved = await showAppConfirmDialog(
      context,
      icon: Icons.verified_outlined,
      title: 'Approve ${order.proofVersion} for printing?',
      message:
          'Once approved, your ${order.title.toLowerCase()} moves into production and can’t be edited.',
      confirmLabel: 'Approve',
      confirmTone: AppButtonTone.accent,
    );
    if (!approved || !context.mounted) return;
    await store.approveCustomerProof(order.id);
    if (!context.mounted) return;
    showAppToast(context, 'Proof approved! Moved to Printing queue.');
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.order,
    required this.isAdminMode,
    required this.alignRight,
    required this.onApproveProof,
    required this.onApproveAgreement,
    required this.onInspect3d,
    required this.onDownloadBlend,
    required this.onDownloadFinalModel,
    required this.onRequestEdit,
  });

  final OrderMessage message;
  final PrintOrder order;
  final bool isAdminMode;
  final bool alignRight;
  final VoidCallback onApproveProof;
  final VoidCallback onApproveAgreement;
  final VoidCallback onInspect3d;
  final VoidCallback onDownloadBlend;
  final VoidCallback onDownloadFinalModel;
  final VoidCallback onRequestEdit;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Column(
          crossAxisAlignment:
              alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: alignRight ? AppColors.primary : AppColors.surface,
                borderRadius: AppRadius.brMd,
                border: alignRight ? null : Border.all(color: AppColors.border),
              ),
              child: Text(
                message.body,
                style: AppTypography.bodyMd.copyWith(
                  color: alignRight ? AppColors.surface : AppColors.primary,
                ),
              ),
            ),
            if (message.cardKind == 'blend_source') ...[
              const SizedBox(height: AppSpacing.sm),
              MmrVfxBackdrop(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.vfxIce.withValues(alpha: 0.16),
                            borderRadius: AppRadius.brXs,
                          ),
                          child: const Icon(
                            Icons.auto_fix_high_outlined,
                            color: AppColors.vfxIce,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm + 2),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                message.proofCardTitle ??
                                    message.attachmentFileName ??
                                    'Blender project (.blend)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelMd.copyWith(
                                  color: AppColors.surface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (message.proofCardSubtitle != null)
                                Text(
                                  message.proofCardSubtitle!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySm.copyWith(
                                    color: AppColors.vfxIce,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: isAdminMode
                          ? 'Save .blend for Blender'
                          : 'Download attached .blend',
                      tone: AppButtonTone.secondary,
                      leadingIcon: Icons.download_outlined,
                      compact: true,
                      onPressed: onDownloadBlend,
                    ),
                  ],
                ),
              ),
            ] else if (message.cardKind == '3d_revision') ...[
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: onInspect3d,
                      child: Interactive3dModelCanvas(
                        filamentName: 'Ice Blue PLA',
                        modelHint: order.title,
                        height: 146,
                        badgeText: message.revisionNumber != null
                            ? 'Rev v${message.revisionNumber} · 3D'
                            : '3D Revision',
                        stlMesh: order.revisedStlMesh,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      message.proofCardTitle ?? '3D Revision Proof',
                      style: AppTypography.h3,
                    ),
                    if (message.proofCardSubtitle != null)
                      Text(
                        message.proofCardSubtitle!,
                        style: AppTypography.bodySm,
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: 'Inspect in 3D',
                      tone: AppButtonTone.secondary,
                      leadingIcon: Icons.view_in_ar_outlined,
                      compact: true,
                      onPressed: onInspect3d,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (message.proofApproved || order.agreementSigned)
                      const AppInlineAlertBanner(
                        message: 'Design Agreement confirmed',
                      )
                    else if (!isAdminMode)
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'Agree',
                              tone: AppButtonTone.accent,
                              leadingIcon: Icons.handshake_outlined,
                              compact: true,
                              onPressed: onApproveAgreement,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppButton(
                              label: 'Request edit',
                              tone: AppButtonTone.secondary,
                              leadingIcon: Icons.edit_outlined,
                              compact: true,
                              onPressed: onRequestEdit,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ] else if (message.cardKind == 'agreement') ...[
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                backgroundColor: AppColors.successSubtle,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Row(
                  children: [
                    const Icon(
                      Icons.handshake_outlined,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: AppSpacing.sm + 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            message.proofCardTitle ??
                                'Design Agreement Confirmed',
                            style: AppTypography.labelMd.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (message.proofCardSubtitle != null)
                            Text(
                              message.proofCardSubtitle!,
                              style: AppTypography.bodySm,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (message.cardKind == 'final_delivery') ...[
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Interactive3dModelCanvas(
                      filamentName: 'Ice Blue PLA',
                      modelHint: order.title,
                      height: 140,
                      badgeText: 'Final 3D Model',
                      stlMesh: order.revisedStlMesh,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      message.proofCardTitle ?? 'Final 3D Model Ready',
                      style: AppTypography.h3,
                    ),
                    if (message.proofCardSubtitle != null)
                      Text(
                        message.proofCardSubtitle!,
                        style: AppTypography.bodySm,
                      ),
                    const SizedBox(height: AppSpacing.md),
                    AppButton(
                      label: 'Download 3D Model',
                      tone: AppButtonTone.accent,
                      leadingIcon: Icons.download_outlined,
                      compact: true,
                      onPressed: onDownloadFinalModel,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton(
                      label: 'Inspect in 3D',
                      tone: AppButtonTone.secondary,
                      leadingIcon: Icons.view_in_ar_outlined,
                      compact: true,
                      onPressed: onInspect3d,
                    ),
                  ],
                ),
              ),
            ] else if (message.proofCardTitle != null) ...[
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ApparelMockupCanvas(
                      shirtColorName: 'Jet Black',
                      placement: 'Chest',
                      side: 'Front',
                      height: 132,
                      badgeText: 'Proof v2',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(message.proofCardTitle!, style: AppTypography.h3),
                    if (message.proofCardSubtitle != null)
                      Text(
                        message.proofCardSubtitle!,
                        style: AppTypography.bodySm,
                      ),
                    const SizedBox(height: AppSpacing.md),
                    if (message.proofApproved)
                      const AppInlineAlertBanner(
                        message: 'Proof approved for printing',
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'Approve',
                              tone: AppButtonTone.accent,
                              leadingIcon: Icons.check_circle_outline,
                              compact: true,
                              onPressed: onApproveProof,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppButton(
                              label: 'Request edit',
                              tone: AppButtonTone.secondary,
                              leadingIcon: Icons.edit_outlined,
                              compact: true,
                              onPressed: onRequestEdit,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              message.timestampLabel,
              style: AppTypography.bodySm.copyWith(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
