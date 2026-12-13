import 'dart:async';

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
/// Features live message polling, rich shadowed message cards, strictly
/// service-focused proofs (T-shirt vs 3D vs Blender Polish), and a compact
/// composer attachment menu (no bulky "Upload print file" button).
class OrderChatScreen extends StatefulWidget {
  const OrderChatScreen({super.key, required this.orderId});
  final String orderId;

  @override
  State<OrderChatScreen> createState() => _OrderChatScreenState();
}

class _OrderChatScreenState extends State<OrderChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _livePollTimer;
  int _lastMessageCount = 0;

  static const _quickRepliesCustomerTee = [
    'Confirm Saturday pickup?',
    'Send GCash QR',
    'Add 1 more shirt',
  ];

  static const _quickRepliesCustomer3d = [
    'Confirm Saturday pickup?',
    'Send GCash QR',
    'Check filament availability',
  ];

  static const _quickRepliesCustomerPolish = [
    'Can we adjust the beveled edges?',
    'Send GCash QR',
    'Looks great — ready to agree!',
  ];

  static const _quickRepliesAdminTee = [
    'Apparel mockup proof uploaded — ready for your check.',
    'Here is our GCash QR for confirmation.',
    'Ready for Apokon studio pickup!',
  ];

  static const _quickRepliesAdmin3d = [
    '3D print proof checked — ready for your confirmation.',
    'Here is our GCash QR for confirmation.',
    'Ready for Apokon studio pickup!',
  ];

  static const _quickRepliesAdminPolish = [
    'Saved your .blend — polishing in Blender now.',
    'Uploaded a new 3D revision — please inspect!',
    'Final 3D model is ready to download.',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final store = MmrScope.of(context);
    if (_livePollTimer == null && store.backendUrl.isNotEmpty) {
      store.syncOrderMessages(widget.orderId);
      _livePollTimer = Timer.periodic(
        const Duration(milliseconds: 2500),
        (_) {
          if (mounted) {
            store.syncOrderMessages(widget.orderId);
          }
        },
      );
    }
  }

  @override
  void dispose() {
    _livePollTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: AppMotion.fast,
          curve: AppMotion.emphasized,
        );
      }
    });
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
    _scrollToBottom();
  }

  Future<void> _openAttachMenu(
    BuildContext context,
    MmrStore store,
    PrintOrder order,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: AppRadius.brFull,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Attach to conversation', style: AppTypography.h3),
              const SizedBox(height: AppSpacing.md),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                onTap: () {
                  Navigator.of(ctx).pop();
                  store.selectQuoteService(order.serviceType);
                  context.push('/print/add-file');
                },
                child: Row(
                  children: [
                    Icon(Icons.upload_file_outlined, color: AppColors.accent),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            order.serviceType.is3dFamily
                                ? 'Attach 3D file (.stl / .obj / .blend)'
                                : 'Attach T-shirt artwork (.png / .jpg / .pdf)',
                            style: AppTypography.labelMd,
                          ),
                          Text(
                            'Upload directly to your order library',
                            style: AppTypography.bodySm,
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: AppColors.secondary),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                onTap: () {
                  Navigator.of(ctx).pop();
                  context.go('/designs');
                },
                child: Row(
                  children: [
                    Icon(Icons.folder_open_outlined, color: AppColors.accent),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Open Saved designs', style: AppTypography.labelMd),
                          Text(
                            'Browse your previously saved files',
                            style: AppTypography.bodySm,
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right, color: AppColors.secondary),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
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
    } else if (order.serviceType.is3dFamily) {
      context.push('/orders/${order.id}/preview-3d');
    } else {
      context.push('/orders/${order.id}/preview-tee');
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
            label: 'Back to orders',
            expanded: false,
            onPressed: () =>
                context.go(store.isAdminMode ? '/admin/orders' : '/orders'),
          ),
        ),
      );
    }

    final messages = store.getMessagesForOrder(order.id);
    if (_lastMessageCount == 0) {
      _lastMessageCount = messages.length;
    } else if (messages.length > _lastMessageCount) {
      _lastMessageCount = messages.length;
      _scrollToBottom();
    }

    final is3d = order.serviceType.is3dFamily;
    final quickReplies = store.isAdminMode
        ? (order.hasBlenderWorkflow
            ? _quickRepliesAdminPolish
            : (is3d ? _quickRepliesAdmin3d : _quickRepliesAdminTee))
        : (order.hasBlenderWorkflow
            ? _quickRepliesCustomerPolish
            : (is3d ? _quickRepliesCustomer3d : _quickRepliesCustomerTee));

    final isDesktop = MediaQuery.sizeOf(context).width >= 900;

    final threadAndComposer = Column(
      children: [
        // Message thread
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => store.syncOrderMessages(order.id),
            child: ListView(
              controller: _scrollController,
              padding: AppBreakpoints.pagePadding(context),
              children: [
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.lg),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs + 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.brFull,
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppShadows.card,
                    ),
                    child: Text(
                      'Today',
                      style: AppTypography.labelSm.copyWith(fontSize: 11),
                    ),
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
                      onDownloadBlend: () =>
                          _downloadBlendSource(context, order),
                      onDownloadFinalModel: () =>
                          _downloadFinal3dModel(context, order),
                      onRequestEdit: () {
                        _messageController.text = order.hasBlenderWorkflow
                            ? 'Could we tweak the bevels and wall thickness slightly in Blender?'
                            : (is3d
                                ? 'Could we adjust the 3D scale or filament color?'
                                : 'Could we adjust the shirt print placement slightly?');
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
        ),

        // Elevated shadowed composer bar (bulky Upload print file button removed)
        Container(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm + 2,
            AppSpacing.md,
            AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
            boxShadow: AppShadows.overlay,
          ),
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                          side: BorderSide(color: AppColors.border),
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
                    if (!store.isAdminMode) ...[
                      AppIconButton(
                        icon: Icons.attach_file,
                        tooltip: 'Attach design or saved file',
                        onPressed: () => _openAttachMenu(context, store, order),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                    ],
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.brSm,
                          boxShadow: AppShadows.card,
                        ),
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
        ),
      ],
    );

    return Scaffold(
      body: Column(
        children: [
          // Persistent Atmospheric Thread Header with Live Sync Badge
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
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                store.isAdminMode
                                    ? order.customerName
                                    : 'MMR Printing',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.h3.copyWith(
                                  color: AppColors.onDark,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF10B981)
                                    .withValues(alpha: 0.2),
                                borderRadius: AppRadius.brFull,
                                border: Border.all(
                                  color: const Color(0xFF34D399)
                                      .withValues(alpha: 0.55),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF34D399),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Live',
                                    style: AppTypography.labelSm.copyWith(
                                      color: AppColors.onDark,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
                boxShadow: AppShadows.card,
              ),
              child: Row(
                children: [
                  Icon(
                    order.hasBlenderWorkflow
                        ? Icons.auto_fix_high_outlined
                        : (is3d
                            ? Icons.view_in_ar_outlined
                            : Icons.checkroom_outlined),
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
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          border: Border(
                            right: BorderSide(color: AppColors.border),
                          ),
                        ),
                        child: ListView(
                          padding: const EdgeInsets.all(AppSpacing.xl),
                          children: [
                            if (is3d && order.revisedStlMesh != null)
                              Interactive3dModelCanvas(
                                filamentName: 'Ice Blue PLA',
                                modelHint: order.title,
                                height: 164,
                                badgeText: order.proofVersion,
                                stlMesh: order.revisedStlMesh,
                              )
                            else
                              AppMediaSlot(
                                icon: is3d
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
                            if (order.status == OrderStatus.pickupReady) ...[
                              const SizedBox(height: AppSpacing.sm),
                              AppButton(
                                label: 'Show Pickup Pass QR',
                                tone: AppButtonTone.secondary,
                                leadingIcon: Icons.verified_outlined,
                                compact: true,
                                onPressed: () =>
                                    showPickupPassSheet(context, order: order),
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
    final bubbleRadius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(alignRight ? 18 : 5),
      bottomRight: Radius.circular(alignRight ? 5 : 18),
    );

    return Align(
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 356),
        child: Column(
          crossAxisAlignment:
              alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md + 2,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                gradient: alignRight
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: AppColors.isDark
                            ? const [Color(0xFF1D4ED8), Color(0xFF2563EB)]
                            : const [AppColors.vfxAbyss, AppColors.vfxCobalt],
                      )
                    : null,
                color: alignRight ? null : AppColors.surfaceRaised,
                borderRadius: bubbleRadius,
                border: alignRight
                    ? Border.all(
                        color: AppColors.vfxIce.withValues(alpha: 0.25),
                      )
                    : Border.all(color: AppColors.border),
                boxShadow: alignRight
                    ? AppShadows.chatBubbleSelf
                    : AppShadows.chatBubble,
              ),
              child: Text(
                message.body,
                style: AppTypography.bodyMd.copyWith(
                  color: alignRight ? AppColors.onDark : AppColors.primary,
                ),
              ),
            ),
            if (message.cardKind == 'blend_source' &&
                order.serviceType.is3dFamily) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.brMd,
                  boxShadow: AppShadows.chatBubbleSelf,
                ),
                child: MmrVfxBackdrop(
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
                                    color: AppColors.onDark,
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
              ),
            ] else if (message.cardKind == '3d_revision' &&
                order.serviceType.is3dFamily) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.brMd,
                  boxShadow: AppShadows.chatBubble,
                ),
                child: AppCard(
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
              ),
            ] else if (message.cardKind == 'agreement') ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.brMd,
                  boxShadow: AppShadows.chatBubble,
                ),
                child: AppCard(
                  backgroundColor: AppColors.successSubtle,
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Icon(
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
              ),
            ] else if (message.cardKind == 'final_delivery' &&
                order.serviceType.is3dFamily) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.brMd,
                  boxShadow: AppShadows.chatBubble,
                ),
                child: AppCard(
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
              ),
            ] else if (message.proofCardTitle != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.brMd,
                  boxShadow: AppShadows.chatBubble,
                ),
                child: AppCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (order.serviceType.is3dFamily)
                        Interactive3dModelCanvas(
                          filamentName: order.specSummary,
                          modelHint: order.title,
                          height: 132,
                          badgeText: order.proofVersion,
                          stlMesh: order.revisedStlMesh,
                        )
                      else
                        ApparelMockupCanvas(
                          shirtColorName: 'Jet Black',
                          placement: 'Chest',
                          side: 'Front',
                          height: 132,
                          badgeText: order.proofVersion,
                          artworkBytes: order.customerFileBytes,
                          artworkUrl: order.customerFileUrl,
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
                      else if (!isAdminMode)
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
              ),
            ],
            const SizedBox(height: 5),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message.timestampLabel,
                  style: AppTypography.bodySm.copyWith(fontSize: 11),
                ),
                if (alignRight) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.done_all,
                    size: 13,
                    color: AppColors.accent,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
