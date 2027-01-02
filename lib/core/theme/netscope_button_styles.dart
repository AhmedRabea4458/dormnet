import 'package:flutter/material.dart';

import 'netscope_tokens.dart';

/// Reusable Material [ButtonStyle] builders for NetScope.
///
/// Uses standard Flutter [FilledButton], [OutlinedButton], [TextButton], and
/// [IconButton] directly rather than wrapping them in duplicate button widgets.
/// All styles enforce a minimum `48dp × 48dp` accessible touch target.
abstract final class NetScopeButtonStyles {
  static const EdgeInsetsDirectional _buttonPadding =
      EdgeInsetsDirectional.symmetric(
        horizontal: NetScopeTokens.spaceLg,
        vertical: NetScopeTokens.spaceMd,
      );

  /// Primary high-emphasis button style (`FilledButton`).
  static ButtonStyle primary(ColorScheme colorScheme, TextTheme textTheme) {
    return FilledButton.styleFrom(
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      disabledBackgroundColor: colorScheme.onSurface.withValues(alpha: 0.12),
      disabledForegroundColor: colorScheme.onSurface.withValues(alpha: 0.38),
      textStyle: textTheme.labelLarge,
      minimumSize: NetScopeTokens.minTouchTargetSize,
      padding: _buttonPadding,
      elevation: 0,
      tapTargetSize: MaterialTapTargetSize.padded,
      animationDuration: NetScopeTokens.stateChangeDuration,
      shape: const RoundedRectangleBorder(
        borderRadius: NetScopeTokens.buttonBorderRadius,
      ),
    );
  }

  /// Secondary medium-emphasis outlined button style (`OutlinedButton`).
  static ButtonStyle secondary(ColorScheme colorScheme, TextTheme textTheme) {
    return ButtonStyle(
      textStyle: WidgetStatePropertyAll(textTheme.labelLarge),
      minimumSize: const WidgetStatePropertyAll(
        NetScopeTokens.minTouchTargetSize,
      ),
      padding: const WidgetStatePropertyAll(_buttonPadding),
      elevation: const WidgetStatePropertyAll(0),
      tapTargetSize: MaterialTapTargetSize.padded,
      animationDuration: NetScopeTokens.stateChangeDuration,
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: NetScopeTokens.buttonBorderRadius,
        ),
      ),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return Colors.transparent;
        }
        return colorScheme.surfaceContainerLowest;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return colorScheme.onSurface.withValues(alpha: 0.38);
        }
        return colorScheme.primary;
      }),
      overlayColor: WidgetStatePropertyAll(
        colorScheme.primary.withValues(alpha: 0.08),
      ),
      side: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return BorderSide(
            color: colorScheme.onSurface.withValues(alpha: 0.12),
            width: NetScopeTokens.hairlineBorderWidth,
          );
        }
        if (states.contains(WidgetState.focused) ||
            states.contains(WidgetState.pressed)) {
          return BorderSide(
            color: colorScheme.primary,
            width: NetScopeTokens.activeBorderWidth,
          );
        }
        return BorderSide(
          color: colorScheme.outlineVariant,
          width: NetScopeTokens.hairlineBorderWidth,
        );
      }),
    );
  }

  /// Destructive secondary style (e.g., Stop Monitoring or destructive confirm).
  static ButtonStyle destructiveSecondary(
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    return OutlinedButton.styleFrom(
      backgroundColor: colorScheme.errorContainer.withValues(alpha: 0.35),
      foregroundColor: colorScheme.error,
      disabledForegroundColor: colorScheme.onSurface.withValues(alpha: 0.38),
      textStyle: textTheme.labelLarge,
      minimumSize: NetScopeTokens.minTouchTargetSize,
      padding: _buttonPadding,
      elevation: 0,
      tapTargetSize: MaterialTapTargetSize.padded,
      animationDuration: NetScopeTokens.stateChangeDuration,
      side: BorderSide(
        color: colorScheme.error.withValues(alpha: 0.45),
        width: NetScopeTokens.hairlineBorderWidth,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: NetScopeTokens.buttonBorderRadius,
      ),
    );
  }

  /// Low-emphasis text action style (`TextButton`).
  static ButtonStyle tertiary(ColorScheme colorScheme, TextTheme textTheme) {
    return TextButton.styleFrom(
      foregroundColor: colorScheme.primary,
      disabledForegroundColor: colorScheme.onSurface.withValues(alpha: 0.38),
      textStyle: textTheme.labelLarge,
      minimumSize: NetScopeTokens.minTouchTargetSize,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: NetScopeTokens.spaceMd,
        vertical: NetScopeTokens.spaceSm,
      ),
      tapTargetSize: MaterialTapTargetSize.padded,
      animationDuration: NetScopeTokens.stateChangeDuration,
      shape: const RoundedRectangleBorder(
        borderRadius: NetScopeTokens.buttonBorderRadius,
      ),
    );
  }

  /// Accessible icon button style (`48dp × 48dp` target).
  static ButtonStyle icon(ColorScheme colorScheme) {
    return IconButton.styleFrom(
      foregroundColor: colorScheme.onSurfaceVariant,
      minimumSize: NetScopeTokens.minTouchTargetSize,
      tapTargetSize: MaterialTapTargetSize.padded,
    );
  }

  static ButtonStyle primaryOf(BuildContext context) {
    final theme = Theme.of(context);
    return primary(theme.colorScheme, theme.textTheme);
  }

  static ButtonStyle secondaryOf(BuildContext context) {
    final theme = Theme.of(context);
    return secondary(theme.colorScheme, theme.textTheme);
  }

  static ButtonStyle destructiveSecondaryOf(BuildContext context) {
    final theme = Theme.of(context);
    return destructiveSecondary(theme.colorScheme, theme.textTheme);
  }
}
