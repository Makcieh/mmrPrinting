import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../domain/models/models.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_inputs.dart';

/// Screen 04: Customer Home (`Home — MMR Printing`)
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final user = store.currentUser;
    final customerOrders = store.customerOrders;
    final activeOrder = customerOrders.firstOrNull;
    final featuredShop = store.shopProducts.take(3).toList();

    return Scaffold(
      body: SafeArea(
        child: MobileSafeBody(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top studio header
                Row(
                  children: [
                    const MmrBrandMark(size: 36),
                    const SizedBox(width: AppSpacing.sm + 2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('MMR Printing', style: AppTypography.h3),
                          Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 13,
                                color: AppColors.secondary,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                'Apokon, Tagum City',
                                style: AppTypography.bodySm,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.chat_bubble_outline,
                      tooltip: 'Order chat',
                      badgeCount: store.totalCustomerUnreadMessages,
                      onPressed: () {
                        final targetId = activeOrder?.id ?? 'ord_0241';
                        context.push('/chat/$targetId');
                      },
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    PopupMenuButton<String>(
                      tooltip: 'Account menu',
                      onSelected: (value) {
                        if (value == 'admin') {
                          store.toggleStudioAdminMode(true);
                          context.go('/admin/orders');
                        } else if (value == 'sign_out') {
                          store.signOut();
                          context.go('/welcome');
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'admin',
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.admin_panel_settings_outlined),
                            title: Text('Switch to Admin Studio'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'sign_out',
                          child: ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.logout),
                            title: Text('Sign out'),
                          ),
                        ),
                      ],
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: AppColors.primary,
                        child: Text(
                          user?.initials ?? 'MA',
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.surface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),

                // Hero greeting & primary CTA
                Text(
                  'Hi, ${user?.firstName ?? 'Michael'}',
                  style: AppTypography.labelMd.copyWith(
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text('What will you print today?', style: AppTypography.h1),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Custom 3D parts and apparel printed locally in Tagum.',
                  style: AppTypography.bodyMd,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppButton(
                  label: 'Start a new print',
                  leadingIcon: Icons.add_box_outlined,
                  onPressed: () => context.go('/print'),
                ),
                const SizedBox(height: AppSpacing.xl),

                // Active order section
                Row(
                  children: [
                    Expanded(
                      child: Text('Active order', style: AppTypography.h2),
                    ),
                    TextButton.icon(
                      onPressed: () => context.go('/orders'),
                      icon: const Icon(Icons.receipt_long_outlined, size: 16),
                      label: Text('Your orders (${customerOrders.length})'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (activeOrder != null)
                  AppCard(
                    onTap: () => context.push('/chat/${activeOrder.id}'),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.accentSubtle,
                            borderRadius: AppRadius.brSm,
                          ),
                          child: const Icon(
                            Icons.shopping_bag_outlined,
                            color: AppColors.accent,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(activeOrder.title, style: AppTypography.h3),
                              const SizedBox(height: 2),
                              Text(
                                '${activeOrder.orderCode} · ${activeOrder.serviceType.label}',
                                style: AppTypography.bodySm,
                              ),
                            ],
                          ),
                        ),
                        AppStatusBadge.fromOrderStatus(activeOrder.status),
                        const SizedBox(width: AppSpacing.xs),
                        const Icon(
                          Icons.chevron_right,
                          color: AppColors.secondary,
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.xl),

                // Choose a service (2-column cards)
                Text('Choose a service', style: AppTypography.h2),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: AppCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        onTap: () {
                          store.selectQuoteService(
                            PrintServiceType.threeDPrinting,
                          );
                          context.go('/print');
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppMediaSlot(
                              icon: Icons.view_in_ar_outlined,
                              caption: 'STL · 3MF',
                              height: 86,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text('3D Printing', style: AppTypography.h3),
                            const SizedBox(height: 2),
                            Text('Models & parts', style: AppTypography.bodySm),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        onTap: () {
                          store.selectQuoteService(
                            PrintServiceType.tshirtPrinting,
                          );
                          context.go('/print');
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppMediaSlot(
                              icon: Icons.checkroom_outlined,
                              caption: 'DTF · Screen Print',
                              height: 86,
                              tintColor: AppColors.borderSubtle,
                              iconColor: AppColors.primary,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text('T-shirt Printing', style: AppTypography.h3),
                            const SizedBox(height: 2),
                            Text('Custom apparel', style: AppTypography.bodySm),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),

                // Ready-made designs header
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text('Ready-made designs', style: AppTypography.h2),
                          const AppStatusBadge(
                            label: 'Shop',
                            tone: AppBadgeTone.accent,
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.push('/shop'),
                      child: const Text('Browse all'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),

                // Promo card
                AppCard(
                  onTap: () => context.push('/shop'),
                  backgroundColor: AppColors.surface,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppStatusBadge(
                              label: 'No file needed',
                              tone: AppBadgeTone.success,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Anime tees & Capstone 3D kits',
                              style: AppTypography.h3,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Pick a print-ready design and order in taps.',
                              style: AppTypography.bodySm,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      const Row(
                        children: [
                          Text(
                            'Explore',
                            style: TextStyle(
                              color: AppColors.accent,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          SizedBox(width: 4),
                          Icon(
                            Icons.arrow_forward,
                            size: 16,
                            color: AppColors.accent,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                // Featured 3-card strip
                Row(
                  children: [
                    for (var i = 0; i < featuredShop.length; i++) ...[
                      Expanded(
                        child: AppCard(
                          padding: const EdgeInsets.all(AppSpacing.sm + 2),
                          onTap: () => context.push('/shop'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppMediaSlot(
                                icon: featuredShop[i].serviceType ==
                                        PrintServiceType.threeDPrinting
                                    ? Icons.view_in_ar_outlined
                                    : Icons.checkroom_outlined,
                                caption: featuredShop[i].category,
                                height: 68,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                featuredShop[i].category,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySm.copyWith(
                                  fontSize: 11,
                                  color: AppColors.accent,
                                ),
                              ),
                              Text(
                                featuredShop[i].title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelMd.copyWith(
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '₱${featuredShop[i].pricePhp}',
                                style: AppTypography.labelSm.copyWith(
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (i < featuredShop.length - 1)
                        const SizedBox(width: AppSpacing.sm),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
