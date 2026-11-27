/// Ecosy Studio ThemeData & Tabular Typography System.
///
/// Uses `Be Vietnam Pro` (VI) and `Plus Jakarta Sans` / `Inter` (EN) via
/// `google_fonts` with graceful offline fallback, and enforces
/// `FontFeature.tabularFigures()` on all monetary, percentage, and countdown figures.
library;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'ecosy_tokens.dart';

class EcosyTypography {
  EcosyTypography._();

  static const List<FontFeature> tabularFeatures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  static TextStyle _base({
    required double fontSize,
    required double height,
    required FontWeight fontWeight,
    required double letterSpacing,
    required Color color,
    bool tabular = false,
    bool isVi = true,
  }) {
    final fallbackStyle = TextStyle(
      fontFamily: isVi ? 'Be Vietnam Pro' : 'Plus Jakarta Sans',
      fontFamilyFallback: const <String>[
        'Be Vietnam Pro',
        'Plus Jakarta Sans',
        'Inter',
        'Roboto',
        'sans-serif',
      ],
      fontSize: fontSize,
      height: height / fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      color: color,
      fontFeatures: tabular ? tabularFeatures : null,
    );

    if (!GoogleFonts.config.allowRuntimeFetching) {
      return fallbackStyle;
    }

    try {
      return isVi
          ? GoogleFonts.beVietnamPro(textStyle: fallbackStyle)
          : GoogleFonts.plusJakartaSans(textStyle: fallbackStyle);
    } catch (_) {
      return fallbackStyle;
    }
  }

  static TextStyle keypadDisplay(EcosyColors c, {Color? color, bool isVi = true}) => _base(
        fontSize: 42,
        height: 48,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.2,
        color: color ?? c.textPrimary,
        tabular: true,
        isVi: isVi,
      );

  static TextStyle displayHero(EcosyColors c, {Color? color, bool isVi = true}) => _base(
        fontSize: 34,
        height: 40,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.0,
        color: color ?? c.textPrimary,
        tabular: true,
        isVi: isVi,
      );

  static TextStyle screenTitle(EcosyColors c, {Color? color, bool isVi = true}) => _base(
        fontSize: 24,
        height: 30,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
        color: color ?? c.textPrimary,
        isVi: isVi,
      );

  static TextStyle titleMedium(EcosyColors c, {Color? color, bool tabular = false, bool isVi = true}) =>
      _base(
        fontSize: 20,
        height: 26,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.3,
        color: color ?? c.textPrimary,
        tabular: tabular,
        isVi: isVi,
      );

  static TextStyle sectionTitle(EcosyColors c, {Color? color, bool isVi = true}) => _base(
        fontSize: 16,
        height: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.15,
        color: color ?? c.textPrimary,
        isVi: isVi,
      );

  static TextStyle bodyMedium(EcosyColors c, {Color? color, bool tabular = false, bool isVi = true}) =>
      _base(
        fontSize: 15,
        height: 21,
        fontWeight: FontWeight.w500,
        letterSpacing: 0,
        color: color ?? c.textPrimary,
        tabular: tabular,
        isVi: isVi,
      );

  static TextStyle bodyRegular(EcosyColors c, {Color? color, bool isVi = true}) => _base(
        fontSize: 15,
        height: 23,
        fontWeight: FontWeight.w400,
        letterSpacing: 0,
        color: color ?? c.textSecondary,
        isVi: isVi,
      );

  static TextStyle amountRow(EcosyColors c, {Color? color, bool isVi = true}) => _base(
        fontSize: 15,
        height: 20,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.15,
        color: color ?? c.textPrimary,
        tabular: true,
        isVi: isVi,
      );

  static TextStyle caption(EcosyColors c, {Color? color, bool tabular = false, bool isVi = true}) =>
      _base(
        fontSize: 12,
        height: 16,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        color: color ?? c.textSecondary,
        tabular: tabular,
        isVi: isVi,
      );

  static TextStyle microLabel(EcosyColors c, {Color? color, bool tabular = false, bool isVi = true}) =>
      _base(
        fontSize: 11,
        height: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.7,
        color: color ?? c.textTertiary,
        tabular: tabular,
        isVi: isVi,
      );
}

class EcosyTheme {
  EcosyTheme._();

  static ThemeData build(EcosyColors colors, {bool isVi = true}) {
    final brightness = colors.isDark ? Brightness.dark : Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: colors.accentPrimary,
      onPrimary: colors.accentOnPrimary,
      secondary: colors.accentPrimary,
      onSecondary: colors.accentOnPrimary,
      error: colors.semanticDanger,
      onError: colors.textInverse,
      surface: colors.bgSurface,
      onSurface: colors.textPrimary,
      outline: colors.borderHairline,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.bgCanvas,
      dividerColor: colors.borderHairline,
      extensions: <ThemeExtension<dynamic>>[colors],
      appBarTheme: AppBarTheme(
        backgroundColor: colors.bgCanvas,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.isDark ? colors.bgSurfaceSubtle : colors.textPrimary,
        contentTextStyle: EcosyTypography.bodyMedium(
          colors,
          color: colors.isDark ? colors.textPrimary : colors.textInverse,
          isVi: isVi,
        ),
        actionTextColor: colors.accentPrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EcosyRadius.cardSm),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colors.accentOnPrimary;
          return colors.textTertiary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return colors.accentPrimary;
          return colors.bgSurfaceSubtle;
        }),
      ),
    );
  }
}
