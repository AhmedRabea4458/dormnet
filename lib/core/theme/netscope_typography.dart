import 'package:flutter/material.dart';

/// Typography foundation for NetScope.
///
/// - **Red Hat Display**: Display totals, screen titles, and section headers.
/// - **Commissioner**: UI labels, form fields, and body copy.
/// - **Reddit Mono**: Tabular byte counts, timestamps, and durations.
///
/// Arabic glyph coverage:
/// `Red Hat Display`, `Commissioner`, and `Reddit Mono` cover Latin scripts
/// (`latin`/`latin-ext`, plus `cyrillic`/`greek` on Commissioner) and do not
/// include Arabic (`arab`) glyphs. All styles therefore preserve the English
/// primary family while configuring an explicit Arabic fallback chain
/// (`IBM Plex Sans Arabic` -> `Noto Sans Arabic` -> platform generic family) so
/// Arabic network names, notes, and RTL copy shape cleanly without altering
/// English typography.
abstract final class NetScopeTypography {
  static const String displayFontFamily = 'Red Hat Display';
  static const String bodyFontFamily = 'Commissioner';
  static const String monoFontFamily = 'Reddit Mono';

  /// Arabic & system sans-serif fallback chain for display and UI styles.
  static const List<String> sansFontFallbacks = <String>[
    'IBM Plex Sans Arabic',
    'Noto Sans Arabic',
    'sans-serif',
  ];

  /// Arabic & system monospace fallback chain for tabular metric styles.
  static const List<String> monoFontFallbacks = <String>[
    'IBM Plex Sans Arabic',
    'Noto Sans Arabic',
    'monospace',
  ];

  /// OpenType tabular numerals (`tnum`) for byte counts, percentages,
  /// timestamps, and `HH:MM:SS` durations.
  static const List<FontFeature> tabularFigures = <FontFeature>[
    FontFeature.tabularFigures(),
  ];

  /// Builds the Material 3 [TextTheme] mapped to the NetScope type scale.
  static TextTheme buildTextTheme(ColorScheme colorScheme) {
    final onSurface = colorScheme.onSurface;
    final onSurfaceVariant = colorScheme.onSurfaceVariant;

    return TextTheme(
      // display-lg: 36 / 44, 700, -0.5
      displayLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 44 / 36,
        letterSpacing: -0.5,
        color: onSurface,
        fontFeatures: tabularFigures,
      ),
      // display-lg-mobile: 30 / 36, 700, -0.4
      displayMedium: TextStyle(
        fontFamily: displayFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 36 / 30,
        letterSpacing: -0.4,
        color: onSurface,
        fontFeatures: tabularFigures,
      ),
      displaySmall: TextStyle(
        fontFamily: displayFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 26,
        fontWeight: FontWeight.w700,
        height: 32 / 26,
        letterSpacing: -0.3,
        color: onSurface,
        fontFeatures: tabularFigures,
      ),
      // headline-lg: 24 / 30, 700, -0.25
      headlineLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 30 / 24,
        letterSpacing: -0.25,
        color: onSurface,
      ),
      // headline-md: 20 / 26, 600, -0.15
      headlineMedium: TextStyle(
        fontFamily: displayFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 20,
        fontWeight: FontWeight.w600,
        height: 26 / 20,
        letterSpacing: -0.15,
        color: onSurface,
      ),
      headlineSmall: TextStyle(
        fontFamily: displayFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 24 / 18,
        letterSpacing: 0,
        color: onSurface,
      ),
      // title-lg: 18 / 24, 600, 0
      titleLarge: TextStyle(
        fontFamily: displayFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 24 / 18,
        letterSpacing: 0,
        color: onSurface,
      ),
      // title-md: 15 / 20, 600, 0 (Commissioner)
      titleMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 20 / 15,
        letterSpacing: 0,
        color: onSurface,
      ),
      titleSmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 20 / 14,
        letterSpacing: 0.1,
        color: onSurface,
      ),
      // body-lg: 15 / 22, 400, 0
      bodyLarge: TextStyle(
        fontFamily: bodyFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 22 / 15,
        letterSpacing: 0,
        color: onSurface,
      ),
      // body-md: 13 / 18, 400, 0
      bodyMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 18 / 13,
        letterSpacing: 0,
        color: onSurface,
      ),
      // body-sm: 12 / 16, 400, 0.1
      bodySmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 12,
        fontWeight: FontWeight.w400,
        height: 16 / 12,
        letterSpacing: 0.1,
        color: onSurfaceVariant,
      ),
      // label-lg: 14 / 20, 600, 0.1
      labelLarge: TextStyle(
        fontFamily: bodyFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 20 / 14,
        letterSpacing: 0.1,
        color: onSurface,
      ),
      // label-md: 12 / 16, 600, 0.2
      labelMedium: TextStyle(
        fontFamily: bodyFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 16 / 12,
        letterSpacing: 0.2,
        color: onSurface,
      ),
      // label-sm: 12 / 14, 600, 0.25
      labelSmall: TextStyle(
        fontFamily: bodyFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 14 / 12,
        letterSpacing: 0.25,
        color: onSurfaceVariant,
      ),
    );
  }

  /// Builds the custom [NetScopeTextStyles] extension for mobile display and
  /// monospace tabular metrics (`Reddit Mono`).
  static NetScopeTextStyles buildExtension(ColorScheme colorScheme) {
    final onSurface = colorScheme.onSurface;
    return NetScopeTextStyles(
      displayLg: TextStyle(
        fontFamily: displayFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 44 / 36,
        letterSpacing: -0.5,
        color: onSurface,
        fontFeatures: tabularFigures,
      ),
      displayLgMobile: TextStyle(
        fontFamily: displayFontFamily,
        fontFamilyFallback: sansFontFallbacks,
        fontSize: 30,
        fontWeight: FontWeight.w700,
        height: 36 / 30,
        letterSpacing: -0.4,
        color: onSurface,
        fontFeatures: tabularFigures,
      ),
      // mono-md: Reddit Mono, 13 / 18, 500, 0
      monoMd: TextStyle(
        fontFamily: monoFontFamily,
        fontFamilyFallback: monoFontFallbacks,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 18 / 13,
        letterSpacing: 0,
        color: onSurface,
        fontFeatures: tabularFigures,
      ),
      monoSm: TextStyle(
        fontFamily: monoFontFamily,
        fontFamilyFallback: monoFontFallbacks,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 16 / 12,
        letterSpacing: 0,
        color: onSurface,
        fontFeatures: tabularFigures,
      ),
      monoLg: TextStyle(
        fontFamily: monoFontFamily,
        fontFamilyFallback: monoFontFallbacks,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 20 / 15,
        letterSpacing: 0,
        color: onSurface,
        fontFeatures: tabularFigures,
      ),
    );
  }
}

/// Typed [ThemeExtension] exposing NetScope-specific text roles (`displayLg`,
/// `displayLgMobile`, and `Reddit Mono` tabular metric styles).
@immutable
class NetScopeTextStyles extends ThemeExtension<NetScopeTextStyles> {
  final TextStyle displayLg;
  final TextStyle displayLgMobile;
  final TextStyle monoMd;
  final TextStyle monoSm;
  final TextStyle monoLg;

  const NetScopeTextStyles({
    required this.displayLg,
    required this.displayLgMobile,
    required this.monoMd,
    required this.monoSm,
    required this.monoLg,
  });

  @override
  NetScopeTextStyles copyWith({
    TextStyle? displayLg,
    TextStyle? displayLgMobile,
    TextStyle? monoMd,
    TextStyle? monoSm,
    TextStyle? monoLg,
  }) {
    return NetScopeTextStyles(
      displayLg: displayLg ?? this.displayLg,
      displayLgMobile: displayLgMobile ?? this.displayLgMobile,
      monoMd: monoMd ?? this.monoMd,
      monoSm: monoSm ?? this.monoSm,
      monoLg: monoLg ?? this.monoLg,
    );
  }

  @override
  NetScopeTextStyles lerp(
    covariant ThemeExtension<NetScopeTextStyles>? other,
    double t,
  ) {
    if (other is! NetScopeTextStyles) return this;
    return NetScopeTextStyles(
      displayLg: TextStyle.lerp(displayLg, other.displayLg, t)!,
      displayLgMobile:
          TextStyle.lerp(displayLgMobile, other.displayLgMobile, t)!,
      monoMd: TextStyle.lerp(monoMd, other.monoMd, t)!,
      monoSm: TextStyle.lerp(monoSm, other.monoSm, t)!,
      monoLg: TextStyle.lerp(monoLg, other.monoLg, t)!,
    );
  }
}

extension NetScopeTabularTextStyle on TextStyle {
  /// Returns a copy of this [TextStyle] with OpenType tabular figures (`tnum`)
  /// enabled for vertical numeric alignment.
  TextStyle withTabularFigures() {
    final existing = fontFeatures ?? const <FontFeature>[];
    if (existing.contains(const FontFeature.tabularFigures())) {
      return this;
    }
    return copyWith(
      fontFeatures: <FontFeature>[
        ...existing,
        const FontFeature.tabularFigures(),
      ],
    );
  }
}

extension NetScopeTypographyBuildContext on BuildContext {
  /// Resolves [NetScopeTextStyles] from the active [Theme].
  NetScopeTextStyles get netScopeTextStyles {
    final theme = Theme.of(this);
    return theme.extension<NetScopeTextStyles>() ??
        NetScopeTypography.buildExtension(theme.colorScheme);
  }
}
