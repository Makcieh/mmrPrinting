import 'dart:ui';

import 'package:flutter/material.dart';

import '../motion/app_motion_widgets.dart';
import '../theme/app_tokens.dart';
import 'app_buttons.dart';

/// Confirmation modal dialog matching Stitch Craft System specs with subtle
/// backdrop blur and emphasized scale+fade entry animation.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required IconData icon,
  required String title,
  required String message,
  String cancelLabel = 'Cancel',
  required String confirmLabel,
  AppButtonTone confirmTone = AppButtonTone.primary,
}) async {
  final reduce = AppMotion.reduceMotion(context);
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.vfxAbyss.withValues(alpha: 0.42),
    transitionDuration: reduce ? Duration.zero : AppMotion.normal,
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 368),
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.xl),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.brLg,
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppShadows.overlay,
                ),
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
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Icon(icon, color: AppColors.accent, size: 22),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(title, style: AppTypography.h2.copyWith(fontSize: 20)),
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
          ),
        ),
      );
    },
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      if (reduce) return child;
      final curved = CurvedAnimation(
        parent: animation,
        curve: AppMotion.emphasized,
        reverseCurve: AppMotion.exit,
      );
      return BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 4 * curved.value,
          sigmaY: 4 * curved.value,
        ),
        child: FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
  return result ?? false;
}

/// Inline status banner with smooth reveal for proof sent, item published,
/// and counter release confirmation.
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

    return AppEntrance(
      offsetY: 8,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadius.brSm,
          border: Border.all(color: fg.withValues(alpha: 0.28)),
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
      ),
    );
  }
}

void showAppToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
