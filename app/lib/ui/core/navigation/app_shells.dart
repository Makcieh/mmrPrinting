import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../data/repositories/mmr_store.dart';
import '../layout/app_breakpoints.dart';
import '../motion/app_motion_widgets.dart';
import '../theme/app_tokens.dart';
import '../widgets/ai_assistant_sheet.dart';
import '../widgets/app_cards.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/backend_sync_sheet.dart';
import '../widgets/terms_conditions_sheet.dart';
import '../../features/admin/views/admin_studio_settings_sheet.dart';

class _NavItemSpec {
  const _NavItemSpec({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    this.badgeCount = 0,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final int badgeCount;
}

/// Adaptive Customer navigation shell:
/// - Compact (`< 640px`): Bottom `NavigationBar`
/// - Medium (`640–1023px`): Compact `84px` Atmospheric VFX left rail
/// - Expanded (`>= 1024px`): Persistent `240px` Atmospheric VFX desktop sidebar
class CustomerNavShell extends StatelessWidget {
  const CustomerNavShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    selectionHaptic();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final items = [
      const _NavItemSpec(
        label: 'Home',
        icon: Icons.home_outlined,
        selectedIcon: Icons.home,
      ),
      const _NavItemSpec(
        label: 'Print',
        icon: Icons.view_in_ar_outlined,
        selectedIcon: Icons.view_in_ar,
      ),
      _NavItemSpec(
        label: 'Orders',
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long,
        badgeCount: store.customerOrders.length,
      ),
      const _NavItemSpec(
        label: 'Designs',
        icon: Icons.folder_open_outlined,
        selectedIcon: Icons.folder_open,
      ),
    ];

    return _AdaptiveNavigationScaffold(
      navigationShell: navigationShell,
      items: items,
      isAdmin: false,
      onSelect: _onTap,
    );
  }
}

/// Adaptive Studio Admin navigation shell:
/// - Compact (`< 640px`): Bottom `NavigationBar`
/// - Medium (`640–1023px`): Compact `84px` Atmospheric VFX left rail
/// - Expanded (`>= 1024px`): Persistent `240px` Atmospheric VFX desktop sidebar
class AdminNavShell extends StatelessWidget {
  const AdminNavShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    selectionHaptic();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final unreadThreads = store.allOrders
        .where((o) => o.unreadCount > 0)
        .fold<int>(0, (sum, o) => sum + o.unreadCount);

    final items = [
      const _NavItemSpec(
        label: 'Dashboard',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard,
      ),
      _NavItemSpec(
        label: 'Orders',
        icon: Icons.receipt_long_outlined,
        selectedIcon: Icons.receipt_long,
        badgeCount: store.allOrders.length,
      ),
      const _NavItemSpec(
        label: 'Shop',
        icon: Icons.add_business_outlined,
        selectedIcon: Icons.add_business,
      ),
      _NavItemSpec(
        label: 'Messages',
        icon: Icons.forum_outlined,
        selectedIcon: Icons.forum,
        badgeCount: unreadThreads,
      ),
    ];

    return _AdaptiveNavigationScaffold(
      navigationShell: navigationShell,
      items: items,
      isAdmin: true,
      onSelect: _onTap,
    );
  }
}

class _AdaptiveNavigationScaffold extends StatelessWidget {
  const _AdaptiveNavigationScaffold({
    required this.navigationShell,
    required this.items,
    required this.isAdmin,
    required this.onSelect,
  });

  final StatefulNavigationShell navigationShell;
  final List<_NavItemSpec> items;
  final bool isAdmin;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tier = AppBreakpoints.tierForWidth(constraints.maxWidth);
        final body = FadeOnIndexChange(
          index: navigationShell.currentIndex,
          child: navigationShell,
        );

        // Mobile (< 640px): Floating rounded Stitch bottom navigation dock + AI Assistant FAB
        if (tier == AppLayoutTier.compact) {
          return Scaffold(
            extendBody: true,
            body: body,
            floatingActionButton: FloatingActionButton.small(
              heroTag: isAdmin ? 'mmr_ai_fab_admin' : 'mmr_ai_fab_customer',
              tooltip: 'MMR AI Assistant',
              backgroundColor: AppColors.accentSolid,
              foregroundColor: AppColors.onDark,
              elevation: 6,
              onPressed: () => showMmrAiAssistantSheet(context),
              child: const Icon(Icons.auto_awesome, size: 19),
            ),
            bottomNavigationBar: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: AppRadius.brXl,
                  boxShadow: AppShadows.overlay,
                ),
                child: ClipRRect(
                  borderRadius: AppRadius.brXl,
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.surface.withValues(alpha: 0.92),
                        borderRadius: AppRadius.brXl,
                        border: Border.all(
                          color: AppColors.border.withValues(alpha: 0.95),
                        ),
                      ),
                      child: NavigationBar(
                        height: 64,
                        backgroundColor: Colors.transparent,
                        elevation: 0,
                        selectedIndex: navigationShell.currentIndex,
                        onDestinationSelected: onSelect,
                        destinations: [
                          for (final item in items)
                            NavigationDestination(
                                icon: item.badgeCount > 0
                                  ? Badge.count(
                                      count: item.badgeCount,
                                      backgroundColor: AppColors.accentSolid,
                                      textColor: AppColors.onDark,
                                      child: Icon(item.icon),
                                    )
                                  : Icon(item.icon),
                              selectedIcon: item.badgeCount > 0
                                  ? Badge.count(
                                      count: item.badgeCount,
                                      backgroundColor: AppColors.accentSolid,
                                      textColor: AppColors.onDark,
                                      child: Icon(item.selectedIcon),
                                    )
                                  : Icon(item.selectedIcon),
                              label: item.label,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        // Tablet (640-1023px) & Desktop (>= 1024px): Atmospheric VFX Sidebar / Rail
        final expandedSidebar = tier == AppLayoutTier.expanded;
        return Scaffold(
          body: Row(
            children: [
              _VfxNavigationSidebar(
                expanded: expandedSidebar,
                items: items,
                selectedIndex: navigationShell.currentIndex,
                isAdmin: isAdmin,
                onSelect: onSelect,
              ),
              Expanded(child: body),
            ],
          ),
        );
      },
    );
  }
}

/// Persistent `240px` desktop sidebar / `84px` tablet rail styled strictly in
/// Stitch Craft System VFX tokens (`vfx-abyss -> vfx-cobalt` + `vfx-ice` highlights).
class _VfxNavigationSidebar extends StatelessWidget {
  const _VfxNavigationSidebar({
    required this.expanded,
    required this.items,
    required this.selectedIndex,
    required this.isAdmin,
    required this.onSelect,
  });

  final bool expanded;
  final List<_NavItemSpec> items;
  final int selectedIndex;
  final bool isAdmin;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final user = store.currentUser;
    final width = expanded
        ? AppBreakpoints.desktopSidebarWidth
        : AppBreakpoints.tabletRailWidth;

    return AnimatedContainer(
      duration: AppMotion.normal,
      curve: AppMotion.emphasized,
      width: width,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.55, 1.0],
          colors: [
            AppColors.vfxAbyss,
            Color(0xFF0D234D),
            AppColors.vfxAbyss,
          ],
        ),
        border: Border(
          right: BorderSide(color: AppColors.vfxIce.withValues(alpha: 0.16)),
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: expanded ? AppSpacing.md : AppSpacing.sm,
            vertical: AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: expanded
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.center,
            children: [
              // Brand header
              if (expanded)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: Row(
                    children: [
                      const MmrBrandMark(size: 38, onDark: true),
                      const SizedBox(width: AppSpacing.sm + 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'MMR Printing',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.labelMd.copyWith(
                                color: AppColors.onDark,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              isAdmin ? 'Admin Studio' : 'Apokon, Tagum',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.vfxIce,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                const MmrBrandMark(size: 40, onDark: true),

              const SizedBox(height: AppSpacing.lg),

              // Scrollable navigation & shortcuts (prevents overflow on short desktop windows)
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: expanded
                        ? CrossAxisAlignment.stretch
                        : CrossAxisAlignment.center,
                    children: [
                      if (expanded)
                        Padding(
                          padding: const EdgeInsets.only(
                            left: AppSpacing.sm,
                            bottom: AppSpacing.sm,
                          ),
                          child: Text(
                            isAdmin ? 'STUDIO OPS' : 'WORKSPACE',
                            style: AppTypography.labelSm.copyWith(
                              color: AppColors.onDark.withValues(alpha: 0.45),
                              fontSize: 10,
                              letterSpacing: 0.9,
                            ),
                          ),
                        ),

                      // Primary navigation items
                      for (var i = 0; i < items.length; i++) ...[
                        _SidebarNavTile(
                          expanded: expanded,
                          item: items[i],
                          selected: i == selectedIndex,
                          onTap: () => onSelect(i),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ],

                      // Quick shortcuts on desktop/tablet
                      const SizedBox(height: AppSpacing.sm),
                      Divider(
                        color: AppColors.onDark.withValues(alpha: 0.12),
                        height: AppSpacing.lg,
                      ),

                      if (!isAdmin) ...[
                        _SidebarShortcutTile(
                          expanded: expanded,
                          icon: Icons.storefront_outlined,
                          label: 'Ready-made shop',
                          onTap: () => context.push('/shop'),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        _SidebarShortcutTile(
                          expanded: expanded,
                          icon: Icons.chat_bubble_outline,
                          label: 'Order chat',
                          badgeCount: store.totalCustomerUnreadMessages,
                          onTap: () async {
                            final allowed = await requireCustomerAccount(
                              context,
                              actionTitle: 'Sign up to chat with studio',
                              actionMessage:
                                  'Create a free account to message Apokon Studio, share files, and track live proofs.',
                            );
                            if (!allowed || !context.mounted) return;
                            final first = store.customerOrders.firstOrNull;
                            if (first == null) {
                              showAppToast(
                                context,
                                'Start a print quote or ready-made order to open an order chat.',
                              );
                              context.go('/print');
                              return;
                            }
                            context.push('/chat/${first.id}');
                          },
                        ),
                      ],

                      if (isAdmin) ...[
                        _SidebarShortcutTile(
                          expanded: expanded,
                          icon: Icons.tune_outlined,
                          label: 'Studio settings',
                          onTap: () => showAdminStudioSettingsSheet(context),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ],

                      _SidebarShortcutTile(
                        expanded: expanded,
                        icon: Icons.auto_awesome,
                        label: 'MMR AI Assistant',
                        highlightIcon: true,
                        onTap: () => showMmrAiAssistantSheet(context),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _SidebarShortcutTile(
                        expanded: expanded,
                        icon: store.isDarkMode
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        label: store.isDarkMode ? 'Light mode' : 'Dark mode',
                        onTap: store.toggleThemeMode,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _SidebarShortcutTile(
                        expanded: expanded,
                        icon: Icons.description_outlined,
                        label: 'Terms & Conditions',
                        onTap: () => showTermsAndConditionsSheet(context),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _SidebarShortcutTile(
                        expanded: expanded,
                        icon: store.isBackendConnected
                            ? Icons.cloud_done_outlined
                            : Icons.cloud_sync_outlined,
                        label: store.isBackendConnected
                            ? 'Cloudflare Live'
                            : 'Cloudflare Sync',
                        highlightIcon: store.isBackendConnected,
                        onTap: () => showBackendSyncSheet(context),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.sm),

              // Guest quick sign-up action (never shows Admin Studio shortcut)
              if (store.isGuest) ...[
                _SidebarShortcutTile(
                  expanded: expanded,
                  icon: Icons.person_add_alt_1_outlined,
                  label: 'Sign up free',
                  highlightIcon: true,
                  onTap: () => context.push('/sign-up'),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],

              // User footer chip
              if (expanded)
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm + 2),
                  decoration: BoxDecoration(
                    color: AppColors.onDark.withValues(alpha: 0.08),
                    borderRadius: AppRadius.brSm,
                    border: Border.all(
                      color: AppColors.onDark.withValues(alpha: 0.14),
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.accentSolid,
                        child: Text(
                          user?.initials ?? 'G',
                          style: AppTypography.labelSm.copyWith(
                            color: AppColors.onDark,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.fullName ?? 'Guest',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.labelSm.copyWith(
                                color: AppColors.onDark,
                              ),
                            ),
                            Text(
                              user?.customerTag ?? 'Guest account',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodySm.copyWith(
                                color: AppColors.vfxIce.withValues(alpha: 0.8),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: store.isGuest ? 'Sign in' : 'Sign out',
                        iconSize: 17,
                        visualDensity: VisualDensity.compact,
                        color: AppColors.onDark.withValues(alpha: 0.7),
                        icon: Icon(
                          store.isGuest ? Icons.login : Icons.logout,
                        ),
                        onPressed: () {
                          if (store.isGuest) {
                            context.push('/sign-in');
                          } else {
                            store.signOut();
                            context.go('/welcome');
                          }
                        },
                      ),
                    ],
                  ),
                )
              else
                Tooltip(
                  message: store.isGuest ? 'Sign in' : 'Sign out',
                  child: IconButton(
                    icon: Icon(
                      store.isGuest ? Icons.login : Icons.logout,
                      size: 20,
                    ),
                    color: AppColors.onDark.withValues(alpha: 0.72),
                    onPressed: () {
                      if (store.isGuest) {
                        context.push('/sign-in');
                      } else {
                        store.signOut();
                        context.go('/welcome');
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarNavTile extends StatelessWidget {
  const _SidebarNavTile({
    required this.expanded,
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final bool expanded;
  final _NavItemSpec item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final content = AnimatedContainer(
      duration: AppMotion.fast,
      padding: EdgeInsets.symmetric(
        horizontal: expanded ? AppSpacing.md : AppSpacing.sm,
        vertical: AppSpacing.sm + 2,
      ),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.accent.withValues(alpha: 0.24)
            : Colors.transparent,
        borderRadius: AppRadius.brSm,
        border: Border.all(
          color: selected
              ? AppColors.vfxIce.withValues(alpha: 0.4)
              : Colors.transparent,
        ),
      ),
      child: expanded
          ? Row(
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 20,
                  color: selected
                      ? AppColors.vfxIce
                      : AppColors.onDark.withValues(alpha: 0.72),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMd.copyWith(
                      color: selected
                          ? AppColors.onDark
                          : AppColors.onDark.withValues(alpha: 0.78),
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (item.badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.vfxIce
                          : AppColors.onDark.withValues(alpha: 0.14),
                      borderRadius: AppRadius.brFull,
                    ),
                    child: Text(
                      '${item.badgeCount}',
                      style: AppTypography.labelSm.copyWith(
                        fontSize: 10,
                        color: selected
                            ? AppColors.vfxAbyss
                            : AppColors.onDark,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 22,
                  color: selected
                      ? AppColors.vfxIce
                      : AppColors.onDark.withValues(alpha: 0.72),
                ),
                const SizedBox(height: 3),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySm.copyWith(
                    fontSize: 10,
                    color: selected
                        ? AppColors.onDark
                        : AppColors.onDark.withValues(alpha: 0.72),
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.brSm,
        child: content,
      ),
    );
  }
}

class _SidebarShortcutTile extends StatelessWidget {
  const _SidebarShortcutTile({
    required this.expanded,
    required this.icon,
    required this.label,
    required this.onTap,
    this.badgeCount = 0,
    this.highlightIcon = false,
  });

  final bool expanded;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badgeCount;
  final bool highlightIcon;

  @override
  Widget build(BuildContext context) {
    final iconColor = highlightIcon
        ? AppColors.vfxIce
        : AppColors.onDark.withValues(alpha: 0.72);
    final inner = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: expanded ? AppSpacing.md : AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      child: expanded
          ? Row(
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyMd.copyWith(
                      color: AppColors.onDark.withValues(alpha: 0.8),
                      fontSize: 13,
                    ),
                  ),
                ),
                if (badgeCount > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentSolid,
                      borderRadius: AppRadius.brFull,
                    ),
                    child: Text(
                      '$badgeCount',
                      style: AppTypography.labelSm.copyWith(
                        fontSize: 10,
                        color: AppColors.onDark,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ),
              ],
            )
          : Tooltip(
              message: label,
              child: Icon(icon, size: 20, color: iconColor),
            ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.brSm,
        child: inner,
      ),
    );
  }
}
