import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/layout/app_breakpoints.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_vfx_headers.dart';

/// Screen 17: Admin — Customer Messages (`Admin — Customer Messages`)
class AdminMessagesScreen extends StatefulWidget {
  const AdminMessagesScreen({super.key});

  @override
  State<AdminMessagesScreen> createState() => _AdminMessagesScreenState();
}

class _AdminMessagesScreenState extends State<AdminMessagesScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = MmrScope.of(context);
    final hasSideNav = AppBreakpoints.isMediumOrWider(context);
    final query = _searchController.text.trim().toLowerCase();

    final threads = store.allOrders.where((order) {
      final msgs = store.getMessagesForOrder(order.id);
      if (msgs.isEmpty) return false;
      if (query.isEmpty) return true;
      return order.customerName.toLowerCase().contains(query) ||
          order.orderCode.toLowerCase().contains(query) ||
          order.title.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      body: Column(
        children: [
          MmrVfxHeader(
            child: AdaptivePageContainer(
              child: Row(
                children: [
                  if (!hasSideNav) ...[
                    const MmrBrandMark(size: 36, onDark: true),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customer messages',
                          style: AppTypography.h3.copyWith(
                            color: AppColors.onDark,
                          ),
                        ),
                        Text(
                          '${threads.length} active order threads',
                          style: AppTypography.bodySm.copyWith(
                            color: AppColors.vfxIce,
                          ),
                        ),
                      ],
                    ),
                  ),
                  MmrHeaderActionPill(
                    label: 'Sign out',
                    icon: Icons.logout,
                    onPressed: () {
                      store.signOut();
                      context.go('/welcome');
                    },
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => store.syncWithBackend(),
              child: ListView(
                padding: AppBreakpoints.pagePadding(context),
              children: [
                AdaptivePageContainer(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            hintText: 'Search customer or order ID...',
                            prefixIcon: Icon(Icons.search),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      AdaptiveResponsiveRows(
                        twoColumnMinWidth: 700,
                        children: [
                          for (final order in threads)
                            Builder(
                              builder: (context) {
                                final msgs = store.getMessagesForOrder(order.id);
                                final latest = msgs.last;
                                final ctaLabel = order.unreadCount > 1
                                    ? 'Reply'
                                    : order.unreadCount == 1
                                        ? 'Open chat'
                                        : 'View';

                                return AppCard(
                                  onTap: () =>
                                      context.push('/chat/${order.id}'),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          CircleAvatar(
                                            radius: 20,
                                            backgroundColor:
                                                AppColors.primaryActionBg,
                                            child: Text(
                                              order.customerInitials,
                                              style: AppTypography.labelSm
                                                  .copyWith(
                                                color: AppColors.onDark,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: AppSpacing.md),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '${order.customerName} · ${order.orderCode}',
                                                  style: AppTypography.h3,
                                                ),
                                                Text(
                                                  '${order.lastActivityLabel} · ${order.threadTag}',
                                                  style: AppTypography.bodySm,
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (order.unreadCount > 0)
                                            AppStatusBadge(
                                              label: '${order.unreadCount} new',
                                              tone: AppBadgeTone.accent,
                                            )
                                          else
                                            const AppStatusBadge(
                                              label: 'Replied',
                                              tone: AppBadgeTone.neutral,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.sm),
                                      Text(
                                        latest.body,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.bodyMd,
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: AppButton(
                                          label: ctaLabel,
                                          tone: order.unreadCount > 0
                                              ? AppButtonTone.primary
                                              : AppButtonTone.secondary,
                                          trailingIcon: Icons.arrow_forward,
                                          expanded: false,
                                          compact: true,
                                          onPressed: () => context
                                              .push('/chat/${order.id}'),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }
}
