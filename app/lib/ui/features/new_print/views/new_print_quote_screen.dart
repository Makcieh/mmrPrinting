import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/motion/app_motion_widgets.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';
import '../../../core/widgets/app_studio_visuals.dart';
import '../../../core/widgets/app_vfx_headers.dart';

/// Screen 10: New Print — Step 3 (`New Print — Quote`)
class NewPrintQuoteScreen extends StatefulWidget {
  const NewPrintQuoteScreen({super.key});

  @override
  State<NewPrintQuoteScreen> createState() => _NewPrintQuoteScreenState();
}

class _NewPrintQuoteScreenState extends State<NewPrintQuoteScreen> {
  String _selectedAngle = 'Iso';

  static const _angles = ['Iso', 'Front', 'Back', 'Top'];

  Future<void> _confirmSendQuote(
    BuildContext context,
    MmrStore store,
    String designTitle,
  ) async {
    final qty = store.quoteDraft.quantity;
    final confirmed = await showAppConfirmDialog(
      context,
      icon: Icons.request_quote_outlined,
      title: 'Send quote request?',
      message:
          'We’ll open an order chat for $designTitle ($qty ${qty == 1 ? 'unit' : 'units'}) to confirm pricing.',
      cancelLabel: 'Edit',
      confirmLabel: 'Send request',
      confirmTone: AppButtonTone.accent,
    );
    if (!confirmed || !context.mounted) return;
    final order = await store.submitQuoteRequest();
    if (!context.mounted) return;
    showAppToast(context, 'Quote ${order.orderCode} opened in Order Chat.');
    context.go('/chat/${order.id}');
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final draft = store.quoteDraft;
    final design =
        store.getDesignById(draft.selectedDesignId) ?? store.designs.first;
    final is3d = design.is3d;

    final isWide = MediaQuery.sizeOf(context).width >= 860;

    final previewCard = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Drag to rotate', style: AppTypography.bodySm),
              AppStatusBadge(
                label: _selectedAngle,
                tone: AppBadgeTone.accent,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (is3d)
            Interactive3dModelCanvas(
              filamentName: draft.filamentOrColor,
              modelHint: design.title,
              yawDegrees: switch (_selectedAngle) {
                'Front' => 0,
                'Back' => 180,
                'Top' => 18,
                _ => 35,
              },
              pitchDegrees: _selectedAngle == 'Top' ? 72 : 24,
              height: isWide ? 320 : 164,
              badgeText: design.fileFormat,
              stlMesh: design.stlMesh,
            )
          else
            ApparelMockupCanvas(
              shirtColorName: draft.filamentOrColor,
              placement: draft.placement,
              side: _selectedAngle == 'Back' ? 'Back' : 'Front',
              height: isWide ? 320 : 164,
              badgeText: design.fileFormat,
              artworkBytes: design.previewBytes,
              artworkUrl: design.remoteFileUrl,
            ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              for (final angle in _angles) ...[
                Expanded(
                  child: AppFilterChip(
                    label: angle,
                    selected: _selectedAngle == angle,
                    onTap: () => setState(() => _selectedAngle = angle),
                  ),
                ),
                if (angle != _angles.last)
                  const SizedBox(width: AppSpacing.xs + 2),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(design.title, style: AppTypography.h3),
                    Text(
                      '${design.fileFormat} · ${design.savedAgoLabel}',
                      style: AppTypography.bodySm,
                    ),
                  ],
                ),
              ),
              AppButton(
                label: 'Full preview',
                tone: AppButtonTone.secondary,
                leadingIcon: Icons.visibility_outlined,
                expanded: false,
                compact: true,
                onPressed: () {
                  final path = is3d
                      ? '/designs/${design.id}/preview-3d'
                      : '/designs/${design.id}/preview-tee';
                  context.push(path);
                },
              ),
            ],
          ),
        ],
      ),
    );

    final summaryColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    is3d ? 'Selected filament' : 'Selected shirt',
                    style: AppTypography.labelMd,
                  ),
                  AppStatusBadge(
                    label: draft.filamentOrColor,
                    tone: AppBadgeTone.accent,
                  ),
                ],
              ),
              const Divider(height: AppSpacing.xl),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Quantity', style: AppTypography.labelMd),
                  Row(
                    children: [
                      AppIconButton(
                        icon: Icons.remove,
                        tooltip: 'Decrease',
                        onPressed: draft.quantity > 1
                            ? () => store.updateQuoteQuantity(-1)
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        child: AnimatedCount(
                          value: draft.quantity,
                          style: AppTypography.h2,
                        ),
                      ),
                      AppIconButton(
                        icon: Icons.add,
                        tooltip: 'Increase',
                        onPressed: () => store.updateQuoteQuantity(1),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: 'Draft quote message',
          tone: AppButtonTone.accent,
          trailingIcon: Icons.arrow_forward,
          onPressed: () => _confirmSendQuote(context, store, design.title),
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: Text(
            'We confirm price and turnaround after review.',
            style: AppTypography.bodySm,
          ),
        ),
      ],
    );

    return Scaffold(
      body: Column(
        children: [
          MmrVfxHeader(
            child: AdaptivePageContainer(
              maxWidth: 1060,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MmrGlassIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go('/print/design'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  const Expanded(
                    child: AppStepProgressHeader(currentStep: 3, onDark: true),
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
                  maxWidth: 1060,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Review your quote request', style: AppTypography.h1),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Check your design and quantity before opening a message.',
                        style: AppTypography.bodyMd,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AdaptiveSplitPane(
                        breakpoint: 860,
                        primaryFlex: 6,
                        secondaryFlex: 5,
                        primary: previewCard,
                        secondary: summaryColumn,
                      ),
                    ],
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
