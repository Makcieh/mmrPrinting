import 'package:flutter/material.dart';

import '../../../data/repositories/mmr_store.dart';
import '../theme/app_tokens.dart';
import 'app_buttons.dart';
import 'app_cards.dart';

/// Opens the official MMR Printing Terms & Conditions modal sheet.
/// Accessible from Sign Up (required agreement), Welcome screen, sidebar, and Help menu.
Future<void> showTermsAndConditionsSheet(BuildContext context) async {
  final cfg = MmrScope.of(context).studioConfig;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (ctx) {
      return SafeArea(
        top: false,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.82,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          builder: (_, controller) => Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 660),
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: AppRadius.brFull,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      const MmrBrandMark(size: 36),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Terms & Conditions',
                              style: AppTypography.h2,
                            ),
                            Text(
                              '${cfg.studioName} · ${cfg.studioAddress}',
                              style: AppTypography.bodySm,
                            ),
                          ],
                        ),
                      ),
                      AppIconButton(
                        icon: Icons.close,
                        tooltip: 'Close',
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const _TermsSection(
                    number: '1',
                    title: 'Quotes, Proofs & Production Approval',
                    body:
                        'All custom 3D prints, T-shirt orders, and Blender 3D Design & Polish requests begin with a quote and proof review. Production starts only after you approve the studio proof or Design Agreement in Order Chat. Once approved for printing, specifications cannot be modified.',
                  ),
                  const _TermsSection(
                    number: '2',
                    title: '3D Printing Tolerances & Materials',
                    body:
                        'FDM and Resin 3D prints (PLA+, PETG, Resin) follow standard additive manufacturing tolerances (±0.2 mm to ±0.4 mm). Subtle layer lines and support touchpoints are normal characteristics of 3D-printed parts. Customers are responsible for verifying critical mechanical fit dimensions prior to proof approval.',
                  ),
                  const _TermsSection(
                    number: '3',
                    title: 'Custom T-Shirt & Apparel Printing',
                    body:
                        'Customers should submit high-resolution artwork (recommended 300 DPI PNG with transparent background or vector PDF). Slight color variance between backlit screens and physical DTF/screen-printed garments may occur. Wash printed tees inside-out in cold water and avoid direct ironing over prints.',
                  ),
                  const _TermsSection(
                    number: '4',
                    title: 'Blender 3D Design & Polish Service (.blend)',
                    body:
                        'For 3D Design & Polish orders, Apokon Studio edits and reinforces your submitted .blend or mesh file and provides rotatable 3D revision previews in Order Chat. Final 3D model delivery (.stl/.obj) occurs upon Design Agreement approval and payment confirmation. You retain ownership of your original concept; studio work covers commissioned refinement.',
                  ),
                  const _TermsSection(
                    number: '5',
                    title: 'Payment, GCash Verification & Counter Release',
                    body:
                        'Orders may be paid via verified GCash transfer or Cash at our Apokon, Tagum City studio counter. Upon pickup, customers must present their Pickup Pass QR code for Paid verification and/or allow a handover pickup photo proof for release logging.',
                  ),
                  const _TermsSection(
                    number: '6',
                    title: 'Pickup Window, Reprints & Cancellations',
                    body:
                        'Completed orders are held safely at Apokon Studio for up to 30 days. Custom-printed items are non-refundable once production begins, except in cases of verified studio print defects, for which MMR Printing will provide a free reprint.',
                  ),
                  const _TermsSection(
                    number: '7',
                    title: 'Artwork Rights & Privacy',
                    body:
                        'By uploading 3D files or apparel artwork, you confirm you have the right to print them. Uploaded design files, chat messages, and pickup verification records are used strictly to fulfill and verify your orders.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    backgroundColor: AppColors.accentSubtle,
                    child: Text(
                      'Questions about these terms? Reach ${cfg.studioName} at ${cfg.contactPhone} (${cfg.studioHours}) or via Order Chat.',
                      style: AppTypography.bodySm.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    label: 'I understand',
                    tone: AppButtonTone.accent,
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _TermsSection extends StatelessWidget {
  const _TermsSection({
    required this.number,
    required this.title,
    required this.body,
  });

  final String number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.accentSubtle,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    number,
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.accent,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.labelMd.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs + 2),
            Text(body, style: AppTypography.bodySm),
          ],
        ),
      ),
    );
  }
}
