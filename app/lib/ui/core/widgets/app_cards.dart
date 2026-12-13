import 'package:flutter/material.dart';

import '../../../domain/models/models.dart';
import '../motion/app_motion_widgets.dart';
import '../theme/app_tokens.dart';
import 'app_studio_visuals.dart';

enum AppBadgeTone { neutral, accent, success, warning, danger }

/// Stitch Craft System card primitive: `rounded-md` (16px), crisp 1px border,
/// subtle grounded shadow (`0 1px 2px rgba(15, 23, 42, 0.04)`), interactive hover
/// elevation, and tactile press feedback when tappable.
class AppCard extends StatefulWidget {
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
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null;
    final bg = widget.backgroundColor ??
        (widget.selected ? AppColors.accentSubtle : AppColors.surface);
    final borderColor = widget.selected
        ? AppColors.accent
        : (_hovered && interactive ? AppColors.borderStrong : AppColors.border);

    final shadows = widget.selected
        ? AppShadows.cardHover
        : (_hovered && interactive ? AppShadows.cardHover : AppShadows.card);

    final decorated = AnimatedContainer(
      duration: AppMotion.fast,
      curve: AppMotion.standardCurve,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.brMd,
        border: Border.all(
          color: borderColor,
          width: widget.selected ? 1.5 : 1,
        ),
        boxShadow: shadows,
      ),
      child: widget.child,
    );

    if (!interactive) return decorated;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Pressable(
        pressedScale: AppMotion.pressScaleCard,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              selectionHaptic();
              widget.onTap?.call();
            },
            borderRadius: AppRadius.brMd,
            child: decorated,
          ),
        ),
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
    this.showDot = false,
  });

  factory AppStatusBadge.fromOrderStatus(OrderStatus status) {
    return switch (status) {
      OrderStatus.quoted => const AppStatusBadge(
          label: 'Quoted',
          tone: AppBadgeTone.neutral,
          showDot: true,
        ),
      OrderStatus.proofReview => const AppStatusBadge(
          label: 'Proof ready',
          tone: AppBadgeTone.warning,
          showDot: true,
        ),
      OrderStatus.printing => const AppStatusBadge(
          label: 'Printing',
          tone: AppBadgeTone.accent,
          showDot: true,
        ),
      OrderStatus.pickupReady => const AppStatusBadge(
          label: 'Pickup ready',
          tone: AppBadgeTone.success,
          showDot: true,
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
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      AppBadgeTone.neutral => (AppColors.borderSubtle, AppColors.secondary),
      AppBadgeTone.accent => (AppColors.accentSubtle, AppColors.accent),
      AppBadgeTone.success => (AppColors.successSubtle, AppColors.success),
      AppBadgeTone.warning => (AppColors.warningSubtle, AppColors.warning),
      AppBadgeTone.danger => (AppColors.dangerSubtle, AppColors.danger),
    };

    return AnimatedContainer(
      duration: AppMotion.fast,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.brFull,
        border: Border.all(color: fg.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot && icon == null) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.labelSm.copyWith(
                color: fg,
                fontSize: 11,
                fontFeatures: AppTypography.tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AppFilterChip extends StatefulWidget {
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
  State<AppFilterChip> createState() => _AppFilterChipState();
}

class _AppFilterChipState extends State<AppFilterChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.selected
        ? AppColors.primaryActionBg
        : (_hovered ? AppColors.neutralBg : AppColors.surface);
    final borderColor = widget.selected
        ? AppColors.primaryActionBg
        : (_hovered ? AppColors.borderStrong : AppColors.border);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Pressable(
        pressedScale: AppMotion.pressScaleButton,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () {
              selectionHaptic();
              widget.onTap();
            },
            borderRadius: AppRadius.brSm,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              curve: AppMotion.standardCurve,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: AppRadius.brSm,
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (widget.icon != null) ...[
                    Icon(
                      widget.icon,
                      size: 15,
                      color: widget.selected
                          ? AppColors.onDark
                          : AppColors.secondary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Flexible(
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(
                        fontSize: 13,
                        fontWeight:
                            widget.selected ? FontWeight.w600 : FontWeight.w500,
                        color: widget.selected
                            ? AppColors.onDark
                            : AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Studio artwork / product preview slot.
///
/// Renders extracted real Google Stitch studio product photography when a
/// matching product/design asset exists, with crisp CAD 3D and apparel mockups
/// as fallback for custom user uploads.
class AppMediaSlot extends StatelessWidget {
  const AppMediaSlot({
    super.key,
    required this.icon,
    required this.caption,
    this.width,
    this.height = 88,
    this.tintColor,
    this.iconColor,
    this.badgeText,
    this.assetPath,
  });

  final IconData icon;
  final String caption;
  final double? width;
  final double height;
  final Color? tintColor;
  final Color? iconColor;
  final String? badgeText;
  final String? assetPath;

  bool get _is3d => icon == Icons.view_in_ar_outlined || icon == Icons.view_in_ar;
  bool get _isApparel =>
      icon == Icons.checkroom_outlined || icon == Icons.checkroom;

  String? _resolveAssetPath() {
    if (assetPath != null) return assetPath;
    final key = '$caption ${badgeText ?? ''}'.toLowerCase();
    if (key.contains('cyber') || key.contains('ronin') || key.contains('anime')) {
      return 'assets/images/products/cyber_ronin_tee.jpg';
    }
    if (key.contains('stark') || key.contains('marvel')) {
      return 'assets/images/products/stark_crest_tee.jpg';
    }
    if (key.contains('iot') ||
        key.contains('sensor') ||
        key.contains('capstone') ||
        key.contains('enclosure')) {
      return 'assets/images/products/iot_sensor_case.jpg';
    }
    if (key.contains('gear') || key.contains('diy')) {
      return 'assets/images/products/planetary_gear_kit.jpg';
    }
    if (key.contains('tagum') || key.contains('streetwear')) {
      return 'assets/images/products/tagum_grid_tee.jpg';
    }
    if (key.contains('campus') ||
        key.contains('ridge') ||
        key.contains('minimalist') ||
        key.contains('dtf') ||
        key.contains('t-shirt printing')) {
      return 'assets/images/products/ridge_campus_tee.jpg';
    }
    if (key.contains('wave') ||
        key.contains('organizer') ||
        key.contains('desk') ||
        key.contains('3d printing') ||
        key.contains('stl')) {
      return 'assets/images/products/wave_organizer.jpg';
    }
    if (key.contains('keycap') || key.contains('resin') || key.contains('3mf')) {
      return 'assets/images/products/artisan_keycaps.jpg';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final resolvedAsset = _resolveAssetPath();
    final isCompactThumb = (width != null && width! <= 64) || height <= 64;

    if (resolvedAsset != null) {
      return ClipRRect(
        borderRadius: AppRadius.brSm,
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: AppRadius.brSm,
            border: Border.all(color: AppColors.border),
            color: AppColors.borderSubtle,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                resolvedAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Center(
                  child: Icon(
                    icon,
                    size: isCompactThumb ? 22 : 30,
                    color: _is3d ? AppColors.accent : AppColors.primary,
                  ),
                ),
              ),
              if (badgeText != null && !isCompactThumb)
                Positioned(
                  top: AppSpacing.sm,
                  left: AppSpacing.sm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.vfxAbyss.withValues(alpha: 0.78),
                      borderRadius: AppRadius.brFull,
                      border: Border.all(
                        color: AppColors.onDark.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Text(
                      badgeText!,
                      style: AppTypography.labelSm.copyWith(
                        fontSize: 10,
                        color: AppColors.onDark,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    // Compact square thumbnails (order cards, admin rows)
    if (isCompactThumb) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          borderRadius: AppRadius.brSm,
          border: Border.all(
            color: _is3d
                ? AppColors.vfxCobalt.withValues(alpha: 0.35)
                : AppColors.border,
          ),
          gradient: _is3d
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.vfxAbyss, AppColors.vfxCobalt],
                )
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: AppColors.isDark
                      ? const [Color(0xFF1E293B), Color(0xFF0F172A)]
                      : const [Color(0xFFF8FAFC), Color(0xFFE2E8F0)],
                ),
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: 24,
          color: _is3d ? AppColors.vfxIce : AppColors.primary,
        ),
      );
    }

    // Rich 3D CAD studio thumbnail
    if (_is3d) {
      return SizedBox(
        width: width,
        height: height,
        child: Interactive3dModelCanvas(
          filamentName: caption,
          modelHint: caption,
          height: height,
          badgeText: badgeText,
        ),
      );
    }

    // Rich Apparel tee studio mockup thumbnail
    if (_isApparel) {
      final lower = caption.toLowerCase();
      final placement = lower.contains('back')
          ? 'Back'
          : lower.contains('full')
              ? 'Full'
              : 'Chest';
      return SizedBox(
        width: width,
        height: height,
        child: ApparelMockupCanvas(
          shirtColorName: caption,
          placement: placement,
          height: height,
          badgeText: badgeText,
        ),
      );
    }

    // Fallback grounded studio frame
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: tintColor ?? AppColors.accentSubtle,
        borderRadius: AppRadius.brSm,
        border: Border.all(color: AppColors.border),
      ),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: height > 100 ? 34 : 24,
                  color: iconColor ?? AppColors.accent,
                ),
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
                  color: AppColors.surface.withValues(alpha: 0.94),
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

/// Craft emblem for MMR Printing headers and auth surfaces using the real
/// transparent MMR logo extracted from Stitch with a clean fallback mark.
class MmrBrandMark extends StatelessWidget {
  const MmrBrandMark({super.key, this.size = 36, this.onDark = false});
  final double size;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: AppRadius.brXs,
        gradient: onDark
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.vfxAbyss, AppColors.vfxCobalt],
              ),
        color: onDark ? AppColors.onDark.withValues(alpha: 0.1) : null,
        border: Border.all(
          color: AppColors.vfxIce.withValues(alpha: onDark ? 0.35 : 0.28),
        ),
        boxShadow: onDark ? null : AppShadows.card,
      ),
      child: Image.asset(
        'assets/images/mmr_logo.png',
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Center(
          child: Text(
            'M',
            style: AppTypography.h3.copyWith(
              color: AppColors.onDark,
              fontWeight: FontWeight.w700,
              fontSize: size * 0.48,
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}
