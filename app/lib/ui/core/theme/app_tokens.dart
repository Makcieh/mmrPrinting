import 'package:flutter/material.dart';

/// Semantic design tokens — 1:1 with `docs/DESIGN_SYSTEM.md` (Stitch Craft System).
///
/// Supports seamless Light Mode (soft alabaster/porcelain off-white) and
/// Dark Mode (deep studio obsidian/slate) while keeping atmospheric VFX surfaces
/// luminous in both themes via [onDark].
abstract final class AppColors {
  /// Active theme brightness switch driven by [MmrStore.themeMode].
  static bool isDark = false;

  /// Luminous off-white ink reserved exclusively for dark atmospheric VFX
  /// headers, hero canvases, dark sidebar chrome, and solid accent/dark buttons.
  static const Color onDark = Color(0xFFF8F9FB);

  static Color get primary =>
      isDark ? const Color(0xFFF1F5F9) : const Color(0xFF111827);
  static Color get primaryHover =>
      isDark ? const Color(0xFFE2E8F0) : const Color(0xFF1F2937);
  static Color get primaryActive =>
      isDark ? const Color(0xFFCBD5E1) : const Color(0xFF030712);

  /// Solid high-contrast action fill (obsidian in light, luminous cobalt-slate in dark).
  static Color get primaryActionBg =>
      isDark ? const Color(0xFF2563EB) : const Color(0xFF111827);
  static Color get primaryActionHover =>
      isDark ? const Color(0xFF1D4ED8) : const Color(0xFF1F2937);

  static Color get secondary =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF4B5563);
  static Color get tertiary =>
      isDark ? const Color(0xFF64748B) : const Color(0xFF9CA3AF);

  static Color get accent =>
      isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);
  static Color get accentHover =>
      isDark ? const Color(0xFF3B82F6) : const Color(0xFF1D4ED8);
  static Color get accentSolid => const Color(0xFF2563EB);
  static Color get accentSolidHover => const Color(0xFF1D4ED8);
  static Color get accentSubtle =>
      isDark ? const Color(0xFF172554) : const Color(0xFFEFF6FF);

  // Soft studio off-white (light) / Deep obsidian slate (dark)
  static Color get neutralBg =>
      isDark ? const Color(0xFF0B1120) : const Color(0xFFEEF2F6);
  static Color get surface =>
      isDark ? const Color(0xFF131C31) : const Color(0xFFF8F9FB);
  static Color get surfaceRaised =>
      isDark ? const Color(0xFF1A2540) : const Color(0xFFFAFBFD);
  static Color get border =>
      isDark ? const Color(0xFF24324D) : const Color(0xFFDCE3EC);
  static Color get borderSubtle =>
      isDark ? const Color(0xFF1C2942) : const Color(0xFFE8EEF5);
  static Color get borderStrong =>
      isDark ? const Color(0xFF33476B) : const Color(0xFFC4CFDD);

  static Color get disabledBg =>
      isDark ? const Color(0xFF1E293B) : const Color(0xFFD1D8E2);
  static Color get disabledFg =>
      isDark ? const Color(0xFF64748B) : const Color(0xFF6B7280);

  static Color get success =>
      isDark ? const Color(0xFF34D399) : const Color(0xFF05825C);
  static Color get successSubtle =>
      isDark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5);
  static Color get warning =>
      isDark ? const Color(0xFFFBBF24) : const Color(0xFFAE5F05);
  static Color get warningSubtle =>
      isDark ? const Color(0xFF451A03) : const Color(0xFFFFFBEB);
  static Color get danger =>
      isDark ? const Color(0xFFF87171) : const Color(0xFFD82525);
  static Color get dangerSubtle =>
      isDark ? const Color(0xFF450A0A) : const Color(0xFFFEF2F2);

  // Atmospheric VFX — constant grounded "print bed / horizon" canvases.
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

/// Flat-layered depth: soft, grounded shadows tinted with slate (never harsh black).
abstract final class AppShadows {
  static List<BoxShadow> get card => AppColors.isDark
      ? const [
          BoxShadow(color: Color(0x38020617), blurRadius: 8, offset: Offset(0, 3)),
        ]
      : const [
          BoxShadow(color: Color(0x0A0F172A), blurRadius: 2, offset: Offset(0, 1)),
        ];

  static List<BoxShadow> get cardHover => AppColors.isDark
      ? const [
          BoxShadow(color: Color(0x4D020617), blurRadius: 16, offset: Offset(0, 6)),
        ]
      : const [
          BoxShadow(color: Color(0x0F0F172A), blurRadius: 2, offset: Offset(0, 1)),
          BoxShadow(color: Color(0x140F172A), blurRadius: 16, offset: Offset(0, 6)),
        ];

  static List<BoxShadow> get overlay => AppColors.isDark
      ? const [
          BoxShadow(color: Color(0x66020617), blurRadius: 28, offset: Offset(0, 12)),
        ]
      : const [
          BoxShadow(color: Color(0x140F172A), blurRadius: 4, offset: Offset(0, 2)),
          BoxShadow(color: Color(0x1F0F172A), blurRadius: 32, offset: Offset(0, 16)),
        ];

  /// Layered elevation for incoming chat message cards.
  static List<BoxShadow> get chatBubble => AppColors.isDark
      ? const [
          BoxShadow(color: Color(0x45020617), blurRadius: 12, offset: Offset(0, 4)),
          BoxShadow(color: Color(0x1F0F172A), blurRadius: 3, offset: Offset(0, 1)),
        ]
      : const [
          BoxShadow(color: Color(0x120F172A), blurRadius: 14, offset: Offset(0, 5)),
          BoxShadow(color: Color(0x0D0F172A), blurRadius: 3, offset: Offset(0, 1)),
        ];

  /// Elevated atmospheric glow shadow for outgoing sender bubbles.
  static List<BoxShadow> get chatBubbleSelf => AppColors.isDark
      ? const [
          BoxShadow(color: Color(0x421D4ED8), blurRadius: 16, offset: Offset(0, 6)),
          BoxShadow(color: Color(0x40020617), blurRadius: 4, offset: Offset(0, 2)),
        ]
      : const [
          BoxShadow(color: Color(0x28173B7A), blurRadius: 16, offset: Offset(0, 6)),
          BoxShadow(color: Color(0x14060D1E), blurRadius: 4, offset: Offset(0, 2)),
        ];

  /// 2px accent focus ring (spec: "focus must show a clear 2px outline").
  static List<BoxShadow> focusRing({Color? color}) => [
        BoxShadow(
          color: (color ?? AppColors.accent).withValues(alpha: 0.9),
          spreadRadius: 2,
        ),
      ];
}

/// Shared motion vocabulary. Every animation in the app pulls from here so
/// timing feels like one product, and `reduceMotion` is honoured globally.
abstract final class AppMotion {
  static const Duration instant = Duration(milliseconds: 90);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration normal = Duration(milliseconds: 320);
  static const Duration slow = Duration(milliseconds: 440);
  static const Duration progress = Duration(milliseconds: 700);

  /// Material 3 "emphasized decelerate" — confident entry, soft landing.
  static const Curve emphasized = Cubic(0.05, 0.7, 0.1, 1.0);

  /// Smooth spring-like settle curve for screen changes.
  static const Curve screenCurve = Cubic(0.16, 1.0, 0.3, 1.0);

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

/// Exact Stitch Craft System type scale, set in Inter, reactive to Light/Dark mode.
abstract final class AppTypography {
  static const String fontFamily = 'Inter';

  /// Tabular figures for prices, counts, codes, and progress readouts.
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  // h1: 32 / 700 / 1.2 / -0.025em
  static TextStyle get h1 => TextStyle(
        fontFamily: fontFamily,
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.8,
        color: AppColors.primary,
      );

  // h2: 24 / 600 / 1.25 / -0.02em
  static TextStyle get h2 => TextStyle(
        fontFamily: fontFamily,
        fontSize: 24,
        fontWeight: FontWeight.w600,
        height: 1.25,
        letterSpacing: -0.48,
        color: AppColors.primary,
      );

  // h3: 18 / 600 / 1.3 / -0.01em
  static TextStyle get h3 => TextStyle(
        fontFamily: fontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.3,
        letterSpacing: -0.18,
        color: AppColors.primary,
      );

  // body-lg: 16 / 400 / 1.5 / -0.01em
  static TextStyle get bodyLg => TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
        letterSpacing: -0.16,
        color: AppColors.primary,
      );

  // body-md: 14 / 400 / 1.5
  static TextStyle get bodyMd => TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: AppColors.secondary,
      );

  // body-sm: 12 / 400 / 1.4
  static TextStyle get bodySm => TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppColors.secondary,
      );

  // label-md: 14 / 500 / 1.25
  static TextStyle get labelMd => TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.25,
        color: AppColors.primary,
      );

  // label-sm: 12 / 600 / 1.2 / 0.02em
  static TextStyle get labelSm => TextStyle(
        fontFamily: fontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.2,
        letterSpacing: 0.24,
        color: AppColors.secondary,
      );
}
