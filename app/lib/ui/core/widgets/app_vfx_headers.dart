import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion/app_motion_widgets.dart';
import '../theme/app_tokens.dart';

/// Deterministic lightweight atmospheric film-grain texture matching the
/// Stitch SVG `<feTurbulence>` overlay (`opacity-20` / `opacity-25`).
class _FilmGrainPainter extends CustomPainter {
  const _FilmGrainPainter({this.opacity = 0.055});
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final lightDot = Paint()..color = AppColors.onDark.withValues(alpha: opacity);
    final iceDot = Paint()
      ..color = AppColors.vfxIce.withValues(alpha: opacity * 0.85);
    final rng = math.Random(4207);
    final count = ((size.width * size.height) / 380).round().clamp(60, 420);
    for (var i = 0; i < count; i++) {
      final dx = rng.nextDouble() * size.width;
      final dy = rng.nextDouble() * size.height;
      final r = rng.nextBool() ? 0.8 : 1.15;
      canvas.drawCircle(Offset(dx, dy), r, i.isEven ? lightDot : iceDot);
    }
  }

  @override
  bool shouldRepaint(covariant _FilmGrainPainter oldDelegate) =>
      oldDelegate.opacity != opacity;
}

/// Full-bleed vertical atmospheric gradient (`vfx-abyss -> vfx-cobalt -> vfx-abyss`)
/// used across Auth screens (Welcome, Sign In Form, Sign Up).
class MmrVfxFullBackdrop extends StatelessWidget {
  const MmrVfxFullBackdrop({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.48, 1.0],
          colors: [
            AppColors.vfxAbyss,
            AppColors.vfxCobalt,
            AppColors.vfxAbyss,
          ],
        ),
      ),
      child: Stack(
        children: [
          // Subtle centered luminous radial glow in mid-upper sky
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.22),
                    radius: 0.78,
                    colors: [
                      AppColors.accent.withValues(alpha: 0.24),
                      AppColors.vfxIce.withValues(alpha: 0.07),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _FilmGrainPainter(opacity: 0.06)),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Full-bleed top atmospheric hero zone (`vfx-abyss -> vfx-abyss -> vfx-cobalt`)
/// used on the Home screen.
class MmrVfxHeroZone extends StatelessWidget {
  const MmrVfxHeroZone({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.md,
      AppSpacing.lg,
      AppSpacing.xl,
    ),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.45, 1.0],
          colors: [
            AppColors.vfxAbyss,
            Color(0xFF0A1936),
            AppColors.vfxCobalt,
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.75, 1.0),
                    radius: 0.9,
                    colors: [
                      AppColors.vfxIce.withValues(alpha: 0.16),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _FilmGrainPainter(opacity: 0.055)),
            ),
          ),
          // Crisp 1px horizon glow along the bottom edge
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 1.5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    AppColors.vfxIce.withValues(alpha: 0.55),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(padding: padding, child: child),
          ),
        ],
      ),
    );
  }
}

/// Signature Stitch sticky horizontal gradient header
/// (`bg-gradient-to-r from-vfx-abyss via-vfx-cobalt to-vfx-abyss`)
/// applied consistently across all Customer & Admin inner screens.
class MmrVfxHeader extends StatelessWidget {
  const MmrVfxHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpacing.lg,
      vertical: AppSpacing.md,
    ),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: [0.0, 0.52, 1.0],
          colors: [
            AppColors.vfxAbyss,
            AppColors.vfxCobalt,
            AppColors.vfxAbyss,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x1F060D1E),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _FilmGrainPainter(opacity: 0.05)),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.transparent,
                    AppColors.vfxIce.withValues(alpha: 0.4),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(padding: padding, child: child),
          ),
        ],
      ),
    );
  }
}

/// Centered elevated MMR Printing emblem with dual radial glow (`accent/25` +
/// `vfx-ice/15`) and grounded bottom shadow matching the Stitch Auth screens.
class MmrGlowingEmblem extends StatelessWidget {
  const MmrGlowingEmblem({super.key, this.size = 132});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            // Outer electric-blue atmospheric halo
            Container(
              width: size * 1.45,
              height: size * 1.45,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.accent.withValues(alpha: 0.32),
                    AppColors.vfxIce.withValues(alpha: 0.14),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
            // Real transparent MMR Printing emblem extracted from Google Stitch
            Image.asset(
              'assets/images/mmr_logo.png',
              width: size,
              height: size,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Container(
                width: size * 0.72,
                height: size * 0.72,
                decoration: BoxDecoration(
                  color: AppColors.vfxAbyss,
                  borderRadius: AppRadius.brLg,
                  border: Border.all(
                    color: AppColors.vfxIce.withValues(alpha: 0.4),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  'MMR',
                  style: AppTypography.h2.copyWith(color: AppColors.onDark),
                ),
              ),
            ),
          ],
        ),
        // Grounded ambient shadow below emblem
        Container(
          width: size * 0.68,
          height: 10,
          decoration: BoxDecoration(
            borderRadius: AppRadius.brFull,
            gradient: RadialGradient(
              colors: [
                AppColors.vfxAbyss.withValues(alpha: 0.72),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Glassmorphic icon button for dark atmospheric headers (`bg-surface/15 border-surface/20`).
class MmrGlassIconButton extends StatelessWidget {
  const MmrGlassIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.active = false,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final btn = Pressable(
      enabled: onPressed != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed == null
              ? null
              : () {
                  selectionHaptic();
                  onPressed?.call();
                },
          borderRadius: AppRadius.brSm,
          child: AnimatedContainer(
            duration: AppMotion.fast,
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: active
                  ? AppColors.onDark
                  : AppColors.onDark.withValues(alpha: 0.14),
              borderRadius: AppRadius.brSm,
              border: Border.all(
                color: active
                    ? AppColors.onDark
                    : AppColors.onDark.withValues(alpha: 0.24),
              ),
            ),
            child: Icon(
              icon,
              size: 20,
              color: active ? AppColors.vfxAbyss : AppColors.onDark,
            ),
          ),
        ),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Compact pill button styled for dark atmospheric headers (`Chat 1`, `Store`, `View shop`, `Bag 0`).
class MmrHeaderActionPill extends StatelessWidget {
  const MmrHeaderActionPill({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.accent = false,
    this.badgeCount,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool accent;
  final int? badgeCount;

  @override
  Widget build(BuildContext context) {
    final bg = accent ? AppColors.accentSolid : AppColors.onDark;
    final fg = accent ? AppColors.onDark : AppColors.vfxAbyss;
    final border = accent
        ? AppColors.vfxIce.withValues(alpha: 0.45)
        : AppColors.onDark;

    return Pressable(
      enabled: onPressed != null,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed == null
              ? null
              : () {
                  selectionHaptic();
                  onPressed?.call();
                },
          borderRadius: accent ? AppRadius.brFull : AppRadius.brSm,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: accent ? AppRadius.brFull : AppRadius.brSm,
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: AppTypography.labelSm.copyWith(
                    color: fg,
                    fontSize: 12,
                    fontFeatures: AppTypography.tabular,
                  ),
                ),
                if (badgeCount != null && badgeCount! > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    constraints: const BoxConstraints(minWidth: 18),
                    height: 18,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.onDark,
                      borderRadius: AppRadius.brFull,
                    ),
                    child: Text(
                      '$badgeCount',
                      style: AppTypography.labelSm.copyWith(
                        color: AppColors.accentSolid,
                        fontSize: 10,
                        fontFeatures: AppTypography.tabular,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
