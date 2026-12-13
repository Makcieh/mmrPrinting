import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';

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
                    onPressed: () => context.canPop()
                        ? context.pop()
                        : context.go('/print/design'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  const Expanded(
                    child: AppStepProgressHeader(currentStep: 3),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Review your quote request', style: AppTypography.h1),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Check your design and quantity before opening a message.',
                style: AppTypography.bodyMd,
              ),
              const SizedBox(height: AppSpacing.lg),

              // Preview card
              AppCard(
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
                    AppMediaSlot(
                      icon: is3d
                          ? Icons.view_in_ar_outlined
                          : Icons.checkroom_outlined,
                      caption: '${design.title} ($_selectedAngle view)',
                      height: 156,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        for (final angle in _angles) ...[
                          Expanded(
                            child: AppFilterChip(
                              label: angle,
                              selected: _selectedAngle == angle,
                              onTap: () =>
                                  setState(() => _selectedAngle = angle),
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
              ),
              const SizedBox(height: AppSpacing.md),

              // Selected filament / color & Quantity stepper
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
                              child: Text(
                                '${draft.quantity}',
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
                onPressed: () =>
                    _confirmSendQuote(context, store, design.title),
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
      ),
    );
  }
}
