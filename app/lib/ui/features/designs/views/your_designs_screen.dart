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

/// Screen 11: Your Designs (`Your Designs — MMR Printing`)
/// Supports both Carousel and Grid library views matching the Stitch design.
class YourDesignsScreen extends StatefulWidget {
  const YourDesignsScreen({super.key});

  @override
  State<YourDesignsScreen> createState() => _YourDesignsScreenState();
}

class _YourDesignsScreenState extends State<YourDesignsScreen> {
  bool _isGridView = false;
  String _filter = 'all';
  int _carouselIndex = 0;

  void _openPreview(BuildContext context, SavedDesign design) {
    final path = design.is3d
        ? '/designs/${design.id}/preview-3d'
        : '/designs/${design.id}/preview-tee';
    context.push(path);
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final designs = store.designs.where((d) {
      if (_filter == '3d') return d.is3d;
      if (_filter == 'tee') return !d.is3d;
      return true;
    }).toList();

    final safeIndex = designs.isEmpty
        ? 0
        : _carouselIndex.clamp(0, designs.length - 1);
    final activeDesign = designs.isEmpty ? null : designs[safeIndex];

    return Scaffold(
      body: MobileSafeBody(
        child: Column(
          children: [
            // Sticky Atmospheric VFX App Header
            MmrVfxHeader(
              child: AdaptivePageContainer(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your designs',
                            style: AppTypography.h2.copyWith(
                              color: AppColors.surface,
                            ),
                          ),
                          Text(
                            "Designs you've sent or printed",
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.vfxIce,
                            ),
                          ),
                        ],
                      ),
                    ),
                    MmrGlassIconButton(
                      icon: Icons.view_carousel_outlined,
                      tooltip: 'Carousel view',
                      active: !_isGridView,
                      onPressed: () => setState(() => _isGridView = false),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    MmrGlassIconButton(
                      icon: Icons.grid_view_outlined,
                      tooltip: 'Grid view',
                      active: _isGridView,
                      onPressed: () => setState(() => _isGridView = true),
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
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

              // Filter chips + count
              Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          AppFilterChip(
                            label: 'All files',
                            selected: _filter == 'all',
                            onTap: () => setState(() {
                              _filter = 'all';
                              _carouselIndex = 0;
                            }),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          AppFilterChip(
                            label: '3D models',
                            selected: _filter == '3d',
                            onTap: () => setState(() {
                              _filter = '3d';
                              _carouselIndex = 0;
                            }),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          AppFilterChip(
                            label: 'T-shirt art',
                            selected: _filter == 'tee',
                            onTap: () => setState(() {
                              _filter = 'tee';
                              _carouselIndex = 0;
                            }),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '${designs.length} Designs',
                    style: AppTypography.labelSm,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              if (store.isGuest)
                AppCard(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.person_add_alt_1_outlined,
                        size: 36,
                        color: AppColors.accent,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Sign up to save your designs',
                        style: AppTypography.h3,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'You are browsing as Guest. Create a free MMR Printing account to upload .blend, .stl, and tee artwork to your personal library.',
                        style: AppTypography.bodySm,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'Create free account',
                              tone: AppButtonTone.accent,
                              trailingIcon: Icons.arrow_forward,
                              onPressed: () => context.push('/sign-up'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppButton(
                              label: 'Sign in',
                              tone: AppButtonTone.secondary,
                              onPressed: () => context.push('/sign-in'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )
              else if (designs.isEmpty)
                AppCard(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.folder_open_outlined,
                        size: 32,
                        color: AppColors.secondary,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text('No saved designs yet', style: AppTypography.h3),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Upload an STL, 3MF, PNG, or PDF file to preview and reuse it in quotes.',
                        style: AppTypography.bodySm,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else if (!_isGridView && activeDesign != null) ...[
                // Carousel spotlight card with smooth card transition
                AnimatedSwitcher(
                  duration: AppMotion.normal,
                  switchInCurve: AppMotion.emphasized,
                  child: AppCard(
                    key: ValueKey(activeDesign.id),
                    onTap: () => _openPreview(context, activeDesign),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppMediaSlot(
                          icon: activeDesign.is3d
                              ? Icons.view_in_ar_outlined
                              : Icons.checkroom_outlined,
                          caption: activeDesign.title,
                          height: 196,
                          badgeText: activeDesign.isBlenderSource
                              ? 'Blender (.blend)'
                              : (activeDesign.is3d ? '3D model' : 'T-shirt art'),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(activeDesign.title, style: AppTypography.h2),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          activeDesign.specSummary,
                          style: AppTypography.bodyMd,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            AppStatusBadge(
                              label: activeDesign.materialOrFabric,
                              tone: AppBadgeTone.neutral,
                            ),
                            Text(
                              activeDesign.savedAgoLabel,
                              style: AppTypography.bodySm,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Carousel controls
                Row(
                  children: [
                    AppIconButton(
                      icon: Icons.chevron_left,
                      tooltip: 'Previous design',
                      onPressed: safeIndex > 0
                          ? () => setState(() => _carouselIndex = safeIndex - 1)
                          : null,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppIconButton(
                      icon: Icons.chevron_right,
                      tooltip: 'Next design',
                      onPressed: safeIndex < designs.length - 1
                          ? () => setState(() => _carouselIndex = safeIndex + 1)
                          : null,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppButton(
                        label: 'Preview ${activeDesign.title}',
                        trailingIcon: Icons.arrow_forward,
                        onPressed: () => _openPreview(context, activeDesign),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'Save a new design',
                  tone: AppButtonTone.secondary,
                  leadingIcon: Icons.add,
                  onPressed: () => context.push('/print/add-file'),
                ),
              ] else ...[
                // Library profile header card
                AppCard(
                  child: Row(
                    children: [
                      const MmrBrandMark(size: 40),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('MMR Print Library', style: AppTypography.h3),
                            Text(
                              '@customer · Tagum City',
                              style: AppTypography.bodySm,
                            ),
                          ],
                        ),
                      ),
                      AppIconButton(
                        icon: Icons.add,
                        tooltip: 'Add design',
                        onPressed: () => context.push('/print/add-file'),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      AppIconButton(
                        icon: Icons.chat_bubble_outline,
                        tooltip: 'Order chat',
                        onPressed: () => context.push('/chat/ord_0241'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Adaptive 2/3/4-column grid of saved designs
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: designs.length,
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 260,
                    crossAxisSpacing: AppSpacing.md,
                    mainAxisSpacing: AppSpacing.md,
                    mainAxisExtent: 214,
                  ),
                  itemBuilder: (context, index) {
                    final item = designs[index];
                    return AppCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      onTap: () => _openPreview(context, item),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppMediaSlot(
                            icon: item.is3d
                                ? Icons.view_in_ar_outlined
                                : Icons.checkroom_outlined,
                            caption: item.title,
                            height: 112,
                            badgeText: item.isBlenderSource
                                ? 'Blender'
                                : (item.is3d ? '3D model' : 'T-shirt art'),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.h3.copyWith(fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.fileFormat} · ${item.materialOrFabric}',
                            style: AppTypography.bodySm,
                          ),
                          const Spacer(),
                          Text(
                            item.savedAgoLabel,
                            style: AppTypography.bodySm.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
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
