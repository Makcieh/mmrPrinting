import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import 'app_buttons.dart';

/// Standardized confirmation alert dialog matching the Stitch modals
/// (`Send quote request?`, `Approve Proof v2 for printing?`, `Update order status?`,
/// `Publish to Ready-Made Shop?`, `Confirm order picked up?`).
///
/// PHASE 2 (Claude Opus 5.5): Upgrade modal backdrop blur and spring entry curve here.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  String cancelLabel = 'Cancel',
  required String confirmLabel,
  AppButtonTone confirmTone = AppButtonTone.primary,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      return Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brLg,
          side: const BorderSide(color: AppColors.border),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.accentSubtle,
                    borderRadius: AppRadius.brSm,
                  ),
                  child: Icon(icon, color: AppColors.accent, size: 22),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(title, style: AppTypography.h2.copyWith(fontSize: 19)),
                const SizedBox(height: AppSpacing.sm),
                Text(message, style: AppTypography.bodyMd),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: cancelLabel,
                        tone: AppButtonTone.secondary,
                        onPressed: () => Navigator.of(ctx).pop(false),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppButton(
                        label: confirmLabel,
                        tone: confirmTone,
                        onPressed: () => Navigator.of(ctx).pop(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
  return result ?? false;
}

/// Inline status banner for proof sent, item published, pickup notified, etc.
class AppInlineAlertBanner extends StatelessWidget {
  const AppInlineAlertBanner({
    super.key,
    required this.message,
    this.icon = Icons.check_circle_outline,
    this.isWarning = false,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final IconData icon;
  final bool isWarning;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final bg = isWarning ? AppColors.warningSubtle : AppColors.successSubtle;
    final fg = isWarning ? AppColors.warning : AppColors.success;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.brSm,
        border: Border.all(color: fg.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: fg, size: 18),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.labelMd.copyWith(color: fg, fontSize: 13),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                foregroundColor: fg,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                actionLabel!,
                style: AppTypography.labelSm.copyWith(color: fg),
              ),
            ),
        ],
      ),
    );
  }
}

void showAppToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
