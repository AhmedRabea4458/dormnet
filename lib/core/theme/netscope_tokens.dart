import 'package:flutter/material.dart';

/// Centralized design tokens for the NetScope design system.
///
/// Based on a 4dp spatial grid, crisp 1dp hairline borders, modern Android
/// rounded geometry, and restrained micro-interaction timings.
abstract final class NetScopeTokens {
  // ── Spacing (4dp base) ──────────────────────────────────────────────────
  static const double spaceBase = 4.0;
  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 12.0;
  static const double spaceLg = 16.0;
  static const double spaceXl = 24.0;

  /// Vertical spacing between distinct grouped sections (`20dp`).
  static const double sectionSpacing = 20.0;

  /// Horizontal page gutter (`16dp`).
  static const double pageHorizontalMargin = 16.0;

  /// RTL-aware horizontal page padding (`16dp` start and end).
  static const EdgeInsetsDirectional pageHorizontalPadding =
      EdgeInsetsDirectional.symmetric(horizontal: pageHorizontalMargin);

  /// Default page content padding (`16dp` horizontal, `16dp` vertical).
  static const EdgeInsetsDirectional pagePadding =
      EdgeInsetsDirectional.symmetric(
        horizontal: pageHorizontalMargin,
        vertical: spaceLg,
      );

  /// Standard primary card inner padding (`16dp`).
  static const EdgeInsetsDirectional cardPadding =
      EdgeInsetsDirectional.all(spaceLg);

  /// Standard inset metric tile padding (`12dp`).
  static const EdgeInsetsDirectional insetCardPadding =
      EdgeInsetsDirectional.all(spaceMd);

  // ── Radii / Shapes ──────────────────────────────────────────────────────
  static const double radiusSm = 6.0;
  static const double radiusChip = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusInput = 12.0;
  static const double radiusInnerCard = 12.0;
  static const double radiusButton = 12.0;
  static const double radiusCard = 16.0;
  static const double radiusXl = 20.0;
  static const double radiusPill = 9999.0;

  static const BorderRadius smallBorderRadius = BorderRadius.all(
    Radius.circular(radiusSm),
  );
  static const BorderRadius chipBorderRadius = BorderRadius.all(
    Radius.circular(radiusChip),
  );
  static const BorderRadius inputBorderRadius = BorderRadius.all(
    Radius.circular(radiusInput),
  );
  static const BorderRadius innerCardBorderRadius = BorderRadius.all(
    Radius.circular(radiusInnerCard),
  );
  static const BorderRadius buttonBorderRadius = BorderRadius.all(
    Radius.circular(radiusButton),
  );
  static const BorderRadius cardBorderRadius = BorderRadius.all(
    Radius.circular(radiusCard),
  );
  static const BorderRadius dialogBorderRadius = BorderRadius.all(
    Radius.circular(radiusXl),
  );
  static const BorderRadius pillBorderRadius = BorderRadius.all(
    Radius.circular(radiusPill),
  );
  static const BorderRadius sheetTopBorderRadius = BorderRadius.vertical(
    top: Radius.circular(radiusXl),
  );

  // ── Borders & Accessibility ─────────────────────────────────────────────
  static const double hairlineBorderWidth = 1.0;
  static const double activeBorderWidth = 1.5;
  static const double focusedInputBorderWidth = 2.0;

  /// Minimum interactive touch target (`48dp × 48dp`).
  static const double minTouchTarget = 48.0;
  static const Size minTouchTargetSize = Size(minTouchTarget, minTouchTarget);

  // ── Motion & Micro-interaction ──────────────────────────────────────────
  static const Duration stateChangeDuration = Duration(milliseconds: 120);
  static const Duration tabTransitionDuration = Duration(milliseconds: 200);
  static const Duration surfaceEnterDuration = Duration(milliseconds: 220);
  static const Duration surfaceExitDuration = Duration(milliseconds: 150);

  static const Curve stateChangeCurve = Curves.easeOut;
  static const Curve surfaceEnterCurve = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve surfaceExitCurve = Cubic(0.3, 0.0, 1.0, 1.0);
}
