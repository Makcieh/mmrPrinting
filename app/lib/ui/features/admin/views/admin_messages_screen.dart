import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../data/repositories/mmr_store.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_buttons.dart';
import '../../../core/widgets/app_cards.dart';
import '../../../core/widgets/app_inputs.dart';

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
                        Text('Customer messages', style: AppTypography.h2),
                        Text(
                          '${threads.length} active order threads',
                          style: AppTypography.bodySm,
                        ),
                      ],
                    ),
                  ),
                  AppButton(
                    label: 'Store',
                    tone: AppButtonTone.secondary,
                    leadingIcon: Icons.storefront_outlined,
                    expanded: false,
                    compact: true,
                    onPressed: () {
                      store.toggleStudioAdminMode(false);
                      context.go('/home');
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search customer or order ID...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              for (final order in threads) ...[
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
                      onTap: () => context.push('/chat/${order.id}'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 20,
                                backgroundColor: AppColors.primary,
                                child: Text(
                                  order.customerInitials,
                                  style: AppTypography.labelSm.copyWith(
                                    color: AppColors.surface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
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
                              onPressed: () =>
                                  context.push('/chat/${order.id}'),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
