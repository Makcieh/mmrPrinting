import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../domain/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';

/// Screen 16: Admin — Add Shop Product (`Admin — Add Shop Product`)
class AdminShopScreen extends StatefulWidget {
  const AdminShopScreen({super.key});

  @override
  State<AdminShopScreen> createState() => _AdminShopScreenState();
}

class _AdminShopScreenState extends State<AdminShopScreen> {
  final _titleController = TextEditingController();
  final _priceController = TextEditingController();
  final _specController = TextEditingController();
  PrintServiceType _serviceType = PrintServiceType.tshirtPrinting;
  String _category = 'Anime';
  String _photoPreset = 'anime_tee';
  bool _publishedBanner = false;

  static const _teeCategories = ['Anime', 'Marvel', 'Streetwear', 'Minimalist'];
  static const _threeDCategories = [
    'Capstone',
    'DIY',
    'Desk Setup',
    'Keycaps & Tech',
  ];

  static const _photoPresets = [
    ('anime_tee', 'Anime tee', Icons.checkroom_outlined),
    ('marvel_tee', 'Marvel tee', Icons.shield_outlined),
    ('capstone_case', 'Capstone case', Icons.memory_outlined),
    ('diy_gear', 'DIY gear', Icons.settings_outlined),
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _priceController.dispose();
    _specController.dispose();
    super.dispose();
  }

  Future<void> _publishProduct(MmrStore store) async {
    final title = _titleController.text.trim();
    final price = int.tryParse(_priceController.text.trim()) ?? 0;
    if (title.isEmpty || price <= 0) {
      showAppToast(context, 'Enter a design title and valid price (₱).');
      return;
    }

    final confirmed = await showAppConfirmDialog(
      context,
      icon: Icons.publish_outlined,
      title: 'Publish to Ready-Made Shop?',
      message:
          'This item ("$title" · ₱$price) will be visible to customers in the live storefront.',
      confirmLabel: 'Publish item',
      confirmTone: AppButtonTone.accent,
    );
    if (!confirmed || !mounted) return;

    await store.publishShopProduct(
      title: title,
      serviceType: _serviceType,
      category: _category,
      pricePhp: price,
      materialSpec: _specController.text,
      photoPreset: _photoPreset,
    );
    if (!mounted) return;
    _titleController.clear();
    _priceController.clear();
    _specController.clear();
    setState(() => _publishedBanner = true);
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final categories = _serviceType == PrintServiceType.tshirtPrinting
        ? _teeCategories
        : _threeDCategories;
    if (!categories.contains(_category)) {
      _category = categories.first;
    }

    return Scaffold(
      body: SafeArea(
        child: MobileSafeBody(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Row(
                children: [
                  const MmrBrandMark(size: 36),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ready-made shop', style: AppTypography.h2),
                        Text(
                          'Add & manage catalog items',
                          style: AppTypography.bodySm,
                        ),
                      ],
                    ),
                  ),
                  AppButton(
                    label: 'View shop',
                    tone: AppButtonTone.secondary,
                    leadingIcon: Icons.visibility_outlined,
                    expanded: false,
                    compact: true,
                    onPressed: () => context.push('/shop'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Add new product', style: AppTypography.h2),
                        const AppStatusBadge(
                          label: 'Live catalog',
                          tone: AppBadgeTone.success,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    AppLabeledField(
                      label: 'Print service',
                      requiredField: true,
                      child: Row(
                        children: [
                          Expanded(
                            child: AppFilterChip(
                              label: 'T-shirt Print',
                              selected: _serviceType ==
                                  PrintServiceType.tshirtPrinting,
                              onTap: () => setState(() {
                                _serviceType = PrintServiceType.tshirtPrinting;
                                _category = _teeCategories.first;
                              }),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppFilterChip(
                              label: '3D Printing',
                              selected: _serviceType ==
                                  PrintServiceType.threeDPrinting,
                              onTap: () => setState(() {
                                _serviceType = PrintServiceType.threeDPrinting;
                                _category = _threeDCategories.first;
                              }),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    AppLabeledField(
                      label: 'Category',
                      requiredField: true,
                      child: DropdownButtonFormField<String>(
                        key: ValueKey(_serviceType),
                        initialValue: _category,
                        items: [
                          for (final c in categories)
                            DropdownMenuItem(value: c, child: Text(c)),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _category = v);
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    AppLabeledField(
                      label: 'Design title',
                      requiredField: true,
                      child: TextField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Mecha Shogun Tee',
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    Row(
                      children: [
                        Expanded(
                          child: AppLabeledField(
                            label: 'Price (₱)',
                            requiredField: true,
                            child: TextField(
                              controller: _priceController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                hintText: '399',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          flex: 2,
                          child: AppLabeledField(
                            label: 'Material / Spec',
                            child: TextField(
                              controller: _specController,
                              decoration: const InputDecoration(
                                hintText: 'DTF · Black Cotton',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    Text('Product photo', style: AppTypography.labelMd),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        for (final preset in _photoPresets) ...[
                          Expanded(
                            child: AppCard(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              selected: _photoPreset == preset.$1,
                              onTap: () =>
                                  setState(() => _photoPreset = preset.$1),
                              child: Column(
                                children: [
                                  Icon(preset.$3, size: 22),
                                  const SizedBox(height: 4),
                                  Text(
                                    preset.$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.bodySm.copyWith(
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (preset != _photoPresets.last)
                            const SizedBox(width: AppSpacing.xs + 2),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    AppButton(
                      label: 'Publish to Ready-Made Shop',
                      leadingIcon: Icons.publish_outlined,
                      onPressed: () => _publishProduct(store),
                    ),
                    if (_publishedBanner) ...[
                      const SizedBox(height: AppSpacing.md),
                      AppInlineAlertBanner(
                        message: 'Product published to the Ready-Made Shop!',
                        actionLabel: 'View',
                        onAction: () => context.push('/shop'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Published items', style: AppTypography.h2),
                  Text(
                    '${store.shopProducts.length} active',
                    style: AppTypography.bodySm,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              for (final item in store.shopProducts) ...[
                AppCard(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      AppMediaSlot(
                        icon: item.serviceType == PrintServiceType.threeDPrinting
                            ? Icons.view_in_ar_outlined
                            : Icons.checkroom_outlined,
                        caption: item.category,
                        width: 48,
                        height: 48,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title, style: AppTypography.h3),
                            Text(
                              '${item.category} · ₱${item.pricePhp}',
                              style: AppTypography.bodySm,
                            ),
                          ],
                        ),
                      ),
                      const AppStatusBadge(
                        label: 'Live',
                        tone: AppBadgeTone.success,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
