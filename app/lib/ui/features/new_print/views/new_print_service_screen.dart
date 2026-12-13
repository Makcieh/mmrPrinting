import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../domain/models/models.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';
import '../../../core/widgets/app_vfx_headers.dart';

/// Screen 07: New Print — Step 1 (`New Print — Service`)
class NewPrintServiceScreen extends StatelessWidget {
  const NewPrintServiceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final selected = store.quoteDraft.serviceType;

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
                    if (AppBreakpoints.isCompact(context)) ...[
                      MmrGlassIconButton(
                        icon: Icons.arrow_back,
                        tooltip: 'Home',
                        onPressed: () => context.go('/home'),
                      ),
                      const SizedBox(width: AppSpacing.md),
                    ],
                    const Expanded(
                      child: AppStepProgressHeader(currentStep: 1, onDark: true),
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
                        Text('What are you printing?', style: AppTypography.h1),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Choose a service to see the files and details we need for your quote.',
                          style: AppTypography.bodyMd,
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        AdaptiveResponsiveRows(
                          twoColumnMinWidth: 640,
                          spacing: AppSpacing.md,
                          children: [
                            _ServiceChoiceCard(
                              title: '3D Printing',
                              subtitle: 'STL, OBJ, or 3MF · Ready-to-slice models',
                              icon: Icons.view_in_ar_outlined,
                              selected:
                                  selected == PrintServiceType.threeDPrinting,
                              onTap: () => store.selectQuoteService(
                                PrintServiceType.threeDPrinting,
                              ),
                            ),
                            _ServiceChoiceCard(
                              title: 'T-shirt Printing',
                              subtitle: 'PNG or PDF · Custom apparel',
                              icon: Icons.checkroom_outlined,
                              selected:
                                  selected == PrintServiceType.tshirtPrinting,
                              onTap: () => store.selectQuoteService(
                                PrintServiceType.tshirtPrinting,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _ServiceChoiceCard(
                          title: '3D Design & Polish',
                          subtitle:
                              'BLEND, OBJ, or STL · Studio Blender polish, live 3D proof & agreement',
                          icon: Icons.auto_fix_high_outlined,
                          badge: 'Send .blend',
                          selected: selected == PrintServiceType.designPolish,
                          onTap: () => store.selectQuoteService(
                            PrintServiceType.designPolish,
                          ),
                        ),
                        if (selected == PrintServiceType.designPolish) ...[
                          const SizedBox(height: AppSpacing.md),
                          AppCard(
                            backgroundColor: AppColors.accentSubtle,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'How 3D Design & Polish works',
                                  style: AppTypography.labelMd.copyWith(
                                    color: AppColors.accent,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  '1. Upload your .blend file  →  2. Admin edits & flourishes it in Blender  →  3. Inspect live 3D revision & confirm agreement in chat  →  4. Receive your final 3D model (or print at Apokon Studio).',
                                  style: AppTypography.bodySm.copyWith(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.lg),

              // Need design help card
              AppCard(
                onTap: () async {
                  final allowed = await requireCustomerAccount(
                    context,
                    actionTitle: 'Sign up to chat with studio',
                    actionMessage:
                        'Create a free MMR Printing account to message Apokon Studio about your custom print idea.',
                  );
                  if (!allowed || !context.mounted) return;
                  final orderId = store.customerOrders.firstOrNull?.id;
                  if (orderId == null) {
                    context.push('/print/add-file');
                    return;
                  }
                  context.push('/chat/$orderId');
                },
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.accentSubtle,
                        borderRadius: AppRadius.brSm,
                      ),
                      child: const Icon(
                        Icons.chat_outlined,
                        color: AppColors.accent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Need design help?', style: AppTypography.h3),
                          Text(
                            'Ask us what will work for your print.',
                            style: AppTypography.bodySm,
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward,
                      size: 18,
                      color: AppColors.secondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              AppButton(
                label: store.isGuest
                    ? 'Sign up to continue print quote'
                    : 'Choose a saved design',
                trailingIcon: Icons.arrow_forward,
                onPressed: () async {
                  final allowed = await requireCustomerAccount(
                    context,
                    actionTitle: 'Sign up to start a print quote',
                    actionMessage:
                        'Create a free account to upload .blend, .stl, or tee artwork, save designs, and request custom studio quotes.',
                  );
                  if (!allowed || !context.mounted) return;
                  context.push('/print/design');
                },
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

class _ServiceChoiceCard extends StatelessWidget {
  const _ServiceChoiceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final isBlender = icon == Icons.auto_fix_high_outlined;
    return AppCard(
      selected: selected,
      onTap: onTap,
      child: Row(
        children: [
          if (isBlender)
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.vfxAbyss, AppColors.vfxCobalt],
                ),
                borderRadius: AppRadius.brSm,
                border: Border.all(
                  color: AppColors.vfxIce.withValues(alpha: 0.35),
                ),
              ),
              child: const Icon(
                Icons.auto_fix_high_outlined,
                color: AppColors.vfxIce,
                size: 26,
              ),
            )
          else
            AppMediaSlot(
              icon: icon,
              caption: title,
              width: 58,
              height: 58,
              tintColor: selected ? AppColors.surface : AppColors.neutralBg,
            ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(title, style: AppTypography.h3),
                    if (badge != null)
                      AppStatusBadge(
                        label: badge!,
                        tone: AppBadgeTone.accent,
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTypography.bodySm),
              ],
            ),
          ),
          Icon(
            selected
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
            color: selected ? AppColors.accent : AppColors.tertiary,
          ),
        ],
      ),
    );
  }
}
