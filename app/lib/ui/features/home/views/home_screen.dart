import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../../domain/models/models.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/motion/app_motion_widgets.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/ai_assistant_sheet.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_dialogs.dart';
import '../../../core/widgets/app_inputs.dart';
import '../../../core/widgets/app_studio_visuals.dart';
import '../../../core/widgets/app_vfx_headers.dart';
import '../../../core/widgets/backend_sync_sheet.dart';
import '../../../core/widgets/social_promo_widgets.dart';
import '../../../core/widgets/terms_conditions_sheet.dart';

/// Screen 04: Customer Home (`Home — MMR Printing`)
/// Adapts between Stitch stacked mobile flow (`< 840px`) and a 2-column
/// desktop studio dashboard (`>= 840px`) inside the 240px VFX sidebar shell.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final user = store.currentUser;
    final customerOrders = store.customerOrders;
    final activeOrder = customerOrders.firstOrNull;
    final featuredShop = store.shopProducts.take(3).toList();
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    final showMobileTopIdentity = AppBreakpoints.isCompact(context);

    Widget buildActiveOrderSection() {
      if (store.isGuest) {
        return AppEntrance(
          index: 0,
          child: AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.vfxAbyss, AppColors.vfxCobalt],
                        ),
                        borderRadius: AppRadius.brSm,
                      ),
                      child: const Icon(
                        Icons.person_add_alt_1_outlined,
                        color: AppColors.vfxIce,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Browsing as Guest', style: AppTypography.h3),
                          Text(
                            'Sign up free to save files & place orders',
                            style: AppTypography.bodySm,
                          ),
                        ],
                      ),
                    ),
                    const AppStatusBadge(
                      label: 'Guest',
                      tone: AppBadgeTone.accent,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Create a free MMR Printing account to upload .blend or .stl files, order from the ready-made shop, track live proofs, and chat with Apokon Studio.',
                  style: AppTypography.bodySm,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Sign up free',
                        tone: AppButtonTone.accent,
                        trailingIcon: Icons.arrow_forward,
                        compact: true,
                        onPressed: () => context.push('/sign-up'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppButton(
                        label: 'Sign in',
                        tone: AppButtonTone.secondary,
                        compact: true,
                        onPressed: () => context.push('/sign-in'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Active order', style: AppTypography.h2)),
              TextButton.icon(
                onPressed: () => context.go('/orders'),
                icon: const Icon(Icons.receipt_long_outlined, size: 16),
                label: Text('Your orders (${customerOrders.length})'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (activeOrder == null)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('No active orders yet', style: AppTypography.h3),
                  const SizedBox(height: 4),
                  Text(
                    'Start a custom 3D print, Blender polish, or ready-made tee order to track it live here.',
                    style: AppTypography.bodySm,
                  ),
                ],
              ),
            )
          else
            AppEntrance(
              index: 0,
              child: AppCard(
                onTap: () => context.push('/chat/${activeOrder.id}'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppMediaSlot(
                          icon: activeOrder.serviceType.is3dFamily
                              ? Icons.view_in_ar_outlined
                              : Icons.checkroom_outlined,
                          caption: activeOrder.title,
                          width: 48,
                          height: 48,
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
                        Icon(
                          Icons.chevron_right,
                          color: AppColors.secondary,
                        ),
                      ],
                    ),
                    if (isWide) ...[
                      const SizedBox(height: AppSpacing.md),
                      AppOrderTrackerBar(status: activeOrder.status),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        label: 'Open order chat & proof',
                        tone: AppButtonTone.secondary,
                        leadingIcon: Icons.chat_bubble_outline,
                        compact: true,
                        onPressed: () =>
                            context.push('/chat/${activeOrder.id}'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      );
    }

    Widget buildQuickActionsCard() {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Quick studio actions', style: AppTypography.h3),
            const SizedBox(height: AppSpacing.xs),
            Text(
              store.isGuest
                  ? 'Sign up to upload files, preview saved models, or message Apokon Studio.'
                  : 'Jump straight to uploading a file, previewing saved models, or messaging Apokon Studio.',
              style: AppTypography.bodySm,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Upload STL / BLEND / PNG file',
              tone: AppButtonTone.secondary,
              leadingIcon: Icons.upload_file_outlined,
              compact: true,
              onPressed: () async {
                final allowed = await requireCustomerAccount(
                  context,
                  actionTitle: 'Sign up to upload design files',
                  actionMessage:
                      'Create a free MMR Printing account to upload .blend, .stl, or tee artwork and request studio quotes.',
                );
                if (!allowed || !context.mounted) return;
                context.push('/print/add-file');
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: store.isGuest
                  ? 'Saved designs (Sign up)'
                  : 'Open saved designs (${store.designs.length})',
              tone: AppButtonTone.secondary,
              leadingIcon: Icons.folder_open_outlined,
              compact: true,
              onPressed: () => context.go('/designs'),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Ask MMR AI Assistant',
              tone: AppButtonTone.accent,
              leadingIcon: Icons.auto_awesome,
              compact: true,
              onPressed: () => showMmrAiAssistantSheet(context),
            ),
          ],
        ),
      );
    }

    Widget buildServicesAndShopColumn() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Choose a service', style: AppTypography.h2),
          const SizedBox(height: AppSpacing.md),
          AppEntrance(
            index: 1,
            child: Row(
              children: [
                Expanded(
                  child: AppCard(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    onTap: () {
                      store.selectQuoteService(PrintServiceType.threeDPrinting);
                      context.go('/print');
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppMediaSlot(
                          icon: Icons.view_in_ar_outlined,
                          caption: 'STL · 3MF',
                          height: isWide ? 116 : 86,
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
                      store.selectQuoteService(PrintServiceType.tshirtPrinting);
                      context.go('/print');
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppMediaSlot(
                          icon: Icons.checkroom_outlined,
                          caption: 'DTF · Screen Print',
                          height: isWide ? 116 : 86,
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
          ),
          const SizedBox(height: AppSpacing.md),

          // 3D Design & Polish (.blend studio refinement) card
          AppEntrance(
            index: 2,
            child: AppCard(
              onTap: () {
                store.selectQuoteService(PrintServiceType.designPolish);
                context.go('/print');
              },
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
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
                      size: 24,
                    ),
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
                            Text('3D Design & Polish', style: AppTypography.h3),
                            const AppStatusBadge(
                              label: 'Send .blend',
                              tone: AppBadgeTone.accent,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Send your .blend or rough 3D model — we polish it in Blender, send a live 3D proof, and deliver or print it.',
                          style: AppTypography.bodySm,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Icon(
                    Icons.arrow_forward,
                    size: 18,
                    color: AppColors.accent,
                  ),
                ],
              ),
            ),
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

          // Promo card (grounded VFX studio gradient backdrop)
          AppEntrance(
            index: 2,
            child: Pressable(
              pressedScale: AppMotion.pressScaleCard,
              child: GestureDetector(
                onTap: () {
                  selectionHaptic();
                  context.push('/shop');
                },
                child: MmrVfxBackdrop(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm + 2,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.vfxIce.withValues(alpha: 0.16),
                                borderRadius: AppRadius.brFull,
                                border: Border.all(
                                  color:
                                      AppColors.vfxIce.withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                'No file needed',
                                style: AppTypography.labelSm.copyWith(
                                  color: AppColors.vfxIce,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Anime tees & Capstone 3D kits',
                              style: AppTypography.h3.copyWith(
                                color: AppColors.onDark,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Pick a print-ready design and order in taps.',
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.onDark.withValues(alpha: 0.78),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Row(
                        children: [
                          Text(
                            'Explore',
                            style: AppTypography.labelMd.copyWith(
                              color: AppColors.vfxIce,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward,
                            size: 16,
                            color: AppColors.vfxIce,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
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
                    onTap: () => context.push('/shop/${featuredShop[i].id}'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppMediaSlot(
                          icon: featuredShop[i].serviceType ==
                                  PrintServiceType.threeDPrinting
                              ? Icons.view_in_ar_outlined
                              : Icons.checkroom_outlined,
                          caption: featuredShop[i].title,
                          height: isWide ? 102 : 68,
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
                          style: AppTypography.labelMd.copyWith(fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '₱${featuredShop[i].pricePhp}',
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.primary,
                            fontFeatures: AppTypography.tabular,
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
      );
    }

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Full-bleed Atmospheric VFX Header + Hero Zone
            MmrVfxHeroZone(
              padding: EdgeInsets.symmetric(
                horizontal: isWide ? AppSpacing.xxl : AppSpacing.lg,
                vertical: isWide ? AppSpacing.xl : AppSpacing.lg,
              ),
              child: AdaptivePageContainer(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (showMobileTopIdentity) ...[
                      Row(
                        children: [
                          const MmrBrandMark(size: 36, onDark: true),
                          const SizedBox(width: AppSpacing.sm + 2),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'MMR Printing',
                                  style: AppTypography.labelMd.copyWith(
                                    color: AppColors.onDark,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 13,
                                      color: AppColors.vfxIce,
                                    ),
                                    const SizedBox(width: 3),
                                    Flexible(
                                      child: Text(
                                        'Apokon, Tagum City',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.bodySm.copyWith(
                                          color: AppColors.vfxIce,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          MmrHeaderActionPill(
                            label: 'Chat',
                            icon: Icons.chat_bubble,
                            accent: true,
                            badgeCount: store.totalCustomerUnreadMessages,
                            onPressed: () async {
                              final allowed = await requireCustomerAccount(
                                context,
                                actionTitle: 'Sign up to chat with studio',
                                actionMessage:
                                    'Create a free account to message Apokon Studio and review custom print proofs.',
                              );
                              if (!allowed || !context.mounted) return;
                              final targetId = activeOrder?.id;
                              if (targetId == null) {
                                showAppToast(
                                  context,
                                  'Start a print quote or ready-made order to chat about it.',
                                );
                                context.go('/print');
                                return;
                              }
                              context.push('/chat/$targetId');
                            },
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          PopupMenuButton<String>(
                            tooltip: 'Account menu',
                            onSelected: (value) {
                              if (value == 'theme') {
                                store.toggleThemeMode();
                              } else if (value == 'ai') {
                                showMmrAiAssistantSheet(context);
                              } else if (value == 'terms') {
                                showTermsAndConditionsSheet(context);
                              } else if (value == 'sync') {
                                showBackendSyncSheet(context);
                              } else if (value == 'sign_up') {
                                context.push('/sign-up');
                              } else if (value == 'sign_in') {
                                context.push('/sign-in');
                              } else if (value == 'sign_out') {
                                store.signOut();
                                context.go('/welcome');
                              }
                            },
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'theme',
                                child: ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(
                                    store.isDarkMode
                                        ? Icons.light_mode_outlined
                                        : Icons.dark_mode_outlined,
                                  ),
                                  title: Text(
                                    store.isDarkMode
                                        ? 'Light Mode'
                                        : 'Dark Mode',
                                  ),
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'ai',
                                child: ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(Icons.auto_awesome),
                                  title: Text('MMR AI Assistant'),
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'terms',
                                child: ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(Icons.description_outlined),
                                  title: Text('Terms & Conditions'),
                                ),
                              ),
                              if (store.isGuest) ...[
                                const PopupMenuItem(
                                  value: 'sign_up',
                                  child: ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    leading:
                                        Icon(Icons.person_add_alt_1_outlined),
                                    title: Text('Create free account'),
                                  ),
                                ),
                                const PopupMenuItem(
                                  value: 'sign_in',
                                  child: ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(Icons.login),
                                    title: Text('Sign in'),
                                  ),
                                ),
                              ],
                              PopupMenuItem(
                                value: 'sync',
                                child: ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: Icon(
                                    store.isBackendConnected
                                        ? Icons.cloud_done_outlined
                                        : Icons.cloud_sync_outlined,
                                  ),
                                  title: Text(
                                    store.isBackendConnected
                                        ? 'Cloudflare Sync (Live)'
                                        : 'Cloudflare Sync',
                                  ),
                                ),
                              ),
                              if (!store.isGuest)
                                const PopupMenuItem(
                                  value: 'sign_out',
                                  child: ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(Icons.logout),
                                    title: Text('Sign out'),
                                  ),
                                ),
                            ],
                            child: Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: AppColors.onDark.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color:
                                      AppColors.onDark.withValues(alpha: 0.28),
                                ),
                              ),
                              child: Text(
                                user?.initials ?? 'G',
                                style: AppTypography.labelSm.copyWith(
                                  color: AppColors.onDark,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],

                    // Adaptive Hero Row: horizontal on desktop/tablet, stacked on mobile
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  store.isGuest
                                      ? 'WELCOME, GUEST · APOKON, TAGUM CITY'
                                      : 'HI, ${(user?.firstName ?? 'Guest').toUpperCase()} · APOKON, TAGUM CITY',
                                  style: AppTypography.labelSm.copyWith(
                                    color: AppColors.vfxIce,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'What will you print today?',
                                  style: AppTypography.h1.copyWith(
                                    color: AppColors.onDark,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  'Custom 3D parts and apparel printed locally in Tagum.',
                                  style: AppTypography.bodyMd.copyWith(
                                    color: AppColors.onDark
                                        .withValues(alpha: 0.85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xl),
                          AppButton(
                            label: 'Start a new print',
                            tone: AppButtonTone.secondary,
                            leadingIcon: Icons.add_box_outlined,
                            trailingIcon: Icons.arrow_forward,
                            expanded: false,
                            onPressed: () => context.go('/print'),
                          ),
                        ],
                      )
                    else ...[
                      Text(
                        store.isGuest
                            ? 'WELCOME, GUEST'
                            : 'HI, ${(user?.firstName ?? 'Guest').toUpperCase()}',
                        style: AppTypography.labelSm.copyWith(
                          color: AppColors.vfxIce,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'What will you print today?',
                        style: AppTypography.h1.copyWith(
                          color: AppColors.onDark,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Custom 3D parts and apparel printed locally in Tagum.',
                        style: AppTypography.bodyMd.copyWith(
                          color: AppColors.onDark.withValues(alpha: 0.85),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppButton(
                        label: 'Start a new print',
                        tone: AppButtonTone.secondary,
                        leadingIcon: Icons.add_box_outlined,
                        trailingIcon: Icons.arrow_forward,
                        onPressed: () => context.go('/print'),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Adaptive Main Dashboard Body
            AdaptivePageContainer(
              padding: AppBreakpoints.pagePadding(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isWide)
                    AdaptiveSplitPane(
                      breakpoint: 720,
                      primaryFlex: 7,
                      secondaryFlex: 5,
                      primary: buildServicesAndShopColumn(),
                      secondary: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          buildActiveOrderSection(),
                          const SizedBox(height: AppSpacing.lg),
                          buildQuickActionsCard(),
                          const SizedBox(height: AppSpacing.lg),
                          const SocialMediaPromoCard(),
                        ],
                      ),
                    )
                  else ...[
                    buildActiveOrderSection(),
                    const SizedBox(height: AppSpacing.xl),
                    buildServicesAndShopColumn(),
                    const SizedBox(height: AppSpacing.xl),
                    const SocialMediaPromoCard(),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => showTermsAndConditionsSheet(context),
                      icon: const Icon(Icons.description_outlined, size: 15),
                      label: const Text('MMR Printing Terms & Conditions'),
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
