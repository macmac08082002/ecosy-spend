/// Ecosy Studio Design System v1.0 — Single Source of Truth Tokens.
///
/// Mirrors `workspace/company/design/tokens.json` with 100% WCAG 2.1 AA fidelity:
/// - Warm Paper Light (`#F8F7F4` canvas, `#FFFFFF` surface, `#0F766E` teal, `#646B78` tertiary 5.01:1)
/// - Obsidian Ink Dark (`#0B0D10` canvas, `#14171D` surface, `#2DD4BF` mint, `#818A9A` tertiary 5.25:1)
/// - Strict 4pt/8pt grid & optical concentric radii.
library;

import 'package:flutter/material.dart';

class EcosySpacing {
  EcosySpacing._();

  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s12 = 48;

  static const double pageX = 20;
  static const double cardPad = 16;
  static const double cardPadLg = 24;
  static const double sectionGap = 20;
  static const double minTouchAndroid = 48;
}

class EcosyRadius {
  EcosyRadius._();

  static const double badge = 4;
  static const double tag = 8;
  static const double control = 10;
  static const double cardSm = 12;
  static const double cardLg = 16;
  static const double cardFeature = 20;
  static const double sheetTop = 24;
  static const double pill = 999;
}

@immutable
class EcosyColors extends ThemeExtension<EcosyColors> {
  const EcosyColors({
    required this.isDark,
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgSurfaceSubtle,
    required this.bgSurfaceHover,
    required this.bgWarningSoft,
    required this.bgDangerSoft,
    required this.bgIncomeSoft,
    required this.bgExpenseSoft,
    required this.borderHairline,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textInverse,
    required this.accentPrimary,
    required this.accentPrimaryHover,
    required this.accentPrimarySoft,
    required this.accentOnPrimary,
    required this.semanticExpense,
    required this.semanticIncome,
    required this.semanticWarning,
    required this.semanticDanger,
    required this.chartPalette,
  });

  final bool isDark;
  final Color bgCanvas;
  final Color bgSurface;
  final Color bgSurfaceSubtle;
  final Color bgSurfaceHover;
  final Color bgWarningSoft;
  final Color bgDangerSoft;
  final Color bgIncomeSoft;
  final Color bgExpenseSoft;
  final Color borderHairline;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textInverse;
  final Color accentPrimary;
  final Color accentPrimaryHover;
  final Color accentPrimarySoft;
  final Color accentOnPrimary;
  final Color semanticExpense;
  final Color semanticIncome;
  final Color semanticWarning;
  final Color semanticDanger;
  final List<Color> chartPalette;

  /// Warm Paper Light Palette (WCAG 2.1 AA/AAA Verified)
  static const EcosyColors warmPaperLight = EcosyColors(
    isDark: false,
    bgCanvas: Color(0xFFF8F7F4),
    bgSurface: Color(0xFFFFFFFF),
    bgSurfaceSubtle: Color(0xFFF1EFEA),
    bgSurfaceHover: Color(0xFFEAE7E0),
    bgWarningSoft: Color(0xFFFEF3C7),
    bgDangerSoft: Color(0xFFFEE2E2),
    bgIncomeSoft: Color(0xFFDCFCE7),
    bgExpenseSoft: Color(0xFFFFEDD5),
    borderHairline: Color(0xFFE6E3DC),
    borderStrong: Color(0xFFC9C4B8),
    textPrimary: Color(0xFF111418),
    textSecondary: Color(0xFF525866),
    textTertiary: Color(0xFF646B78), // 5.01:1 on #F8F7F4 (AA PASS)
    textInverse: Color(0xFFFFFFFF),
    accentPrimary: Color(0xFF0F766E), // Deep Forest Teal
    accentPrimaryHover: Color(0xFF0D635C),
    accentPrimarySoft: Color(0xFFE6F4F1),
    accentOnPrimary: Color(0xFFFFFFFF),
    semanticExpense: Color(0xFFC2410C), // Burnt Terracotta
    semanticIncome: Color(0xFF15803D), // Pine Green
    semanticWarning: Color(0xFFB45309), // Amber Ochre
    semanticDanger: Color(0xFFB91C1C), // Editorial Crimson
    chartPalette: <Color>[
      Color(0xFF0F766E),
      Color(0xFFC2410C),
      Color(0xFF2563EB),
      Color(0xFFB45309),
      Color(0xFF4F46E5),
      Color(0xFF15803D),
    ],
  );

  /// Obsidian Ink Dark Palette (WCAG 2.1 AA/AAA Verified)
  static const EcosyColors obsidianInkDark = EcosyColors(
    isDark: true,
    bgCanvas: Color(0xFF0B0D10),
    bgSurface: Color(0xFF14171D),
    bgSurfaceSubtle: Color(0xFF1C2029),
    bgSurfaceHover: Color(0xFF222733),
    bgWarningSoft: Color(0xFF2A2210),
    bgDangerSoft: Color(0xFF2C1517),
    bgIncomeSoft: Color(0xFF11291B),
    bgExpenseSoft: Color(0xFF2B1A12),
    borderHairline: Color(0xFF262B36),
    borderStrong: Color(0xFF3A4252),
    textPrimary: Color(0xFFF4F5F7),
    textSecondary: Color(0xFF9AA3B2),
    textTertiary: Color(0xFF818A9A), // 5.25:1 on #14171D (AA PASS)
    textInverse: Color(0xFF0B0D10),
    accentPrimary: Color(0xFF2DD4BF), // Crisp Mint Teal
    accentPrimaryHover: Color(0xFF5EEAD4),
    accentPrimarySoft: Color(0xFF112A28),
    accentOnPrimary: Color(0xFF0B0D10),
    semanticExpense: Color(0xFFFB923C), // Warm Amber-Terracotta
    semanticIncome: Color(0xFF4ADE80), // Pine-Mint
    semanticWarning: Color(0xFFFBBF24), // Bright Ochre
    semanticDanger: Color(0xFFF87171), // Editorial Coral-Red
    chartPalette: <Color>[
      Color(0xFF2DD4BF),
      Color(0xFFFB923C),
      Color(0xFF60A5FA),
      Color(0xFFFBBF24),
      Color(0xFF818CF8),
      Color(0xFF4ADE80),
    ],
  );

  List<BoxShadow> get elevationSm => isDark
      ? const <BoxShadow>[
          BoxShadow(color: Color(0x52000000), blurRadius: 2, offset: Offset(0, 1)),
        ]
      : const <BoxShadow>[
          BoxShadow(color: Color(0x0A111418), blurRadius: 2, offset: Offset(0, 1)),
          BoxShadow(color: Color(0x05111418), blurRadius: 1, offset: Offset(0, 1)),
        ];

  List<BoxShadow> get elevationMd => isDark
      ? const <BoxShadow>[
          BoxShadow(color: Color(0x8C000000), blurRadius: 24, spreadRadius: -6, offset: Offset(0, 8)),
        ]
      : const <BoxShadow>[
          BoxShadow(color: Color(0x0F111418), blurRadius: 12, spreadRadius: -2, offset: Offset(0, 4)),
          BoxShadow(color: Color(0x0A111418), blurRadius: 4, spreadRadius: -1, offset: Offset(0, 2)),
        ];

  List<BoxShadow> get fabAccentShadow => isDark
      ? const <BoxShadow>[
          BoxShadow(color: Color(0x3D2DD4BF), blurRadius: 24, spreadRadius: -4, offset: Offset(0, 8)),
          BoxShadow(color: Color(0x80000000), blurRadius: 8, offset: Offset(0, 2)),
        ]
      : const <BoxShadow>[
          BoxShadow(color: Color(0x470F766E), blurRadius: 20, spreadRadius: -4, offset: Offset(0, 8)),
          BoxShadow(color: Color(0x14111418), blurRadius: 6, offset: Offset(0, 2)),
        ];

  Color chartColorAt(int index) => chartPalette[index.abs() % chartPalette.length];

  @override
  EcosyColors copyWith({
    bool? isDark,
    Color? bgCanvas,
    Color? bgSurface,
    Color? bgSurfaceSubtle,
    Color? bgSurfaceHover,
    Color? bgWarningSoft,
    Color? bgDangerSoft,
    Color? bgIncomeSoft,
    Color? bgExpenseSoft,
    Color? borderHairline,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? textInverse,
    Color? accentPrimary,
    Color? accentPrimaryHover,
    Color? accentPrimarySoft,
    Color? accentOnPrimary,
    Color? semanticExpense,
    Color? semanticIncome,
    Color? semanticWarning,
    Color? semanticDanger,
    List<Color>? chartPalette,
  }) {
    return EcosyColors(
      isDark: isDark ?? this.isDark,
      bgCanvas: bgCanvas ?? this.bgCanvas,
      bgSurface: bgSurface ?? this.bgSurface,
      bgSurfaceSubtle: bgSurfaceSubtle ?? this.bgSurfaceSubtle,
      bgSurfaceHover: bgSurfaceHover ?? this.bgSurfaceHover,
      bgWarningSoft: bgWarningSoft ?? this.bgWarningSoft,
      bgDangerSoft: bgDangerSoft ?? this.bgDangerSoft,
      bgIncomeSoft: bgIncomeSoft ?? this.bgIncomeSoft,
      bgExpenseSoft: bgExpenseSoft ?? this.bgExpenseSoft,
      borderHairline: borderHairline ?? this.borderHairline,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      textInverse: textInverse ?? this.textInverse,
      accentPrimary: accentPrimary ?? this.accentPrimary,
      accentPrimaryHover: accentPrimaryHover ?? this.accentPrimaryHover,
      accentPrimarySoft: accentPrimarySoft ?? this.accentPrimarySoft,
      accentOnPrimary: accentOnPrimary ?? this.accentOnPrimary,
      semanticExpense: semanticExpense ?? this.semanticExpense,
      semanticIncome: semanticIncome ?? this.semanticIncome,
      semanticWarning: semanticWarning ?? this.semanticWarning,
      semanticDanger: semanticDanger ?? this.semanticDanger,
      chartPalette: chartPalette ?? this.chartPalette,
    );
  }

  @override
  EcosyColors lerp(ThemeExtension<EcosyColors>? other, double t) {
    if (other is! EcosyColors) return this;
    return t < 0.5 ? this : other;
  }
}

extension EcosyContextX on BuildContext {
  EcosyColors get ecosy =>
      Theme.of(this).extension<EcosyColors>() ?? EcosyColors.warmPaperLight;
}
