import 'package:flutter/material.dart';

/// Semantic design tokens — 1:1 with `docs/DESIGN_SYSTEM.md` (Stitch Craft System).
///
/// Phase 2: exact spec type scale (Inter), grounded elevation, atmospheric VFX
/// palette, and a shared motion vocabulary used by every screen.
abstract final class AppColors {
  static const Color primary = Color(0xFF111827);
  static const Color primaryHover = Color(0xFF1F2937);
  static const Color primaryActive = Color(0xFF030712);

  static const Color secondary = Color(0xFF4B5563);
  static const Color tertiary = Color(0xFF9CA3AF);

  static const Color accent = Color(0xFF2563EB);
  static const Color accentHover = Color(0xFF1D4ED8);
  static const Color accentSubtle = Color(0xFFEFF6FF);

  // Soft studio off-white palette (no harsh pure #FFFFFF glare)
  static const Color neutralBg = Color(0xFFEEF2F6);
  static const Color surface = Color(0xFFF8F9FB);
  static const Color surfaceRaised = Color(0xFFFAFBFD);
  static const Color border = Color(0xFFDCE3EC);
  static const Color borderSubtle = Color(0xFFE8EEF5);

  /// Border on hover for interactive cards — a step between border and tertiary.
  static const Color borderStrong = Color(0xFFC4CFDD);

  static const Color success = Color(0xFF05825C);
  static const Color successSubtle = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFAE5F05);
  static const Color warningSubtle = Color(0xFFFFFBEB);
  static const Color danger = Color(0xFFD82525);
  static const Color dangerSubtle = Color(0xFFFEF2F2);

  // Atmospheric VFX — reserved for grounded "print bed / horizon" canvases.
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

/// Flat-layered depth: soft, grounded shadows tinted with slate (never black).
abstract final class AppShadows {
  /// Spec `card.boxShadow`: 0 1px 2px rgba(15, 23, 42, 0.04)
  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x0A0F172A), blurRadius: 2, offset: Offset(0, 1)),
  ];

  /// Hovered / pressed interactive card — lifts slightly, still grounded.
  static const List<BoxShadow> cardHover = [
    BoxShadow(color: Color(0x0F0F172A), blurRadius: 2, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x140F172A), blurRadius: 16, offset: Offset(0, 6)),
  ];

  /// Modals, sheets, and the floating checkout bar.
  static const List<BoxShadow> overlay = [
    BoxShadow(color: Color(0x140F172A), blurRadius: 4, offset: Offset(0, 2)),
    BoxShadow(color: Color(0x1F0F172A), blurRadius: 32, offset: Offset(0, 16)),
  ];

  /// 2px accent focus ring (spec: "focus must show a clear 2px outline").
  static List<BoxShadow> focusRing({Color color = AppColors.accent}) => [
        BoxShadow(color: color.withValues(alpha: 0.9), spreadRadius: 2),
      ];
}

/// Shared motion vocabulary. Every animation in the app pulls from here so
/// timing feels like one product, and `reduceMotion` is honoured globally.
abstract final class AppMotion {
  static const Duration instant = Duration(milliseconds: 90);
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration normal = Duration(milliseconds: 260);
  static const Duration slow = Duration(milliseconds: 420);
  static const Duration progress = Duration(milliseconds: 700);

  /// Material 3 "emphasized decelerate" — confident entry, soft landing.
  static const Curve emphasized = Cubic(0.05, 0.7, 0.1, 1.0);

  /// Standard ease for state changes (hover, colors, borders).
  static const Curve standardCurve = Cubic(0.2, 0.0, 0.0, 1.0);

  /// Exit / accelerate curve for outgoing content.
  static const Curve exit = Cubic(0.3, 0.0, 0.8, 0.15);

  /// Press feedback scales.
  static const double pressScaleButton = 0.97;
  static const double pressScaleCard = 0.985;

  /// Stagger step for list entrances (capped so long lists stay snappy).
  static const Duration staggerStep = Duration(milliseconds: 45);
  static const int staggerMaxItems = 8;

  static bool reduceMotion(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

/// Exact Stitch Craft System type scale, set in Inter.
abstract final class AppTypography {
  static const String fontFamily = 'Inter';

  /// Tabular figures for prices, counts, codes, and progress readouts.
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  // h1: 32 / 700 / 1.2 / -0.025em
  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.2,
    letterSpacing: -0.8,
    color: AppColors.primary,
  );

  // h2: 24 / 600 / 1.25 / -0.02em
  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w600,
    height: 1.25,
    letterSpacing: -0.48,
    color: AppColors.primary,
  );

  // h3: 18 / 600 / 1.3 / -0.01em
  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.3,
    letterSpacing: -0.18,
    color: AppColors.primary,
  );

  // body-lg: 16 / 400 / 1.5 / -0.01em
  static const TextStyle bodyLg = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: -0.16,
    color: AppColors.primary,
  );

  // body-md: 14 / 400 / 1.5
  static const TextStyle bodyMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    color: AppColors.secondary,
  );

  // body-sm: 12 / 400 / 1.4
  static const TextStyle bodySm = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
    color: AppColors.secondary,
  );

  // label-md: 14 / 500 / 1.25
  static const TextStyle labelMd = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.25,
    color: AppColors.primary,
  );

  // label-sm: 12 / 600 / 1.2 / 0.02em
  static const TextStyle labelSm = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    height: 1.2,
    letterSpacing: 0.24,
    color: AppColors.secondary,
  );
}
