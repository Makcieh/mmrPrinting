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
import '../../../core/widgets/app_studio_visuals.dart';
import '../../../core/widgets/app_vfx_headers.dart';

/// Screen 12: 3D Design Preview (`Design Preview — MMR Printing`)
/// Supports inspecting both Saved Designs (`/designs/:id/preview-3d`) AND
/// live studio Blender revisions / final 3D models (`/orders/:orderId/preview-3d`).
class DesignPreview3dScreen extends StatefulWidget {
  const DesignPreview3dScreen({
    super.key,
    this.designId,
    this.orderId,
  });

  final String? designId;
  final String? orderId;

  @override
  State<DesignPreview3dScreen> createState() => _DesignPreview3dScreenState();
}

class _DesignPreview3dScreenState extends State<DesignPreview3dScreen> {
  String _selectedAngle = 'Iso';
  String _orderFilament = 'Ice Blue PLA';
  double _yawDegrees = 35;
  double _pitchDegrees = 24;

  static const _angles = ['Iso', 'Front', 'Back', 'Top'];
  static const _filaments = [
    'Ice Blue PLA',
    'Matte Charcoal',
    'Violet PLA+',
    'Slate PETG',
  ];

  void _selectAngle(String angle) {
    selectionHaptic();
    setState(() {
      _selectedAngle = angle;
      switch (angle) {
        case 'Iso':
          _yawDegrees = 35;
          _pitchDegrees = 24;
        case 'Front':
          _yawDegrees = 0;
          _pitchDegrees = 8;
        case 'Back':
          _yawDegrees = 180;
          _pitchDegrees = 8;
        default:
          _yawDegrees = 18;
          _pitchDegrees = 72;
      }
    });
  }

  Future<void> _confirmAgreement(
    BuildContext context,
    MmrStore store,
    PrintOrder order,
  ) async {
    final confirmed = await showAppConfirmDialog(
      context,
      icon: Icons.handshake_outlined,
      title: 'Approve Design Agreement?',
      message:
          'Confirm ${order.proofVersion} of ${order.title} (₱${order.pricePhp}, ${order.deliveryMode.label}). Apokon Studio will finalize and deliver your 3D model.',
      confirmLabel: 'Approve Agreement',
      confirmTone: AppButtonTone.accent,
    );
    if (!confirmed || !context.mounted) return;
    await store.approveDesignAgreement(order.id);
    if (!context.mounted) return;
    showAppToast(context, 'Design Agreement approved! Sent to studio.');
    if (context.canPop()) context.pop();
  }

  Future<void> _downloadFinalModel(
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
      ok ? 'Downloaded $fileName' : 'Could not download $fileName.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final order =
        widget.orderId != null ? store.getOrderById(widget.orderId!) : null;
    final threeDDesigns = store.designs.where((d) => d.is3d).toList();
    final design = order == null
        ? (store.getDesignById(widget.designId) ?? threeDDesigns.firstOrNull)
        : null;

    final isBlenderOrder = order?.hasBlenderWorkflow ?? false;
    final title = order?.title ?? design?.title ?? 'Custom 3D Model';
    final stlMesh = order?.revisedStlMesh ?? design?.stlMesh;
    final activeFilament =
        order != null ? _orderFilament : (design?.colorOption ?? 'Ice Blue PLA');
    final formatLabel = order != null
        ? (order.finalModelDelivered ? 'FINAL STL' : order.proofVersion)
        : (design?.fileFormat ?? 'STL');
    final dimsLabel = stlMesh?.formattedDimensions ??
        design?.dimensionsOrDpi ??
        '128 × 92 × 46 mm';
    final sizeLabel = order != null
        ? (order.revisedFileName ?? order.customerFileName ?? order.specSummary)
        : (design?.fileSizeLabel ?? '3.8 MB');

    final isWide = MediaQuery.sizeOf(context).width >= 860;

    final viewportPane = AppEntrance(
      index: 0,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Drag to rotate · $title',
                    style: AppTypography.bodySm,
                  ),
                ),
                Text(
                  '${_yawDegrees.round()}° / ${_pitchDegrees.round()}°',
                  style: AppTypography.labelSm.copyWith(
                    color: AppColors.accent,
                    fontFeatures: AppTypography.tabular,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            GestureDetector(
              onPanUpdate: (details) {
                setState(() {
                  _yawDegrees = (_yawDegrees + details.delta.dx * 0.9) % 360;
                  _pitchDegrees =
                      (_pitchDegrees + details.delta.dy * 0.5).clamp(-40, 82);
                });
              },
              child: Interactive3dModelCanvas(
                filamentName: activeFilament,
                modelHint: title,
                yawDegrees: _yawDegrees,
                pitchDegrees: _pitchDegrees,
                height: isWide ? 400 : 214,
                badgeText: stlMesh != null
                    ? '$formatLabel · ${stlMesh.triangleSummary}'
                    : formatLabel,
                stlMesh: stlMesh,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                for (final angle in _angles) ...[
                  Expanded(
                    child: AppFilterChip(
                      label: angle,
                      selected: _selectedAngle == angle,
                      onTap: () => _selectAngle(angle),
                    ),
                  ),
                  if (angle != _angles.last)
                    const SizedBox(width: AppSpacing.xs + 2),
                ],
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
                    AppStatusBadge(
                      label: order.finalModelDelivered
                          ? 'Final 3D Model'
                          : (order.agreementSigned
                              ? 'Agreed'
                              : order.proofVersion),
                      tone: (order.finalModelDelivered || order.agreementSigned)
                          ? AppBadgeTone.success
                          : AppBadgeTone.accent,
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '$formatLabel · $dimsLabel · $sizeLabel',
                style: AppTypography.bodyMd.copyWith(
                  fontFeatures: AppTypography.tabular,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Filament preview', style: AppTypography.labelMd),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final f in _filaments)
                    AppFilterChip(
                      label: f,
                      selected: activeFilament == f,
                      onTap: () {
                        if (order != null) {
                          setState(() => _orderFilament = f);
                        } else if (design != null) {
                          store.updateDesignOption(design.id, colorOption: f);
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
                  order != null
                      ? (isBlenderOrder
                          ? 'Studio Blender revision details'
                          : '3D Print proof details')
                      : 'Print details',
                  style: AppTypography.h3,
                ),
                const SizedBox(height: AppSpacing.md),
                if (order != null) ...[
                  _SpecRow(label: 'Order', value: order.orderCode),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(
                    label: isBlenderOrder ? 'Fulfillment' : 'Material / Specs',
                    value: isBlenderOrder
                        ? order.deliveryMode.label
                        : order.specSummary,
                  ),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(label: 'Dimensions', value: dimsLabel),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(label: 'Quote total', value: '₱${order.pricePhp}'),
                  if (order.proofNote.isNotEmpty) ...[
                    const Divider(height: AppSpacing.lg),
                    Text(
                      isBlenderOrder
                          ? 'Studio Blender notes'
                          : 'Studio 3D proof notes',
                      style: AppTypography.labelMd,
                    ),
                    const SizedBox(height: 4),
                    Text(order.proofNote, style: AppTypography.bodySm),
                  ],
                ] else ...[
                  _SpecRow(
                    label: 'Recommended Material',
                    value: design?.materialOrFabric ?? 'PLA+',
                  ),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(
                    label: 'Layer height',
                    value: design?.layerHeight ?? '0.20 mm',
                  ),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(
                    label: 'Infill',
                    value: design?.infill ?? '20% Gyroid',
                  ),
                  const Divider(height: AppSpacing.lg),
                  _SpecRow(
                    label: 'Est. print time',
                    value: design?.estPrintTime ?? '~3h 40m',
                  ),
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
                            ? (isBlenderOrder
                                ? (order.agreementSigned
                                    ? 'Design Agreement Confirmed'
                                    : 'Blender Polish Verified')
                                : '3D Mesh Verified for Slicing')
                            : (design?.verifiedLabel ?? 'Manifold mesh'),
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                      Text(
                        order != null
                            ? (isBlenderOrder
                                ? 'Watertight STL exported from Apokon Studio Blender'
                                : 'Checked for watertight manifold walls & clean tolerances')
                            : '${design?.verifiedSubtitle ?? 'Ready for slicing'} · ${design?.savedAgoLabel ?? 'Ready'}',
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
          if (order.finalModelDelivered)
            AppButton(
              label: 'Download final 3D model',
              tone: AppButtonTone.accent,
              leadingIcon: Icons.download_outlined,
              onPressed: () => _downloadFinalModel(context, order),
            )
          else if (isBlenderOrder &&
              !order.agreementSigned &&
              !store.isAdminMode)
            AppButton(
              label: 'Approve Design Agreement',
              tone: AppButtonTone.accent,
              leadingIcon: Icons.handshake_outlined,
              onPressed: () => _confirmAgreement(context, store, order),
            )
          else
            AppButton(
              label: store.isAdminMode
                  ? 'Back to Proof Review'
                  : 'Open Order Chat',
              leadingIcon: Icons.chat_bubble_outline,
              onPressed: () => context.canPop()
                  ? context.pop()
                  : context.push('/chat/${order.id}'),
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
            label: 'Upload 3D model',
            trailingIcon: Icons.arrow_forward,
            onPressed: () {
              store.selectQuoteService(PrintServiceType.threeDPrinting);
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
                          order != null
                              ? (isBlenderOrder
                                  ? '3D Revision Preview'
                                  : '3D Proof Preview')
                              : 'Design preview',
                          style: AppTypography.h3.copyWith(
                            color: AppColors.onDark,
                          ),
                        ),
                        Text(
                          order != null
                              ? '${order.orderCode} · ${order.proofVersion}'
                              : 'Interactive 3D model preview',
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
                    primary: viewportPane,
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
