import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'netscope_button_styles.dart';
import 'netscope_colors.dart';
import 'netscope_tokens.dart';
import 'netscope_typography.dart';

/// Builds complete Material 3 [ThemeData] configurations for NetScope Light and
/// Dark modes, keeping dialogs, bottom sheets, navigation, inputs, buttons, and
/// Android system bars cohesive.
abstract final class NetScopeTheme {
  static ThemeData light() => _buildTheme(
        colorScheme: NetScopeColorSchemes.light,
        semanticColors: NetScopeSemanticColors.light,
      );

  static ThemeData dark() => _buildTheme(
        colorScheme: NetScopeColorSchemes.dark,
        semanticColors: NetScopeSemanticColors.dark,
      );

  /// Computes the matching Android/iOS status and navigation bar overlay style
  /// for [colorScheme] so system bars stay legible across Light and Dark modes.
  static SystemUiOverlayStyle systemOverlayStyleFor(ColorScheme colorScheme) {
    final isDark = colorScheme.brightness == Brightness.dark;
    final iconBrightness = isDark ? Brightness.light : Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: iconBrightness,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: colorScheme.surfaceContainerLowest,
      systemNavigationBarDividerColor: colorScheme.outlineVariant,
      systemNavigationBarIconBrightness: iconBrightness,
    );
  }

  /// Consistent [InputDecorationTheme] (`12dp` radius, tonal fill, hairline
  /// `outlineVariant` border, `2dp` primary focus ring).
  static InputDecorationTheme buildInputDecorationTheme(
    ColorScheme colorScheme,
    TextTheme textTheme,
  ) {
    OutlineInputBorder borderFor(Color color, {double width = 1.0}) {
      return OutlineInputBorder(
        borderRadius: NetScopeTokens.inputBorderRadius,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.surfaceContainerLow,
      contentPadding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
      labelStyle: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      floatingLabelStyle: textTheme.labelMedium?.copyWith(
        color: colorScheme.primary,
      ),
      hintStyle: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
      ),
      helperStyle: textTheme.bodySmall?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      errorStyle: textTheme.bodySmall?.copyWith(
        color: colorScheme.error,
      ),
      prefixStyle: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      suffixStyle: textTheme.labelMedium?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      border: borderFor(
        colorScheme.outlineVariant,
        width: NetScopeTokens.hairlineBorderWidth,
      ),
      enabledBorder: borderFor(
        colorScheme.outlineVariant,
        width: NetScopeTokens.hairlineBorderWidth,
      ),
      disabledBorder: borderFor(
        colorScheme.outlineVariant.withValues(alpha: 0.5),
        width: NetScopeTokens.hairlineBorderWidth,
      ),
      focusedBorder: borderFor(
        colorScheme.primary,
        width: NetScopeTokens.focusedInputBorderWidth,
      ),
      errorBorder: borderFor(
        colorScheme.error,
        width: NetScopeTokens.hairlineBorderWidth,
      ),
      focusedErrorBorder: borderFor(
        colorScheme.error,
        width: NetScopeTokens.focusedInputBorderWidth,
      ),
    );
  }

  static ThemeData _buildTheme({
    required ColorScheme colorScheme,
    required NetScopeSemanticColors semanticColors,
  }) {
    final textTheme = NetScopeTypography.buildTextTheme(colorScheme);
    final textExtension = NetScopeTypography.buildExtension(colorScheme);
    final overlayStyle = systemOverlayStyleFor(colorScheme);

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      canvasColor: colorScheme.surface,
      fontFamily: NetScopeTypography.bodyFontFamily,
      fontFamilyFallback: NetScopeTypography.sansFontFallbacks,
      textTheme: textTheme,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      extensions: <ThemeExtension<dynamic>>[
        semanticColors,
        textExtension,
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
        iconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
        actionsIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
        systemOverlayStyle: overlayStyle,
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: NetScopeTokens.cardBorderRadius,
          side: BorderSide(
            color: colorScheme.outlineVariant,
            width: NetScopeTokens.hairlineBorderWidth,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: NetScopeButtonStyles.primary(colorScheme, textTheme),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: NetScopeButtonStyles.secondary(colorScheme, textTheme),
      ),
      textButtonTheme: TextButtonThemeData(
        style: NetScopeButtonStyles.tertiary(colorScheme, textTheme),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: NetScopeButtonStyles.icon(colorScheme),
      ),
      inputDecorationTheme: buildInputDecorationTheme(colorScheme, textTheme),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: NetScopeTokens.dialogBorderRadius,
          side: BorderSide(
            color: colorScheme.outlineVariant,
            width: NetScopeTokens.hairlineBorderWidth,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        modalBackgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: colorScheme.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: NetScopeTokens.sheetTopBorderRadius,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer,
        indicatorShape: const StadiumBorder(),
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: selected
                ? colorScheme.onSurface
                : colorScheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? colorScheme.onPrimaryContainer
                : colorScheme.onSurfaceVariant,
            size: 24,
          );
        }),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
        dividerColor: colorScheme.outlineVariant,
        labelStyle: textTheme.labelLarge,
        unselectedLabelStyle: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w500,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        selectedColor: colorScheme.primaryContainer,
        disabledColor: colorScheme.surfaceContainerLow.withValues(alpha: 0.5),
        labelStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurface,
        ),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onPrimaryContainer,
        ),
        side: BorderSide(
          color: colorScheme.outlineVariant,
          width: NetScopeTokens.hairlineBorderWidth,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: NetScopeTokens.chipBorderRadius,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 2,
        focusElevation: 3,
        hoverElevation: 3,
        highlightElevation: 4,
        shape: const StadiumBorder(),
        extendedTextStyle: textTheme.labelLarge?.copyWith(
          color: colorScheme.onPrimary,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: NetScopeTokens.hairlineBorderWidth,
        space: NetScopeTokens.hairlineBorderWidth,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onInverseSurface,
        ),
        actionTextColor: colorScheme.inversePrimary,
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: NetScopeTokens.buttonBorderRadius,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        textStyle: textTheme.bodyMedium,
        shape: RoundedRectangleBorder(
          borderRadius: NetScopeTokens.buttonBorderRadius,
          side: BorderSide(
            color: colorScheme.outlineVariant,
            width: NetScopeTokens.hairlineBorderWidth,
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.surfaceContainerHighest,
      ),
    );
  }
}
