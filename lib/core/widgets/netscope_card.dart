import 'package:flutter/material.dart';

import '../theme/netscope_tokens.dart';

/// Surface elevation tier for [NetScopeCard].
enum NetScopeCardVariant {
  /// Primary card on `surfaceContainerLowest` with `16dp` radius and `1dp`
  /// `outlineVariant` hairline border.
  elevated,

  /// Inset metric/control container on `surfaceContainerLow` with `12dp` radius.
  inset,

  /// Secondary grouped container on `surfaceContainer` with `16dp` radius.
  tonal,
}

/// Foundational tonal surface container for NetScope cards and inset tiles.
///
/// Relies on tonal surface layering and `1dp` hairline borders instead of heavy
/// drop shadows, preserves RTL padding via [EdgeInsetsGeometry], and enforces a
/// minimum `48dp` touch target when [onTap] is provided.
class NetScopeCard extends StatelessWidget {
  final Widget child;
  final NetScopeCardVariant variant;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool selected;
  final bool showBorder;
  final Color? backgroundColor;
  final Color? borderColor;

  const NetScopeCard({
    super.key,
    required this.child,
    this.variant = NetScopeCardVariant.elevated,
    this.padding,
    this.margin,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.showBorder = true,
    this.backgroundColor,
    this.borderColor,
  });

  const NetScopeCard.inset({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.onLongPress,
    this.selected = false,
    this.showBorder = false,
    this.backgroundColor,
    this.borderColor,
  }) : variant = NetScopeCardVariant.inset;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    final resolvedRadius = switch (variant) {
      NetScopeCardVariant.elevated ||
      NetScopeCardVariant.tonal =>
        NetScopeTokens.cardBorderRadius,
      NetScopeCardVariant.inset => NetScopeTokens.innerCardBorderRadius,
    };

    final resolvedPadding = padding ??
        switch (variant) {
          NetScopeCardVariant.elevated ||
          NetScopeCardVariant.tonal =>
            NetScopeTokens.cardPadding,
          NetScopeCardVariant.inset => NetScopeTokens.insetCardPadding,
        };

    final defaultBg = switch (variant) {
      NetScopeCardVariant.elevated => colorScheme.surfaceContainerLowest,
      NetScopeCardVariant.inset => colorScheme.surfaceContainerLow,
      NetScopeCardVariant.tonal => colorScheme.surfaceContainer,
    };

    final resolvedBg = backgroundColor ??
        (selected
            ? Color.alphaBlend(
                colorScheme.primaryContainer.withValues(alpha: 0.35),
                defaultBg,
              )
            : defaultBg);

    final resolvedSide = (!showBorder && !selected && borderColor == null)
        ? BorderSide.none
        : BorderSide(
            color: borderColor ??
                (selected ? colorScheme.primary : colorScheme.outlineVariant),
            width: selected
                ? NetScopeTokens.activeBorderWidth
                : NetScopeTokens.hairlineBorderWidth,
          );

    final shape = RoundedRectangleBorder(
      borderRadius: resolvedRadius,
      side: resolvedSide,
    );

    final isInteractive = onTap != null || onLongPress != null;

    Widget content = Padding(
      padding: resolvedPadding,
      child: child,
    );

    if (isInteractive) {
      content = ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: NetScopeTokens.minTouchTarget,
          minHeight: NetScopeTokens.minTouchTarget,
        ),
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          customBorder: shape,
          child: content,
        ),
      );
    }

    Widget surface = Material(
      color: resolvedBg,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: content,
    );

    if (margin != null) {
      surface = Padding(padding: margin!, child: surface);
    }

    return surface;
  }
}
