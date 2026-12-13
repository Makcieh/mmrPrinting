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
import '../../../core/widgets/app_studio_visuals.dart';
import '../../../core/widgets/app_vfx_headers.dart';

/// Screen 06b: Individual Ready-Made Product Preview & Details (`/shop/:id`)
/// Gives customers a full high-resolution studio preview + interactive 3D or
/// apparel mockup preview, variant selectors, Print Bag controls, and direct ordering.
class ShopProductDetailScreen extends StatefulWidget {
  const ShopProductDetailScreen({super.key, required this.productId});
  final String productId;

  @override
  State<ShopProductDetailScreen> createState() =>
      _ShopProductDetailScreenState();
}

class _ShopProductDetailScreenState extends State<ShopProductDetailScreen> {
  String _previewMode = 'photo'; // 'photo' | 'interactive'
  String _selectedSize = 'L';
  String _selectedShirtColor = 'Jet Black';
  String _selectedFilament = 'Ice Blue PLA';
  String _selectedFinish = 'Standard 0.20mm';
  String _teeSide = 'Front';
  String _threeDAngle = 'Iso';
  double _yawDegrees = 35;
  double _pitchDegrees = 24;
  int _quantity = 1;

  static const _sizes = ['S', 'M', 'L', 'XL', '2XL'];
  static const _shirtColors = ['Jet Black', 'Charcoal', 'Off-White', 'Navy'];
  static const _filaments = [
    'Ice Blue PLA',
    'Matte Black PLA',
    'Slate PETG',
    'Violet PLA+',
  ];
  static const _finishes = ['Standard 0.20mm', 'Fine Detail 0.12mm'];
  static const _angles = ['Iso', 'Front', 'Back', 'Top'];

  void _selectAngle(String angle) {
    selectionHaptic();
    setState(() {
      _threeDAngle = angle;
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

  String _productDescription(ShopProduct product) {
    if (product.serviceType.is3dFamily) {
      return 'Precision 3D-printed at our Apokon, Tagum studio using high-strength ${product.materialSpec}. Inspected for clean layer lines, dimensional accuracy, and smooth finish before studio release.';
    }
    return 'Printed locally at Apokon Studio with vibrant, wash-durable ${product.materialSpec}. Pre-checked alignment and soft-hand finish ready for pickup or Tagum local delivery.';
  }

  void _openFullPhotoDialog(BuildContext context, ShopProduct product) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.vfxAbyss,
        insetPadding: const EdgeInsets.all(AppSpacing.lg),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.brLg),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.title,
                            style: AppTypography.h3.copyWith(
                              color: AppColors.surface,
                            ),
                          ),
                          Text(
                            '${product.category} · ${product.materialSpec}',
                            style: AppTypography.bodySm.copyWith(
                              color: AppColors.vfxIce,
                            ),
                          ),
                        ],
                      ),
                    ),
                    MmrGlassIconButton(
                      icon: Icons.close,
                      tooltip: 'Close preview',
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                AppMediaSlot(
                  icon: product.serviceType.is3dFamily
                      ? Icons.view_in_ar_outlined
                      : Icons.checkroom_outlined,
                  caption: product.title,
                  height: 380,
                  badgeText: '${product.category} · ₱${product.pricePhp}',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmOrderNow(
    BuildContext context,
    MmrStore store,
    ShopProduct product,
    String selectedOption,
  ) async {
    final total = product.pricePhp * _quantity;
    final confirmed = await showAppConfirmDialog(
      context,
      icon: Icons.shopping_bag_outlined,
      title: 'Order ${product.title}?',
      message:
          'Confirm $_quantity× ${product.title} ($selectedOption) for ₱$total with Apokon Studio pickup.',
      confirmLabel: 'Place order',
      confirmTone: AppButtonTone.accent,
    );
    if (!confirmed || !context.mounted) return;

    final order = await store.orderShopProductNow(
      product,
      quantity: _quantity,
      selectedOption: selectedOption,
    );
    if (!context.mounted) return;
    showAppToast(context, 'Order ${order.orderCode} placed!');
    context.go('/chat/${order.id}');
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final product = store.getShopProductById(widget.productId) ??
        store.shopProducts.first;
    final is3d = product.serviceType.is3dFamily;
    final isWide = MediaQuery.sizeOf(context).width >= 860;
    final bagItems = store.totalBagItems;
    final inBagQty = store.bagQuantities[product.id] ?? 0;
    final subtotal = product.pricePhp * _quantity;
    final selectedOption = is3d
        ? '$_selectedFilament · $_selectedFinish'
        : '$_selectedShirtColor · Size $_selectedSize';

    final related = store.shopProducts
        .where((p) => p.id != product.id)
        .take(4)
        .toList();

    final previewPane = AppEntrance(
      index: 0,
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: AppFilterChip(
                    label: 'Studio photo',
                    icon: Icons.photo_outlined,
                    selected: _previewMode == 'photo',
                    onTap: () => setState(() => _previewMode = 'photo'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppFilterChip(
                    label: is3d ? '3D view' : 'Apparel mockup',
                    icon: is3d
                        ? Icons.view_in_ar_outlined
                        : Icons.checkroom_outlined,
                    selected: _previewMode == 'interactive',
                    onTap: () => setState(() => _previewMode = 'interactive'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AnimatedSwitcher(
              duration: AppMotion.normal,
              switchInCurve: AppMotion.emphasized,
              child: _previewMode == 'photo'
                  ? GestureDetector(
                      key: ValueKey('photo_${product.id}'),
                      onTap: () => _openFullPhotoDialog(context, product),
                      child: Stack(
                        children: [
                          AppMediaSlot(
                            icon: is3d
                                ? Icons.view_in_ar_outlined
                                : Icons.checkroom_outlined,
                            caption: product.title,
                            height: isWide ? 400 : 280,
                            badgeText: product.category,
                          ),
                          Positioned(
                            right: AppSpacing.sm,
                            bottom: AppSpacing.sm,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm + 2,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.vfxAbyss.withValues(alpha: 0.78),
                                borderRadius: AppRadius.brFull,
                                border: Border.all(
                                  color: AppColors.vfxIce.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.zoom_in,
                                    size: 14,
                                    color: AppColors.vfxIce,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Tap to expand',
                                    style: AppTypography.labelSm.copyWith(
                                      color: AppColors.surface,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : is3d
                      ? Column(
                          key: ValueKey('3d_${product.id}'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GestureDetector(
                              onPanUpdate: (details) {
                                setState(() {
                                  _yawDegrees =
                                      (_yawDegrees + details.delta.dx * 0.9) %
                                          360;
                                  _pitchDegrees =
                                      (_pitchDegrees + details.delta.dy * 0.5)
                                          .clamp(-40, 82);
                                });
                              },
                              child: Interactive3dModelCanvas(
                                filamentName: _selectedFilament,
                                modelHint: product.title,
                                yawDegrees: _yawDegrees,
                                pitchDegrees: _pitchDegrees,
                                height: isWide ? 356 : 246,
                                badgeText: 'Drag to rotate · $_selectedFilament',
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                for (final angle in _angles) ...[
                                  Expanded(
                                    child: AppFilterChip(
                                      label: angle,
                                      selected: _threeDAngle == angle,
                                      onTap: () => _selectAngle(angle),
                                    ),
                                  ),
                                  if (angle != _angles.last)
                                    const SizedBox(width: AppSpacing.xs + 2),
                                ],
                              ],
                            ),
                          ],
                        )
                      : Column(
                          key: ValueKey('tee_${product.id}'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ApparelMockupCanvas(
                              shirtColorName: _selectedShirtColor,
                              placement: 'Chest',
                              side: _teeSide,
                              height: isWide ? 356 : 246,
                              badgeText: '$_teeSide · $_selectedShirtColor',
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Expanded(
                                  child: AppFilterChip(
                                    label: 'Front',
                                    selected: _teeSide == 'Front',
                                    onTap: () =>
                                        setState(() => _teeSide = 'Front'),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: AppFilterChip(
                                    label: 'Back',
                                    selected: _teeSide == 'Back',
                                    onTap: () =>
                                        setState(() => _teeSide = 'Back'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                const Icon(
                  Icons.verified_outlined,
                  size: 16,
                  color: AppColors.success,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
                Expanded(
                  child: Text(
                    'Print-ready template · Verified by Apokon Studio',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.success,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    final detailsPane = AppEntrance(
      index: 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.xs + 2,
                  runSpacing: AppSpacing.xs,
                  children: [
                    AppStatusBadge(
                      label: product.category,
                      tone: AppBadgeTone.accent,
                    ),
                    AppStatusBadge(
                      label: product.serviceType.label,
                      tone: AppBadgeTone.neutral,
                    ),
                    if (inBagQty > 0)
                      AppStatusBadge(
                        label: '$inBagQty in bag',
                        tone: AppBadgeTone.success,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(product.title, style: AppTypography.h1),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    const Icon(Icons.star, size: 16, color: AppColors.warning),
                    const SizedBox(width: 4),
                    Text(
                      '${product.rating}',
                      style: AppTypography.labelMd.copyWith(
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '(${product.reviewCount} Tagum orders) · ${product.materialSpec}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  '₱${product.pricePhp}',
                  style: AppTypography.h1.copyWith(
                    color: AppColors.accent,
                    fontFeatures: AppTypography.tabular,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _productDescription(product),
                  style: AppTypography.bodyMd,
                ),
                const Divider(height: AppSpacing.xl),

                if (is3d) ...[
                  Text('Filament & color', style: AppTypography.labelMd),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final f in _filaments)
                        AppFilterChip(
                          label: f,
                          selected: _selectedFilament == f,
                          onTap: () => setState(() => _selectedFilament = f),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text('Layer quality', style: AppTypography.labelMd),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      for (final finish in _finishes) ...[
                        Expanded(
                          child: AppFilterChip(
                            label: finish,
                            selected: _selectedFinish == finish,
                            onTap: () =>
                                setState(() => _selectedFinish = finish),
                          ),
                        ),
                        if (finish != _finishes.last)
                          const SizedBox(width: AppSpacing.sm),
                      ],
                    ],
                  ),
                ] else ...[
                  Text('Shirt size', style: AppTypography.labelMd),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      for (final s in _sizes) ...[
                        Expanded(
                          child: AppFilterChip(
                            label: s,
                            selected: _selectedSize == s,
                            onTap: () => setState(() => _selectedSize = s),
                          ),
                        ),
                        if (s != _sizes.last)
                          const SizedBox(width: AppSpacing.xs + 2),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text('Shirt color', style: AppTypography.labelMd),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final c in _shirtColors)
                        AppFilterChip(
                          label: c,
                          selected: _selectedShirtColor == c,
                          onTap: () => setState(() => _selectedShirtColor = c),
                        ),
                    ],
                  ),
                ],

                const Divider(height: AppSpacing.xl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Quantity', style: AppTypography.labelMd),
                        Text(
                          'Subtotal: ₱$subtotal',
                          style: AppTypography.bodySm.copyWith(
                            fontFeatures: AppTypography.tabular,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        AppIconButton(
                          icon: Icons.remove,
                          tooltip: 'Decrease quantity',
                          onPressed: _quantity > 1
                              ? () => setState(() => _quantity--)
                              : null,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                          ),
                          child: AnimatedCount(
                            value: _quantity,
                            style: AppTypography.h2,
                          ),
                        ),
                        AppIconButton(
                          icon: Icons.add,
                          tooltip: 'Increase quantity',
                          onPressed: _quantity < 99
                              ? () => setState(() => _quantity++)
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Add to Print Bag · ₱$subtotal',
                  tone: AppButtonTone.accent,
                  leadingIcon: Icons.shopping_bag_outlined,
                  onPressed: () async {
                    final allowed = await requireCustomerAccount(
                      context,
                      actionTitle: 'Sign up to add to your Print Bag',
                      actionMessage:
                          'Create a free account to add ${product.title} to your Print Bag and check out for Apokon pickup.',
                    );
                    if (!allowed || !context.mounted) return;
                    store.addToBagQuantity(product.id, _quantity);
                    showAppToast(
                      context,
                      'Added $_quantity× ${product.title} ($selectedOption) to Print Bag.',
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Order now · Apokon pickup',
                  leadingIcon: Icons.bolt_outlined,
                  onPressed: () async {
                    final allowed = await requireCustomerAccount(
                      context,
                      actionTitle: 'Sign up to place your order',
                      actionMessage:
                          'Create a free MMR Printing account to order ${product.title} for Apokon Studio pickup.',
                    );
                    if (!allowed || !context.mounted) return;
                    await _confirmOrderNow(
                      context,
                      store,
                      product,
                      selectedOption,
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: 'Customize or message studio',
                  tone: AppButtonTone.secondary,
                  leadingIcon: Icons.chat_bubble_outline,
                  onPressed: () async {
                    final allowed = await requireCustomerAccount(
                      context,
                      actionTitle: 'Sign up to message Apokon Studio',
                      actionMessage:
                          'Create a free account to ask about custom sizing, filament colors, or modifications for ${product.title}.',
                    );
                    if (!allowed || !context.mounted) return;
                    final firstOrderId = store.customerOrders.firstOrNull?.id;
                    if (firstOrderId == null) {
                      context.go('/print');
                      return;
                    }
                    context.push('/chat/$firstOrderId');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Studio details', style: AppTypography.h3),
                const SizedBox(height: AppSpacing.md),
                _DetailRow(label: 'Material / Spec', value: product.materialSpec),
                const Divider(height: AppSpacing.lg),
                const _DetailRow(
                  label: 'Turnaround',
                  value: '1–2 business days',
                ),
                const Divider(height: AppSpacing.lg),
                const _DetailRow(
                  label: 'Fulfillment',
                  value: 'Apokon Studio pickup · Tagum',
                ),
              ],
            ),
          ),
        ],
      ),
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
                    tooltip: 'Back to shop',
                    onPressed: () =>
                        context.canPop() ? context.pop() : context.go('/shop'),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.h3.copyWith(
                            color: AppColors.surface,
                          ),
                        ),
                        Text(
                          '${product.category} · Ready-made preview',
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.vfxIce,
                          ),
                        ),
                      ],
                    ),
                  ),
                  MmrHeaderActionPill(
                    label: '$bagItems',
                    icon: Icons.shopping_bag_outlined,
                    onPressed: () => context.go('/shop'),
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
                      AdaptiveSplitPane(
                        breakpoint: 860,
                        primaryFlex: 6,
                        secondaryFlex: 5,
                        primary: previewPane,
                        secondary: detailsPane,
                      ),
                      if (related.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xxl),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'More ready-made designs',
                              style: AppTypography.h2,
                            ),
                            TextButton(
                              onPressed: () => context.go('/shop'),
                              child: const Text('All items'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: related.length,
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 255,
                            crossAxisSpacing: AppSpacing.md,
                            mainAxisSpacing: AppSpacing.md,
                            mainAxisExtent: 220,
                          ),
                          itemBuilder: (context, index) {
                            final item = related[index];
                            return AppCard(
                              padding: const EdgeInsets.all(AppSpacing.md),
                              onTap: () => context.push('/shop/${item.id}'),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppMediaSlot(
                                    icon: item.serviceType.is3dFamily
                                        ? Icons.view_in_ar_outlined
                                        : Icons.checkroom_outlined,
                                    caption: item.title,
                                    height: 112,
                                    badgeText: item.category,
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.labelMd.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.materialSpec,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodySm,
                                  ),
                                  const Spacer(),
                                  Text(
                                    '₱${item.pricePhp}',
                                    style: AppTypography.h3.copyWith(
                                      fontFeatures: AppTypography.tabular,
                                    ),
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
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.bodyMd),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTypography.labelMd.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
