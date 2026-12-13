import 'package:flutter/material.dart';

import '../motion/app_motion_widgets.dart';
import 'app_tokens.dart';

/// Custom ThemeExtension exposing Stitch Craft System surface elevation,
/// subtle dividers, and grounded atmospheric VFX accents.
@immutable
class MmrCraftTheme extends ThemeExtension<MmrCraftTheme> {
  const MmrCraftTheme({
    required this.cardShadow,
    required this.cardHoverShadow,
    required this.overlayShadow,
    required this.vfxGradient,
    required this.vfxHighlight,
  });

  final List<BoxShadow> cardShadow;
  final List<BoxShadow> cardHoverShadow;
  final List<BoxShadow> overlayShadow;
  final LinearGradient vfxGradient;
  final Color vfxHighlight;

  static const MmrCraftTheme standard = MmrCraftTheme(
    cardShadow: AppShadows.card,
    cardHoverShadow: AppShadows.cardHover,
    overlayShadow: AppShadows.overlay,
    vfxGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [AppColors.vfxAbyss, AppColors.vfxCobalt],
    ),
    vfxHighlight: AppColors.vfxIce,
  );

  @override
  MmrCraftTheme copyWith({
    List<BoxShadow>? cardShadow,
    List<BoxShadow>? cardHoverShadow,
    List<BoxShadow>? overlayShadow,
    LinearGradient? vfxGradient,
    Color? vfxHighlight,
  }) {
    return MmrCraftTheme(
      cardShadow: cardShadow ?? this.cardShadow,
      cardHoverShadow: cardHoverShadow ?? this.cardHoverShadow,
      overlayShadow: overlayShadow ?? this.overlayShadow,
      vfxGradient: vfxGradient ?? this.vfxGradient,
      vfxHighlight: vfxHighlight ?? this.vfxHighlight,
    );
  }

  @override
  MmrCraftTheme lerp(covariant ThemeExtension<MmrCraftTheme>? other, double t) {
    if (other is! MmrCraftTheme) return this;
    return MmrCraftTheme(
      cardShadow: BoxShadow.lerpList(cardShadow, other.cardShadow, t) ??
          cardShadow,
      cardHoverShadow:
          BoxShadow.lerpList(cardHoverShadow, other.cardHoverShadow, t) ??
              cardHoverShadow,
      overlayShadow:
          BoxShadow.lerpList(overlayShadow, other.overlayShadow, t) ??
              overlayShadow,
      vfxGradient:
          LinearGradient.lerp(vfxGradient, other.vfxGradient, t) ?? vfxGradient,
      vfxHighlight:
          Color.lerp(vfxHighlight, other.vfxHighlight, t) ?? vfxHighlight,
    );
  }
}

/// Production Material 3 theme configured to 1:1 Stitch Craft System tokens,
/// bundled `Inter` typeface, crisp 2px accent focus rings, and shared-axis transitions.
ThemeData buildMmrTheme() {
  const colorScheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: AppColors.surface,
    secondary: AppColors.accent,
    onSecondary: AppColors.surface,
    surface: AppColors.surface,
    onSurface: AppColors.primary,
    surfaceContainerLowest: AppColors.surface,
    surfaceContainerLow: AppColors.neutralBg,
    surfaceContainer: AppColors.borderSubtle,
    error: AppColors.danger,
    onError: AppColors.surface,
    outline: AppColors.border,
    outlineVariant: AppColors.borderSubtle,
  );

  const textTheme = TextTheme(
    displaySmall: AppTypography.h1,
    headlineLarge: AppTypography.h1,
    headlineMedium: AppTypography.h2,
    headlineSmall: AppTypography.h3,
    titleLarge: AppTypography.h2,
    titleMedium: AppTypography.h3,
    titleSmall: AppTypography.labelMd,
    bodyLarge: AppTypography.bodyLg,
    bodyMedium: AppTypography.bodyMd,
    bodySmall: AppTypography.bodySm,
    labelLarge: AppTypography.labelMd,
    labelMedium: AppTypography.labelSm,
    labelSmall: AppTypography.labelSm,
  );

  return ThemeData(
    useMaterial3: true,
    fontFamily: AppTypography.fontFamily,
    colorScheme: colorScheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: AppColors.neutralBg,
    dividerColor: AppColors.border,
    dividerTheme: const DividerThemeData(
      color: AppColors.borderSubtle,
      thickness: 1,
      space: 1,
    ),
    splashFactory: InkSparkle.splashFactory,
    highlightColor: AppColors.accentSubtle.withValues(alpha: 0.45),
    splashColor: AppColors.accent.withValues(alpha: 0.08),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: MmrPageTransitionsBuilder(),
        TargetPlatform.iOS: MmrPageTransitionsBuilder(),
        TargetPlatform.windows: MmrPageTransitionsBuilder(),
        TargetPlatform.macOS: MmrPageTransitionsBuilder(),
        TargetPlatform.linux: MmrPageTransitionsBuilder(),
      },
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.primary,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: AppTypography.h3,
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.brMd,
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accent,
        textStyle: AppTypography.labelMd.copyWith(fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.brSm),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      hintStyle: AppTypography.bodyMd.copyWith(color: AppColors.tertiary),
      labelStyle: AppTypography.labelMd.copyWith(color: AppColors.secondary),
      errorStyle: AppTypography.bodySm.copyWith(color: AppColors.danger),
      prefixIconColor: AppColors.secondary,
      suffixIconColor: AppColors.secondary,
      border: OutlineInputBorder(
        borderRadius: AppRadius.brSm,
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadius.brSm,
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadius.brSm,
        borderSide: const BorderSide(color: AppColors.accent, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppRadius.brSm,
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: AppRadius.brSm,
        borderSide: const BorderSide(color: AppColors.danger, width: 2),
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      side: const BorderSide(color: AppColors.borderStrong, width: 1.5),
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.accent;
        return AppColors.surface;
      }),
      checkColor: const WidgetStatePropertyAll(AppColors.surface),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.primary,
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.brSm),
      labelStyle: AppTypography.bodySm.copyWith(
        color: AppColors.primary,
        fontWeight: FontWeight.w500,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: AppColors.surface,
      elevation: 0,
      indicatorColor: AppColors.accentSubtle,
      indicatorShape: RoundedRectangleBorder(borderRadius: AppRadius.brSm),
      surfaceTintColor: Colors.transparent,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return AppTypography.labelSm.copyWith(
          fontSize: 11,
          fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          color: selected ? AppColors.accent : AppColors.secondary,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? AppColors.accent : AppColors.secondary,
          size: 22,
        );
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      elevation: 4,
      backgroundColor: AppColors.primary,
      contentTextStyle: AppTypography.bodyMd.copyWith(color: AppColors.surface),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.brSm),
    ),
    extensions: const [MmrCraftTheme.standard],
  );
}
