import 'package:flutter/material.dart';

import '../../../domain/models/models.dart';
import '../theme/app_tokens.dart';

enum AppBadgeTone { neutral, accent, success, warning, danger }

/// Standard bordered card container following Stitch Craft System (`rounded-md`, `1px border`, `16px padding`).
///
/// PHASE 2 (Claude Opus 5.5): Add subtle layered shadows, hover borders, and
/// staggered entrance transitions here.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.selected = false,
    this.backgroundColor,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool selected;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ??
        (selected ? AppColors.accentSubtle : AppColors.surface);
    final borderColor = selected ? AppColors.accent : AppColors.border;

    final content = AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.standardCurve,
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.brMd,
        border: Border.all(color: borderColor, width: selected ? 1.5 : 1),
      ),
      child: child,
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.brMd,
        child: content,
      ),
    );
  }
}

class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    this.tone = AppBadgeTone.neutral,
    this.icon,
  });

  factory AppStatusBadge.fromOrderStatus(OrderStatus status) {
    return switch (status) {
      OrderStatus.quoted => const AppStatusBadge(
          label: 'Quoted',
          tone: AppBadgeTone.neutral,
        ),
      OrderStatus.proofReview => const AppStatusBadge(
          label: 'Proof ready',
          tone: AppBadgeTone.warning,
        ),
      OrderStatus.printing => const AppStatusBadge(
          label: 'Printing',
          tone: AppBadgeTone.accent,
        ),
      OrderStatus.pickupReady => const AppStatusBadge(
          label: 'Pickup ready',
          tone: AppBadgeTone.success,
        ),
      OrderStatus.completed => const AppStatusBadge(
          label: 'Picked up',
          tone: AppBadgeTone.neutral,
        ),
    };
  }

  final String label;
  final AppBadgeTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      AppBadgeTone.neutral => (AppColors.borderSubtle, AppColors.secondary),
      AppBadgeTone.accent => (AppColors.accentSubtle, AppColors.accent),
      AppBadgeTone.success => (AppColors.successSubtle, AppColors.success),
      AppBadgeTone.warning => (AppColors.warningSubtle, AppColors.warning),
      AppBadgeTone.danger => (AppColors.dangerSubtle, AppColors.danger),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.brFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: AppTypography.labelSm.copyWith(color: fg, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.brSm,
      child: AnimatedContainer(
        duration: AppMotion.fast,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: AppRadius.brSm,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: selected ? AppColors.surface : AppColors.secondary,
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.labelMd.copyWith(
                  fontSize: 13,
                  color: selected ? AppColors.surface : AppColors.secondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Visual artwork / product thumbnail slot.
///
/// PHASE 2 (Claude Opus 5.5): Replace with real bundled imagery, hero transitions,
/// and interactive 3D/apparel mockup canvases.
class AppMediaSlot extends StatelessWidget {
  const AppMediaSlot({
    super.key,
    required this.icon,
    required this.caption,
    this.width,
    this.height = 88,
    this.tintColor = AppColors.accentSubtle,
    this.iconColor = AppColors.accent,
    this.badgeText,
  });

  final IconData icon;
  final String caption;
  final double? width;
  final double height;
  final Color tintColor;
  final Color iconColor;
  final String? badgeText;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: tintColor,
        borderRadius: AppRadius.brSm,
        border: Border.all(color: AppColors.border),
      ),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: height > 100 ? 36 : 24, color: iconColor),
                if (height >= 72) ...[
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm.copyWith(
                        fontSize: 10,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (badgeText != null)
            Positioned(
              top: AppSpacing.sm,
              left: AppSpacing.sm,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.surface.withValues(alpha: 0.92),
                  borderRadius: AppRadius.brFull,
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  badgeText!,
                  style: AppTypography.labelSm.copyWith(
                    fontSize: 10,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Brand mark tile for MMR Printing headers and auth screens.
class MmrBrandMark extends StatelessWidget {
  const MmrBrandMark({super.key, this.size = 36});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppRadius.brXs,
      ),
      alignment: Alignment.center,
      child: Text(
        'M',
        style: AppTypography.h3.copyWith(
          color: AppColors.surface,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.5,
        ),
      ),
    );
  }
}
