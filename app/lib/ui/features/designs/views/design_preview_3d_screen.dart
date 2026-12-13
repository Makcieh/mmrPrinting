import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/motion/app_motion_widgets.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_studio_visuals.dart';
import '../../../core/widgets/app_vfx_headers.dart';

/// Screen 12: 3D Design Preview (`Design Preview — MMR Printing`)
class DesignPreview3dScreen extends StatefulWidget {
  const DesignPreview3dScreen({super.key, required this.designId});
  final String designId;

  @override
  State<DesignPreview3dScreen> createState() => _DesignPreview3dScreenState();
}

class _DesignPreview3dScreenState extends State<DesignPreview3dScreen> {
  String _selectedAngle = 'Iso';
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

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final design = store.getDesignById(widget.designId) ?? store.designs.first;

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
                    'Drag to rotate · ${design.title}',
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
                filamentName: design.colorOption,
                modelHint: design.title,
                yawDegrees: _yawDegrees,
                pitchDegrees: _pitchDegrees,
                height: isWide ? 400 : 214,
                badgeText: design.stlMesh != null
                    ? '${design.fileFormat} · ${design.stlMesh!.triangleSummary}'
                    : design.fileFormat,
                stlMesh: design.stlMesh,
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
              Text(design.title, style: AppTypography.h2),
              const SizedBox(height: 2),
              Text(
                '${design.fileFormat} · ${design.dimensionsOrDpi} · ${design.fileSizeLabel}',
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
                      selected: design.colorOption == f,
                      onTap: () => store.updateDesignOption(
                        design.id,
                        colorOption: f,
                      ),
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
                Text('Print details', style: AppTypography.h3),
                const SizedBox(height: AppSpacing.md),
                _SpecRow(
                  label: 'Recommended Material',
                  value: design.materialOrFabric,
                ),
                const Divider(height: AppSpacing.lg),
                _SpecRow(label: 'Layer height', value: design.layerHeight),
                const Divider(height: AppSpacing.lg),
                _SpecRow(label: 'Infill', value: design.infill),
                const Divider(height: AppSpacing.lg),
                _SpecRow(label: 'Est. print time', value: design.estPrintTime),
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
                const Icon(Icons.verified_outlined, color: AppColors.success),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        design.verifiedLabel,
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                      Text(
                        '${design.verifiedSubtitle} · ${design.savedAgoLabel}',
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
        AppButton(
          label: 'Use in quote request',
          trailingIcon: Icons.arrow_forward,
          onPressed: () {
            store.selectQuoteDesign(design.id);
            context.push('/print/quote');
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
                        : context.go('/designs'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Design preview',
                          style: AppTypography.h3.copyWith(
                            color: AppColors.surface,
                          ),
                        ),
                        Text(
                          'Interactive 3D model preview',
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
        Text(
          value,
          style: AppTypography.labelMd.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: AppTypography.tabular,
          ),
        ),
      ],
    );
  }
}
