import 'package:flutter/material.dart';

import '../../../data/repositories/mmr_store.dart';
import '../theme/app_tokens.dart';
import 'app_buttons.dart';
import 'app_cards.dart';
import 'app_dialogs.dart';
import 'app_inputs.dart';

/// Modal sheet to inspect and configure live Cloudflare Workers (D1 + R2) sync.
Future<void> showBackendSyncSheet(BuildContext context) async {
  final store = MmrScope.of(context);
  final controller = TextEditingController(
    text: store.backendUrl.isEmpty ? 'http://127.0.0.1:8787' : store.backendUrl,
  );

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.xl,
          MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.xl,
        ),
        child: ListenableBuilder(
          listenable: store,
          builder: (context, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                    Expanded(
                      child: Text(
                        'Cloudflare Worker Sync',
                        style: AppTypography.h2,
                      ),
                    ),
                    AppStatusBadge(
                      label: store.isBackendConnected
                          ? 'Live D1 + R2'
                          : 'Offline demo',
                      tone: store.isBackendConnected
                          ? AppBadgeTone.success
                          : AppBadgeTone.neutral,
                      showDot: true,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Connect to your local `wrangler dev` server or deployed Cloudflare Workers URL to sync D1 orders, designs, chat, and R2 file uploads.',
                  style: AppTypography.bodySm,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppLabeledField(
                  label: 'Worker API Base URL',
                  helperText:
                      'Local default: http://127.0.0.1:8787  ·  Run `npm run dev` in `backend/`',
                  child: TextField(
                    controller: controller,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      hintText: 'https://mmr-printing-api.your-subdomain.workers.dev',
                    ),
                  ),
                ),
                if (store.lastSyncMessage != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  AppInlineAlertBanner(
                    message: store.lastSyncMessage!,
                    isWarning: !store.isBackendConnected,
                    icon: store.isBackendConnected
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_off_outlined,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Use Offline Demo',
                        tone: AppButtonTone.secondary,
                        onPressed: store.isSyncing
                            ? null
                            : () async {
                                await store.connectBackend('');
                                if (!ctx.mounted) return;
                                showAppToast(ctx, 'Switched to offline demo mode.');
                              },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppButton(
                        label: store.isSyncing ? 'Syncing...' : 'Connect & Sync',
                        tone: AppButtonTone.accent,
                        leadingIcon: Icons.sync,
                        onPressed: store.isSyncing
                            ? null
                            : () async {
                                final ok = await store
                                    .connectBackend(controller.text);
                                if (!ctx.mounted) return;
                                showAppToast(
                                  ctx,
                                  ok
                                      ? 'Connected & hydrated from Cloudflare D1!'
                                      : 'Could not reach Worker — check `npm run dev`.',
                                );
                              },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );
    },
  );
  controller.dispose();
}
