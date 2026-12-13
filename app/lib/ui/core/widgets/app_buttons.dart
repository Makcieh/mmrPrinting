import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

enum AppButtonTone { primary, accent, secondary, tertiary, danger }

/// Reusable button primitive aligned to Stitch Craft System variants.
///
/// PHASE 2 (Claude Opus 5.5): Add press-scale spring animation, haptic feedback,
/// and hover elevation transitions inside this single widget.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = AppButtonTone.primary,
    this.leadingIcon,
    this.trailingIcon,
    this.expanded = true,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonTone tone;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool expanded;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    final Color bg;
    final Color fg;
    BorderSide side = BorderSide.none;

    if (disabled) {
      bg = AppColors.border;
      fg = AppColors.secondary;
    } else {
      switch (tone) {
        case AppButtonTone.primary:
          bg = AppColors.primary;
          fg = AppColors.surface;
        case AppButtonTone.accent:
          bg = AppColors.accent;
          fg = AppColors.surface;
        case AppButtonTone.secondary:
          bg = AppColors.surface;
          fg = AppColors.primary;
          side = const BorderSide(color: AppColors.border);
        case AppButtonTone.tertiary:
          bg = Colors.transparent;
          fg = AppColors.accent;
        case AppButtonTone.danger:
          bg = AppColors.dangerSubtle;
          fg = AppColors.danger;
          side = BorderSide(color: AppColors.danger.withValues(alpha: 0.25));
      }
    }

    final child = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leadingIcon != null) ...[
          Icon(leadingIcon, size: compact ? 16 : 18, color: fg),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMd.copyWith(
              color: fg,
              fontSize: compact ? 13 : 14,
            ),
          ),
        ),
        if (trailingIcon != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Icon(trailingIcon, size: compact ? 16 : 18, color: fg),
        ],
      ],
    );

    final button = ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        elevation: 0,
        shadowColor: Colors.transparent,
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: AppColors.border,
        disabledForegroundColor: AppColors.secondary,
        minimumSize: Size(0, compact ? 38 : 46),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? AppSpacing.md : AppSpacing.lg,
          vertical: compact ? AppSpacing.sm : AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.brSm,
          side: side,
        ),
      ),
      child: child,
    );

    return expanded ? SizedBox(width: double.infinity, child: button) : button;
  }
}

class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.badgeCount = 0,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    final btn = SizedBox(
      width: 40,
      height: 40,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.brSm),
        ),
        child: Icon(icon, size: 20),
      ),
    );

    final withBadge = badgeCount > 0
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              btn,
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: AppRadius.brFull,
                  ),
                  child: Text(
                    '$badgeCount',
                    style: AppTypography.labelSm.copyWith(
                      color: AppColors.surface,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
            ],
          )
        : btn;

    return tooltip == null ? withBadge : Tooltip(message: tooltip!, child: withBadge);
  }
}
