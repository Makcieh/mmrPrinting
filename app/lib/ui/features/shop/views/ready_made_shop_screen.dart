import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../domain/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';

/// Screen 06: Ready-Made Designs Shop (`Ready-Made Designs — MMR Printing`)
class ReadyMadeShopScreen extends StatefulWidget {
  const ReadyMadeShopScreen({super.key});

  @override
  State<ReadyMadeShopScreen> createState() => _ReadyMadeShopScreenState();
}

class _ReadyMadeShopScreenState extends State<ReadyMadeShopScreen> {
  final _searchController = TextEditingController();
  String _serviceFilter = 'all';
  String _categoryFilter = 'All designs';

  static const _categories = [
    'All designs',
    'Anime',
    'Marvel',
    'Streetwear',
    'Minimalist',
    'Capstone',
    'DIY',
    'Desk Setup',
    'Keycaps & Tech',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final query = _searchController.text.trim().toLowerCase();

    final products = store.shopProducts.where((p) {
      if (_serviceFilter == 'tshirt' &&
          p.serviceType != PrintServiceType.tshirtPrinting) {
        return false;
      }
      if (_serviceFilter == '3d' &&
          p.serviceType != PrintServiceType.threeDPrinting) {
        return false;
      }
      if (_categoryFilter != 'All designs' && p.category != _categoryFilter) {
        return false;
      }
      if (query.isNotEmpty &&
          !p.title.toLowerCase().contains(query) &&
          !p.category.toLowerCase().contains(query) &&
          !p.materialSpec.toLowerCase().contains(query)) {
        return false;
      }
      return true;
    }).toList();

    final bagItems = store.totalBagItems;
    final bagTotal = store.totalBagPricePhp;

    return Scaffold(
      body: SafeArea(
        child: MobileSafeBody(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    // Header
                    Row(
                      children: [
                        AppIconButton(
                          icon: Icons.arrow_back,
                          tooltip: 'Back',
                          onPressed: () =>
                              context.canPop() ? context.pop() : context.go('/home'),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Ready-made shop', style: AppTypography.h2),
                              Text(
                                'Tees & 3D prints ready to order',
                                style: AppTypography.bodySm,
                              ),
                            ],
                          ),
                        ),
                        AppIconButton(
                          icon: Icons.shopping_bag_outlined,
                          tooltip: 'Bag',
                          badgeCount: bagItems,
                          onPressed: bagItems == 0
                              ? null
                              : () => _confirmCheckout(context, store),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Search
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'Search anime tees, capstone cases...',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Service tabs
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          AppFilterChip(
                            label: 'All',
                            selected: _serviceFilter == 'all',
                            onTap: () =>
                                setState(() => _serviceFilter = 'all'),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          AppFilterChip(
                            label: 'T-shirt Print',
                            selected: _serviceFilter == 'tshirt',
                            onTap: () =>
                                setState(() => _serviceFilter = 'tshirt'),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          AppFilterChip(
                            label: '3D Printing',
                            selected: _serviceFilter == '3d',
                            onTap: () =>
                                setState(() => _serviceFilter = '3d'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),

                    // Category horizontal chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final cat in _categories) ...[
                            AppFilterChip(
                              label: cat,
                              selected: _categoryFilter == cat,
                              onTap: () =>
                                  setState(() => _categoryFilter = cat),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Tagum pickup promo card
                    AppCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const AppStatusBadge(
                                  label: 'Tagum Pickup Ready',
                                  tone: AppBadgeTone.accent,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Print-ready templates',
                                  style: AppTypography.h3,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Pick a design, choose size or filament, and order in taps.',
                                  style: AppTypography.bodySm,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          const Icon(
                            Icons.local_mall_outlined,
                            size: 28,
                            color: AppColors.accent,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Catalog', style: AppTypography.h2),
                        Text(
                          '${products.length} items',
                          style: AppTypography.bodySm,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    if (products.isEmpty)
                      AppCard(
                        child: Column(
                          children: [
                            const Icon(
                              Icons.inventory_2_outlined,
                              size: 32,
                              color: AppColors.secondary,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text('No matching designs', style: AppTypography.h3),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Try another category or upload your own print file.',
                              style: AppTypography.bodySm,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: products.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: AppSpacing.md,
                          mainAxisSpacing: AppSpacing.md,
                          childAspectRatio: 0.72,
                        ),
                        itemBuilder: (context, index) {
                          final item = products[index];
                          final qtyInBag = store.bagQuantities[item.id] ?? 0;
                          return _ProductCard(
                            product: item,
                            quantityInBag: qtyInBag,
                            onAdd: () => store.addToBag(item.id),
                            onDecrement: () => store.decrementFromBag(item.id),
                          );
                        },
                      ),
                  ],
                ),
              ),

              // Floating checkout bar when bag has items
              if (bagItems > 0)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: const BoxDecoration(
                    color: AppColors.surface,
                    border: Border(top: BorderSide(color: AppColors.border)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$bagItems ${bagItems == 1 ? 'item' : 'items'} · ₱$bagTotal',
                              style: AppTypography.h3,
                            ),
                            Text(
                              'Ready for Tagum pickup or delivery',
                              style: AppTypography.bodySm,
                            ),
                          ],
                        ),
                      ),
                      AppButton(
                        label: 'Checkout',
                        tone: AppButtonTone.accent,
                        trailingIcon: Icons.arrow_forward,
                        expanded: false,
                        onPressed: () => _confirmCheckout(context, store),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmCheckout(BuildContext context, MmrStore store) async {
    final confirmed = await showAppConfirmDialog(
      context,
      icon: Icons.shopping_bag_outlined,
      title: 'Place ready-made order?',
      message:
          'Confirm ${store.totalBagItems} item(s) for ₱${store.totalBagPricePhp} with Apokon studio pickup.',
      confirmLabel: 'Place order',
      confirmTone: AppButtonTone.accent,
    );
    if (!confirmed || !context.mounted) return;
    final order = await store.checkoutBag();
    if (!context.mounted || order == null) return;
    showAppToast(context, 'Order ${order.orderCode} placed!');
    context.go('/orders');
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.quantityInBag,
    required this.onAdd,
    required this.onDecrement,
  });

  final ShopProduct product;
  final int quantityInBag;
  final VoidCallback onAdd;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppMediaSlot(
            icon: product.serviceType == PrintServiceType.threeDPrinting
                ? Icons.view_in_ar_outlined
                : Icons.checkroom_outlined,
            caption: product.materialSpec,
            height: 92,
            badgeText: product.category,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            product.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMd.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            product.materialSpec,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySm,
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              const Icon(Icons.star, size: 13, color: AppColors.warning),
              const SizedBox(width: 2),
              Text(
                '${product.rating} (${product.reviewCount})',
                style: AppTypography.bodySm.copyWith(fontSize: 11),
              ),
            ],
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('₱${product.pricePhp}', style: AppTypography.h3),
              if (quantityInBag == 0)
                AppButton(
                  label: 'Bag',
                  leadingIcon: Icons.add,
                  expanded: false,
                  compact: true,
                  onPressed: onAdd,
                )
              else
                Row(
                  children: [
                    InkWell(
                      onTap: onDecrement,
                      borderRadius: AppRadius.brXs,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: AppRadius.brXs,
                        ),
                        child: const Icon(Icons.remove, size: 14),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text('$quantityInBag', style: AppTypography.labelMd),
                    ),
                    InkWell(
                      onTap: onAdd,
                      borderRadius: AppRadius.brXs,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: AppRadius.brXs,
                        ),
                        child: const Icon(
                          Icons.add,
                          size: 14,
                          color: AppColors.surface,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}
