import 'package:flutter/material.dart';

/// Semantic design tokens sourced from `docs/DESIGN_SYSTEM.md` (Stitch Craft System).
///
/// PHASE 2 (Claude Opus 5.5): Refine color ramps, elevation shadows, typography
/// font loading (Inter), atmospheric VFX gradients, and motion curves here.
abstract final class AppColors {
  static const Color primary = Color(0xFF111827);
  static const Color primaryHover = Color(0xFF1F2937);
  static const Color primaryActive = Color(0xFF030712);

  static const Color secondary = Color(0xFF4B5563);
  static const Color tertiary = Color(0xFF9CA3AF);

  static const Color accent = Color(0xFF2563EB);
  static const Color accentHover = Color(0xFF1D4ED8);
  static const Color accentSubtle = Color(0xFFEFF6FF);

  static const Color neutralBg = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceRaised = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderSubtle = Color(0xFFF1F5F9);

  static const Color success = Color(0xFF05825C);
  static const Color successSubtle = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFAE5F05);
  static const Color warningSubtle = Color(0xFFFFFBEB);
  static const Color danger = Color(0xFFD82525);
  static const Color dangerSubtle = Color(0xFFFEF2F2);

  // Atmospheric VFX tokens reserved for Phase 2 hero/splash/canvas accents
  static const Color vfxAbyss = Color(0xFF060D1E);
  static const Color vfxCobalt = Color(0xFF173B7A);
  static const Color vfxIce = Color(0xFF7DD3FC);
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

abstract final class AppRadius {
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double full = 9999;

  static BorderRadius get brXs => BorderRadius.circular(xs);
  static BorderRadius get brSm => BorderRadius.circular(sm);
  static BorderRadius get brMd => BorderRadius.circular(md);
  static BorderRadius get brLg => BorderRadius.circular(lg);
  static BorderRadius get brXl => BorderRadius.circular(xl);
  static BorderRadius get brFull => BorderRadius.circular(full);
}

/// PHASE 2 (Claude Opus 5.5): Central motion tokens for transitions & micro-interactions.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration normal = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 360);
  static const Curve standardCurve = Curves.easeOutCubic;
}

abstract final class AppTypography {
  static const TextStyle h1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.6,
    color: AppColors.primary,
  );

  static const TextStyle h2 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.4,
    color: AppColors.primary,
  );

  static const TextStyle h3 = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.15,
    color: AppColors.primary,
  );

  static const TextStyle bodyLg = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.primary,
  );

  static const TextStyle bodyMd = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
    color: AppColors.secondary,
  );

  static const TextStyle bodySm = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.secondary,
  );

  static const TextStyle labelMd = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.25,
    color: AppColors.primary,
  );

  static const TextStyle labelSm = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.25,
    color: AppColors.secondary,
  );
}
