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
import '../../../core/widgets/app_studio_visuals.dart';
import '../../../core/widgets/app_vfx_headers.dart';
import '../../../core/widgets/payment_pickup_sheets.dart';

/// Screen 14: Order Chat (`Order Chat — MMR-0241`)
/// Shared cleanly by both Customer and Studio Admin roles.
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

  static const _quickRepliesAdmin = [
    'Proof uploaded — ready for your check.',
    'Here is our GCash QR for confirmation.',
    'Ready for Apokon studio pickup!',
  ];

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _send(MmrStore store, String text) async {
    if (text.trim().isEmpty) return;
    await store.sendMessage(
      widget.orderId,
      text,
      asStudio: store.isAdminMode,
    );
    _messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final order = store.getOrderById(widget.orderId) ?? store.allOrders.first;
    final messages = store.getMessagesForOrder(order.id);
    final quickReplies =
        store.isAdminMode ? _quickRepliesAdmin : _quickRepliesCustomer;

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
                    alignRight: store.isAdminMode
                        ? messages[i].isFromStudio
                        : !messages[i].isFromStudio,
                    onApproveProof: () =>
                        _confirmApproveProof(context, store, order),
                    onRequestEdit: () {
                      _messageController.text =
                          'Could we adjust the print placement slightly?';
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
                  const Icon(
                    Icons.local_mall_outlined,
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
                    onPressed: () {
                      if (store.isAdminMode) {
                        context.push('/admin/orders/${order.id}/proof');
                      } else {
                        final route = order.serviceType ==
                                PrintServiceType.threeDPrinting
                            ? '/designs/des_wave/preview-3d'
                            : '/designs/des_campus_tee/preview-tee';
                        context.push(route);
                      }
                    },
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('View proof'),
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
                            AppMediaSlot(
                              icon: order.serviceType ==
                                      PrintServiceType.threeDPrinting
                                  ? Icons.view_in_ar_outlined
                                  : Icons.checkroom_outlined,
                              caption: order.title,
                              height: 156,
                              badgeText: order.orderCode,
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            Text(order.title, style: AppTypography.h2),
                            const SizedBox(height: 2),
                            Text(
                              '${order.specSummary} · ₱${order.pricePhp}',
                              style: AppTypography.bodyMd.copyWith(
                                fontFeatures: AppTypography.tabular,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            AppOrderTrackerBar(status: order.status),
                            const Divider(height: AppSpacing.xl),
                            AppButton(
                              label: 'View proof',
                              tone: AppButtonTone.secondary,
                              leadingIcon: Icons.visibility_outlined,
                              compact: true,
                              onPressed: () {
                                if (store.isAdminMode) {
                                  context.push('/admin/orders/${order.id}/proof');
                                } else {
                                  final route = order.serviceType ==
                                          PrintServiceType.threeDPrinting
                                      ? '/designs/des_wave/preview-3d'
                                      : '/designs/des_campus_tee/preview-tee';
                                  context.push(route);
                                }
                              },
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            AppButton(
                              label: 'Pay via GCash QR',
                              tone: AppButtonTone.accent,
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
    required this.alignRight,
    required this.onApproveProof,
    required this.onRequestEdit,
  });

  final OrderMessage message;
  final bool alignRight;
  final VoidCallback onApproveProof;
  final VoidCallback onRequestEdit;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 310),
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
            if (message.proofCardTitle != null) ...[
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
