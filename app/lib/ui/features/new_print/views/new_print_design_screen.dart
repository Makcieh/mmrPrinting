import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../domain/models/models.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_inputs.dart';
import '../../../core/widgets/app_vfx_headers.dart';

/// Screen 08: New Print — Step 2 (`New Print — Design`)
class NewPrintDesignScreen extends StatelessWidget {
  const NewPrintDesignScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final draft = store.quoteDraft;
    final matchingDesigns = store.designs.where((d) {
      if (draft.serviceType == PrintServiceType.designPolish) {
        return d.serviceType.is3dFamily;
      }
      return d.serviceType == draft.serviceType;
    }).toList();
    final isTeeMode = draft.serviceType == PrintServiceType.tshirtPrinting;
    final acceptedFiles = switch (draft.serviceType) {
      PrintServiceType.designPolish => 'BLEND, OBJ, STL, or 3MF',
      PrintServiceType.threeDPrinting => 'STL, OBJ, or 3MF',
      PrintServiceType.tshirtPrinting => 'PNG, JPG, or PDF',
    };

    return Scaffold(
      body: MobileSafeBody(
        child: Column(
          children: [
            MmrVfxHeader(
              child: AdaptivePageContainer(
                maxWidth: 960,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MmrGlassIconButton(
                      icon: Icons.arrow_back,
                      tooltip: 'Back',
                      onPressed: () =>
                          context.canPop() ? context.pop() : context.go('/print'),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    const Expanded(
                      child: AppStepProgressHeader(currentStep: 2, onDark: true),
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
                    maxWidth: 960,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Choose a design', style: AppTypography.h1),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Select a saved file or add a new one. Accepted files: $acceptedFiles.',
                          style: AppTypography.bodyMd,
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        if (matchingDesigns.isEmpty)
                          AppCard(
                            child: Column(
                              children: [
                                Icon(
                                  isTeeMode
                                      ? Icons.checkroom_outlined
                                      : Icons.view_in_ar_outlined,
                                  size: 32,
                                  color: AppColors.accent,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  isTeeMode
                                      ? 'No saved T-shirt artwork yet'
                                      : 'No saved 3D models yet',
                                  style: AppTypography.h3,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  isTeeMode
                                      ? 'Upload a 300 DPI PNG, JPG, or PDF artwork file below to continue your T-shirt quote.'
                                      : 'Upload an $acceptedFiles file below to continue your 3D print quote.',
                                  style: AppTypography.bodySm,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        else
                          AdaptiveResponsiveRows(
                            twoColumnMinWidth: 640,
                            spacing: AppSpacing.md,
                            children: [
                              for (final design in matchingDesigns)
                                AppCard(
                                  selected: draft.selectedDesignId == design.id,
                                  onTap: () => store.selectQuoteDesign(design.id),
                                  child: Row(
                                    children: [
                                      AppMediaSlot(
                                        icon: design.is3d
                                            ? Icons.view_in_ar_outlined
                                            : Icons.checkroom_outlined,
                                        caption: design.title,
                                        width: 48,
                                        height: 48,
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              design.title,
                                              style: AppTypography.h3,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${design.fileFormat} · ${design.savedAgoLabel}',
                                              style: AppTypography.bodySm,
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(
                                        draft.selectedDesignId == design.id
                                            ? Icons.radio_button_checked
                                            : Icons.radio_button_unchecked,
                                        color: draft.selectedDesignId == design.id
                                            ? AppColors.accent
                                            : AppColors.tertiary,
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        const SizedBox(height: AppSpacing.lg),

              AppButton(
                label: 'Add a file',
                tone: AppButtonTone.secondary,
                leadingIcon: Icons.add,
                onPressed: () => context.push('/print/add-file'),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton(
                label: 'Continue',
                trailingIcon: Icons.arrow_forward,
                onPressed: draft.selectedDesignId == null
                    ? null
                    : () => context.push('/print/quote'),
              ),
              const SizedBox(height: AppSpacing.sm),
              Center(
                child: Text(
                  'We confirm price and turnaround after review.',
                  style: AppTypography.bodySm,
                ),
              ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
