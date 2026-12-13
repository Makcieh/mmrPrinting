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
import '../../../core/widgets/app_studio_visuals.dart';
import '../../../core/widgets/app_vfx_headers.dart';

/// Screen 13: T-Shirt Design & Print Proof Preview
/// Supports BOTH Saved Designs (`/designs/:id/preview-tee`) AND
/// live Order Print Proofs & Reorder Previews (`/orders/:orderId/preview-tee`).
class DesignPreviewTeeScreen extends StatefulWidget {
  const DesignPreviewTeeScreen({
    super.key,
    this.designId,
    this.orderId,
  });

  final String? designId;
  final String? orderId;

  @override
  State<DesignPreviewTeeScreen> createState() => _DesignPreviewTeeScreenState();
}

class _DesignPreviewTeeScreenState extends State<DesignPreviewTeeScreen> {
  String _side = 'Front';
  String _orderPlacement = 'Chest';
  String _orderShirtColor = 'Jet Black';
  bool _initializedOrderOpts = false;

  static const _placements = ['Chest', 'Full', 'Back'];
  static const _shirtColors = ['Jet Black', 'Off-White', 'Charcoal', 'Navy'];

  String _inferShirtColor(String spec) {
    final lower = spec.toLowerCase();
    if (lower.contains('off-white') || lower.contains('white')) {
      return 'Off-White';
    }
    if (lower.contains('charcoal')) return 'Charcoal';
    if (lower.contains('navy')) return 'Navy';
    return 'Jet Black';
  }

  String _inferPlacement(String spec) {
    final lower = spec.toLowerCase();
    if (lower.contains('back')) return 'Back';
    if (lower.contains('full')) return 'Full';
    return 'Chest';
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
          'Confirm the apparel placement and shirt color for ${order.title} (${order.orderCode}). Once approved, Apokon Studio queues your shirt for heat pressing.',
      confirmLabel: 'Approve proof',
      confirmTone: AppButtonTone.accent,
    );
    if (!approved || !context.mounted) return;
    await store.approveCustomerProof(order.id);
    if (!context.mounted) return;
    showAppToast(context, 'Print proof approved! Queued for printing.');
    if (context.canPop()) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final order =
        widget.orderId != null ? store.getOrderById(widget.orderId!) : null;
    final matchingTeeDesigns = store.designs.where((d) => !d.is3d).toList();
    final design = order == null
        ? (store.getDesignById(widget.designId) ?? matchingTeeDesigns.firstOrNull)
        : null;

    if (order != null && !_initializedOrderOpts) {
      _orderShirtColor = _inferShirtColor(order.specSummary);
      _orderPlacement = _inferPlacement(order.specSummary);
      _side = _orderPlacement == 'Back' ? 'Back' : 'Front';
      _initializedOrderOpts = true;
    }

    final title = order?.title ?? design?.title ?? 'Custom T-Shirt Print';
    final placement = order != null ? _orderPlacement : (design?.placement ?? 'Chest');
    final shirtColor =
        order != null ? _orderShirtColor : (design?.colorOption ?? 'Jet Black');
    final fileFormat = order != null
        ? (order.customerFileName?.split('.').last.toUpperCase() ?? 'PNG')
        : (design?.fileFormat ?? 'PNG');
    final dpiLabel = order != null
        ? '${order.orderCode} · ${order.specSummary}'
        : (design?.dimensionsOrDpi ?? '300 DPI · Transparent background');
    final artworkBytes = order?.customerFileBytes ?? design?.previewBytes;
    final artworkUrl = order?.customerFileUrl ?? design?.remoteFileUrl;

    final isWide = MediaQuery.sizeOf(context).width >= 860;

    final mockupPane = AppEntrance(
      index: 0,
      child: AppCard(
        child: Column(
          children: [
            AnimatedSwitcher(
              duration: AppMotion.normal,
              switchInCurve: AppMotion.emphasized,
              child: ApparelMockupCanvas(
                key: ValueKey('$_side-$placement-$shirtColor'),
                shirtColorName: shirtColor,
                placement: placement,
                side: _side,
                height: isWide ? 400 : 220,
                badgeText: order != null
                    ? '${order.proofVersion} · Apparel Proof'
                    : '300 DPI Mockup',
                artworkBytes: artworkBytes,
                artworkUrl: artworkUrl,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: AppFilterChip(
                    label: 'Front',
                    selected: _side == 'Front',
                    onTap: () => setState(() => _side = 'Front'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppFilterChip(
                    label: 'Back',
                    selected: _side == 'Back',
                    onTap: () => setState(() => _side = 'Back'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    final inspectorPane = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppEntrance(
          index: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(title, style: AppTypography.h2),
                  if (order != null)
                    AppStatusBadge.fromOrderStatus(order.status),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '$fileFormat · $dpiLabel',
                style: AppTypography.bodyMd,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Placement', style: AppTypography.labelMd),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  for (final p in _placements) ...[
                    Expanded(
                      child: AppFilterChip(
                        label: p,
                        selected: placement == p,
                        onTap: () {
                          if (order != null) {
                            setState(() {
                              _orderPlacement = p;
                              _side = p == 'Back' ? 'Back' : 'Front';
                            });
                          } else if (design != null) {
                            store.updateDesignOption(design.id, placement: p);
                            setState(
                              () => _side = p == 'Back' ? 'Back' : 'Front',
                            );
                          }
                        },
                      ),
                    ),
                    if (p != _placements.last)
                      const SizedBox(width: AppSpacing.sm),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Shirt color', style: AppTypography.labelMd),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final color in _shirtColors)
                    AppFilterChip(
                      label: color,
                      selected: shirtColor == color,
                      onTap: () {
                        if (order != null) {
                          setState(() => _orderShirtColor = color);
                        } else if (design != null) {
                          store.updateDesignOption(
                            design.id,
                            colorOption: color,
                          );
                        }
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppEntrance(
          index: 2,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order != null ? 'T-Shirt proof details' : 'Print details',
                  style: AppTypography.h3,
                ),
                const SizedBox(height: AppSpacing.md),
                if (order != null) ...[
                  _SpecRow(label: 'Order', value: order.orderCode),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(label: 'Specs', value: order.specSummary),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(label: 'Quantity', value: '${order.quantity}'),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(label: 'Total', value: '₱${order.pricePhp}'),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(label: 'Print Method', value: 'DTF Transfer · 300 DPI'),
                  if (order.proofNote.isNotEmpty) ...[
                    const Divider(height: AppSpacing.lg),
                    Text('Studio proof notes', style: AppTypography.labelMd),
                    const SizedBox(height: 4),
                    Text(order.proofNote, style: AppTypography.bodySm),
                  ],
                ] else ...[
                  _SpecRow(
                    label: 'Recommended Method',
                    value: design?.printMethod ?? 'DTF Transfer',
                  ),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(
                    label: 'Print size',
                    value: design?.printSize ?? '10 × 10 cm',
                  ),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(
                    label: 'Fabric',
                    value: design?.materialOrFabric ?? '100% Cotton',
                  ),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(label: 'Shirt color', value: shirtColor),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppEntrance(
          index: 3,
          child: AppCard(
            backgroundColor: AppColors.successSubtle,
            child: Row(
              children: [
                Icon(Icons.verified_outlined, color: AppColors.success),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order != null
                            ? 'Studio Apparel Proof Ready'
                            : (design?.verifiedLabel ?? 'High-res artwork'),
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                      Text(
                        order != null
                            ? 'Checked for 300 DPI crispness & centered chest/back placement'
                            : '${design?.verifiedSubtitle ?? '300 DPI · Ready for print'} · ${design?.savedAgoLabel ?? 'Ready'}',
                        style: AppTypography.bodySm,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        if (order != null) ...[
          if (order.status == OrderStatus.proofReview && !store.isAdminMode) ...[
            AppButton(
              label: 'Approve T-Shirt proof for printing',
              tone: AppButtonTone.accent,
              leadingIcon: Icons.check_circle_outline,
              onPressed: () => _confirmApproveProof(context, store, order),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          AppButton(
            label: 'Open Order Chat',
            tone: order.status == OrderStatus.proofReview && !store.isAdminMode
                ? AppButtonTone.secondary
                : AppButtonTone.primary,
            leadingIcon: Icons.chat_bubble_outline,
            onPressed: () => context.push('/chat/${order.id}'),
          ),
        ] else if (design != null)
          AppButton(
            label: 'Use in quote request',
            trailingIcon: Icons.arrow_forward,
            onPressed: () {
              store.selectQuoteDesign(design.id);
              context.push('/print/quote');
            },
          )
        else
          AppButton(
            label: 'Upload T-Shirt artwork',
            trailingIcon: Icons.arrow_forward,
            onPressed: () {
              store.selectQuoteService(PrintServiceType.tshirtPrinting);
              context.push('/print/add-file');
            },
          ),
      ],
    );

    return Scaffold(
      body: Column(
        children: [
          MmrVfxHeader(
            child: AdaptivePageContainer(
              child: Row(
                children: [
                  MmrGlassIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go(order != null ? '/orders' : '/designs'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order != null ? 'T-Shirt proof preview' : 'Design preview',
                          style: AppTypography.h3.copyWith(
                            color: AppColors.onDark,
                          ),
                        ),
                        Text(
                          order != null
                              ? '${order.orderCode} · ${order.proofVersion}'
                              : 'Apparel print mockup',
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.vfxIce,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm + 2,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.vfxIce.withValues(alpha: 0.16),
                      borderRadius: AppRadius.brFull,
                      border: Border.all(
                        color: AppColors.vfxIce.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Text(
                      'Live canvas',
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.vfxIce,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: AppBreakpoints.pagePadding(context),
              children: [
                AdaptivePageContainer(
                  child: AdaptiveSplitPane(
                    breakpoint: 860,
                    primaryFlex: 6,
                    secondaryFlex: 4,
                    primary: mockupPane,
                    secondary: inspectorPane,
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

class _SpecRow extends StatelessWidget {
  const _SpecRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.bodyMd),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTypography.labelMd.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: AppTypography.tabular,
            ),
          ),
        ),
      ],
    );
  }
}
