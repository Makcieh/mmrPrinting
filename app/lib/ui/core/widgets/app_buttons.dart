import 'package:flutter/material.dart';

import '../motion/app_motion_widgets.dart';
import '../theme/app_tokens.dart';

enum AppButtonTone { primary, accent, secondary, tertiary, danger }

/// Stitch Craft System button primitive with hover darkening, 2px accent focus
/// outline, tactile press-scale spring, and subtle icon motion.
class AppButton extends StatefulWidget {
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
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null;
    final Color bg;
    final Color fg;
    BorderSide side = BorderSide.none;

    if (disabled) {
      bg = AppColors.disabledBg;
      fg = AppColors.disabledFg;
      side = BorderSide(color: AppColors.border);
    } else {
      switch (widget.tone) {
        case AppButtonTone.primary:
          bg = _hovered ? AppColors.primaryActionHover : AppColors.primaryActionBg;
          fg = AppColors.onDark;
        case AppButtonTone.accent:
          bg = _hovered ? AppColors.accentSolidHover : AppColors.accentSolid;
          fg = AppColors.onDark;
        case AppButtonTone.secondary:
          bg = _hovered ? AppColors.neutralBg : AppColors.surface;
          fg = AppColors.primary;
          side = BorderSide(
            color: _hovered ? AppColors.borderStrong : AppColors.border,
          );
        case AppButtonTone.tertiary:
          bg = _hovered ? AppColors.accentSubtle : Colors.transparent;
          fg = AppColors.accent;
        case AppButtonTone.danger:
          bg = AppColors.dangerSubtle;
          fg = AppColors.danger;
          side = BorderSide(color: AppColors.danger.withValues(alpha: 0.3));
      }
    }

    final child = Row(
      mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.leadingIcon != null) ...[
          Icon(widget.leadingIcon, size: widget.compact ? 16 : 18, color: fg),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            widget.label,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.labelMd.copyWith(
              color: fg,
              fontSize: widget.compact ? 13 : 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (widget.trailingIcon != null) ...[
          const SizedBox(width: AppSpacing.sm),
          AnimatedSlide(
            duration: AppMotion.fast,
            curve: AppMotion.standardCurve,
            offset: _hovered && !disabled ? const Offset(0.14, 0) : Offset.zero,
            child: Icon(
              widget.trailingIcon,
              size: widget.compact ? 16 : 18,
              color: fg,
            ),
          ),
        ],
      ],
    );

    final inner = Focus(
      onFocusChange: (f) => setState(() => _focused = f),
      child: MouseRegion(
        cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.standardCurve,
          decoration: BoxDecoration(
            borderRadius: AppRadius.brSm,
            boxShadow: _focused && !disabled ? AppShadows.focusRing() : null,
          ),
          child: ElevatedButton(
            onPressed: disabled
                ? null
                : () {
                    commitHaptic();
                    widget.onPressed?.call();
                  },
            style: ElevatedButton.styleFrom(
              elevation: 0,
              shadowColor: Colors.transparent,
              backgroundColor: bg,
              foregroundColor: fg,
              disabledBackgroundColor: AppColors.disabledBg,
              disabledForegroundColor: AppColors.disabledFg,
              minimumSize: Size(0, widget.compact ? 38 : 46),
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? AppSpacing.md : AppSpacing.lg,
                vertical: widget.compact ? AppSpacing.sm : AppSpacing.md,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.brSm,
                side: side,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );

    final wrapped = Pressable(enabled: !disabled, child: inner);
    return widget.expanded ? SizedBox(width: double.infinity, child: wrapped) : wrapped;
  }
}

class AppIconButton extends StatefulWidget {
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
  State<AppIconButton> createState() => _AppIconButtonState();
}

class _AppIconButtonState extends State<AppIconButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null;

    final btn = MouseRegion(
      cursor: disabled ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Pressable(
        enabled: !disabled,
        child: SizedBox(
          width: 40,
          height: 40,
          child: OutlinedButton(
            onPressed: disabled
                ? null
                : () {
                    selectionHaptic();
                    widget.onPressed?.call();
                  },
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              backgroundColor:
                  _hovered && !disabled ? AppColors.neutralBg : AppColors.surface,
              foregroundColor: AppColors.primary,
              side: BorderSide(
                color: _hovered && !disabled
                    ? AppColors.borderStrong
                    : AppColors.border,
              ),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.brSm),
            ),
            child: Icon(widget.icon, size: 20),
          ),
        ),
      ),
    );

    final withBadge = widget.badgeCount > 0
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              btn,
              Positioned(
                top: -4,
                right: -4,
                child: AnimatedScale(
                  scale: 1,
                  duration: AppMotion.fast,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.accentSolid,
                      borderRadius: AppRadius.brFull,
                      border: Border.all(color: AppColors.surface, width: 1.5),
                    ),
                    child: Text(
                      '${widget.badgeCount}',
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.onDark,
                        fontSize: 10,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        : btn;

    return widget.tooltip == null
        ? withBadge
        : Tooltip(message: widget.tooltip!, child: withBadge);
  }
}
