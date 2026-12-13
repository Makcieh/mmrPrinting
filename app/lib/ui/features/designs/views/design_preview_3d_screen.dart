import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_inputs.dart';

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

  static const _angles = ['Iso', 'Front', 'Back', 'Top'];
  static const _filaments = [
    'Ice Blue PLA',
    'Matte Charcoal',
    'Violet PLA+',
    'Slate PETG',
  ];

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final design = store.getDesignById(widget.designId) ?? store.designs.first;

    return Scaffold(
      body: SafeArea(
        child: MobileSafeBody(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                children: [
                  AppIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/designs'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Design preview', style: AppTypography.h2),
                        Text(
                          'Interactive 3D model preview',
                          style: AppTypography.bodySm,
                        ),
                      ],
                    ),
                  ),
                  const AppStatusBadge(
                    label: 'Live canvas',
                    tone: AppBadgeTone.accent,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // 3D viewport placeholder with drag rotation state
              AppCard(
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
                          '${_yawDegrees.round()}°',
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    GestureDetector(
                      onHorizontalDragUpdate: (details) {
                        setState(() {
                          _yawDegrees = (_yawDegrees + details.delta.dx) % 360;
                        });
                      },
                      child: AppMediaSlot(
                        icon: Icons.view_in_ar_outlined,
                        caption:
                            '${design.colorOption} · $_selectedAngle (${_yawDegrees.round()}°)',
                        height: 200,
                        badgeText: design.fileFormat,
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
                              onTap: () => setState(() {
                                _selectedAngle = angle;
                                _yawDegrees = switch (angle) {
                                  'Iso' => 35,
                                  'Front' => 0,
                                  'Back' => 180,
                                  _ => 90,
                                };
                              }),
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
              const SizedBox(height: AppSpacing.lg),

              Text(design.title, style: AppTypography.h2),
              const SizedBox(height: 2),
              Text(
                '${design.fileFormat} · ${design.dimensionsOrDpi} · ${design.fileSizeLabel}',
                style: AppTypography.bodyMd,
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
                      onTap: () =>
                          store.updateDesignOption(design.id, colorOption: f),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Print details spec card
              AppCard(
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
                    _SpecRow(
                      label: 'Est. print time',
                      value: design.estPrintTime,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              // Verification badge card
              AppCard(
                backgroundColor: AppColors.successSubtle,
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      color: AppColors.success,
                    ),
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
          ),
        ),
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
          style: AppTypography.labelMd.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
