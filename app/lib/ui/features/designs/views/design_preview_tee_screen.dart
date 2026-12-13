import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_inputs.dart';

/// Screen 13: T-Shirt Design Preview (`T-Shirt Design Preview — MMR Printing`)
class DesignPreviewTeeScreen extends StatefulWidget {
  const DesignPreviewTeeScreen({super.key, required this.designId});
  final String designId;

  @override
  State<DesignPreviewTeeScreen> createState() => _DesignPreviewTeeScreenState();
}

class _DesignPreviewTeeScreenState extends State<DesignPreviewTeeScreen> {
  String _side = 'Front';

  static const _placements = ['Chest', 'Full', 'Back'];
  static const _shirtColors = ['Jet Black', 'Off-White', 'Charcoal', 'Navy'];

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final design = store.getDesignById(widget.designId) ?? store.designs[1];
    final placement = design.placement ?? 'Chest';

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
                          'Apparel print mockup',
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

              // Mockup viewport
              AppCard(
                child: Column(
                  children: [
                    AppMediaSlot(
                      icon: Icons.checkroom_outlined,
                      caption:
                          '$_side view · $placement print · ${design.colorOption}',
                      height: 210,
                      tintColor: AppColors.borderSubtle,
                      iconColor: AppColors.primary,
                      badgeText: '300 DPI Mockup',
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
              const SizedBox(height: AppSpacing.lg),

              Text(design.title, style: AppTypography.h2),
              const SizedBox(height: 2),
              Text(
                '${design.fileFormat} · ${design.dimensionsOrDpi}',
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
                        onTap: () => store.updateDesignOption(
                          design.id,
                          placement: p,
                        ),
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
                      selected: design.colorOption == color,
                      onTap: () => store.updateDesignOption(
                        design.id,
                        colorOption: color,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Print details', style: AppTypography.h3),
                    const SizedBox(height: AppSpacing.md),
                    _SpecRow(
                      label: 'Recommended Method',
                      value: design.printMethod,
                    ),
                    const Divider(height: AppSpacing.lg),
                    _SpecRow(label: 'Print size', value: design.printSize),
                    const Divider(height: AppSpacing.lg),
                    _SpecRow(label: 'Fabric', value: design.materialOrFabric),
                    const Divider(height: AppSpacing.lg),
                    _SpecRow(label: 'Shirt color', value: design.colorOption),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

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
