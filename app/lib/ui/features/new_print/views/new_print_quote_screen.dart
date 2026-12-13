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

/// Screen 10: New Print — Step 3 (`New Print — Quote`)
class NewPrintQuoteScreen extends StatefulWidget {
  const NewPrintQuoteScreen({super.key});

  @override
  State<NewPrintQuoteScreen> createState() => _NewPrintQuoteScreenState();
}

class _NewPrintQuoteScreenState extends State<NewPrintQuoteScreen> {
  String _selectedAngle = 'Iso';
  String _selectedTeeSide = 'Front';

  static const _angles = ['Iso', 'Front', 'Back', 'Top'];
  static const _teeSides = ['Front', 'Back'];

  Future<void> _confirmSendQuote(
    BuildContext context,
    MmrStore store,
    String designTitle,
  ) async {
    final allowed = await requireCustomerAccount(
      context,
      actionTitle: 'Sign up to send your quote request',
      actionMessage:
          'Create a free MMR Printing account to submit quotes and receive live proofs in Order Chat.',
    );
    if (!allowed || !context.mounted) return;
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
    final matchingDesigns = store.designs.where((d) {
      if (draft.serviceType == PrintServiceType.designPolish) {
        return d.serviceType.is3dFamily;
      }
      return d.serviceType == draft.serviceType;
    }).toList();
    final design = store.getDesignById(draft.selectedDesignId) ??
        matchingDesigns.firstOrNull;
    final isPolish = draft.serviceType == PrintServiceType.designPolish;
    final is3d = draft.serviceType.is3dFamily;
    final showBlendStudioCard =
        isPolish && (design == null || design.stlMesh == null);
    final isDigitalOnly =
        isPolish && draft.deliveryMode == DesignDeliveryMode.digitalOnly;
    final designTitle = design?.title ??
        (isPolish
            ? 'Custom Blender Model'
            : (is3d ? 'Custom 3D Model' : 'Custom T-Shirt Print'));
    final designFormat = design?.fileFormat ??
        (isPolish ? 'BLEND' : (is3d ? 'STL' : 'PNG'));
    final designSize = design?.fileSizeLabel ?? '3.8 MB';
    final designSavedAgo = design?.savedAgoLabel ?? 'Ready for quote';

    final isWide = MediaQuery.sizeOf(context).width >= 860;

    final previewCard = AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showBlendStudioCard)
            MmrVfxBackdrop(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.vfxIce.withValues(alpha: 0.16),
                          borderRadius: AppRadius.brSm,
                          border: Border.all(
                            color: AppColors.vfxIce.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Icon(
                          Icons.auto_fix_high_outlined,
                          color: AppColors.vfxIce,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              design?.rawFileName ?? '$designTitle.blend',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.h3.copyWith(
                                color: AppColors.onDark,
                              ),
                            ),
                            Text(
                              'Blender Source · $designSize',
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.vfxIce,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Our studio will open your .blend file in Blender, apply your requested polish & fixes, and send a rotatable 3D revision right in Order Chat for your Design Agreement.',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.onDark.withValues(alpha: 0.86),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  is3d ? '3D model view angle' : 'Apparel mockup view',
                  style: AppTypography.bodySm,
                ),
                AppStatusBadge(
                  label: is3d ? _selectedAngle : _selectedTeeSide,
                  tone: AppBadgeTone.accent,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            if (is3d)
              Interactive3dModelCanvas(
                filamentName: draft.filamentOrColor,
                modelHint: designTitle,
                yawDegrees: switch (_selectedAngle) {
                  'Front' => 0,
                  'Back' => 180,
                  'Top' => 18,
                  _ => 35,
                },
                pitchDegrees: _selectedAngle == 'Top' ? 72 : 24,
                height: isWide ? 320 : 164,
                badgeText: designFormat,
                stlMesh: design?.stlMesh,
              )
            else
              ApparelMockupCanvas(
                shirtColorName: draft.filamentOrColor,
                placement: draft.placement.isEmpty ? 'Chest' : draft.placement,
                side: _selectedTeeSide,
                height: isWide ? 320 : 164,
                badgeText: designFormat,
                artworkBytes: design?.previewBytes,
                artworkUrl: design?.remoteFileUrl,
              ),
            const SizedBox(height: AppSpacing.md),
            if (is3d)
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
              )
            else
              Row(
                children: [
                  for (final side in _teeSides) ...[
                    Expanded(
                      child: AppFilterChip(
                        label: side,
                        selected: _selectedTeeSide == side,
                        onTap: () => setState(() => _selectedTeeSide = side),
                      ),
                    ),
                    if (side != _teeSides.last)
                      const SizedBox(width: AppSpacing.sm),
                  ],
                ],
              ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(designTitle, style: AppTypography.h3),
                    Text(
                      '$designFormat · $designSavedAgo',
                      style: AppTypography.bodySm,
                    ),
                  ],
                ),
              ),
              if (!showBlendStudioCard && design != null)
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isPolish) ...[
                Text('Fulfillment option', style: AppTypography.labelMd),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    for (final dm in DesignDeliveryMode.values) ...[
                      Expanded(
                        child: AppFilterChip(
                          label: dm.label,
                          selected: draft.deliveryMode == dm,
                          onTap: () => store.updateQuoteDeliveryMode(dm),
                        ),
                      ),
                      if (dm != DesignDeliveryMode.values.last)
                        const SizedBox(width: AppSpacing.sm),
                    ],
                  ],
                ),
                const Divider(height: AppSpacing.xl),
                Text('Requested polish goals', style: AppTypography.labelMd),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs + 2,
                  runSpacing: AppSpacing.xs + 2,
                  children: [
                    for (final goal in draft.polishGoals)
                      AppStatusBadge(label: goal, tone: AppBadgeTone.accent),
                  ],
                ),
                const Divider(height: AppSpacing.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Estimated total', style: AppTypography.labelMd),
                    Text(
                      isDigitalOnly
                          ? '₱350 · Digital 3D'
                          : '₱${549 * draft.quantity} · Polish + Print',
                      style: AppTypography.h3.copyWith(
                        color: AppColors.accent,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ],
                ),
                if (!isDigitalOnly) const Divider(height: AppSpacing.xl),
              ],
              if (!isDigitalOnly) ...[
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
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppButton(
          label: 'Draft quote message',
          tone: AppButtonTone.accent,
          trailingIcon: Icons.arrow_forward,
          onPressed: () => _confirmSendQuote(context, store, designTitle),
        ),
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: Text(
            isPolish
                ? 'Studio sends a live 3D proof in chat before final payment or printing.'
                : 'We confirm price and turnaround after review.',
            textAlign: TextAlign.center,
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
