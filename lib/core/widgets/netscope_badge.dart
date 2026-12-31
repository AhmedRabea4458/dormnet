import 'package:flutter/material.dart';

import '../theme/netscope_colors.dart';
import '../theme/netscope_tokens.dart';
import '../theme/netscope_typography.dart';

/// Semantic color role for [NetScopeBadge] and status indicators.
enum NetScopeSemanticRole {
  primary,
  neutral,
  monitoring,
  download,
  upload,
  analytics,
  warning,
  error,
}

/// Geometry variant for [NetScopeBadge].
enum NetScopeBadgeShape {
  /// Full capsule radius (`9999dp`) for live status pills (e.g. `Monitoring`).
  pill,

  /// Compact `8dp` radius for attribution tags (`Measured`, `Recovered`,
  /// `Manual`, `Unassigned`) and threshold chips.
  compact,
}

/// Reusable semantic status pill / attribution badge backed by
/// [NetScopeColorSchemes] and [NetScopeSemanticColors].
class NetScopeBadge extends StatelessWidget {
  final String label;
  final NetScopeSemanticRole role;
  final NetScopeBadgeShape shape;
  final IconData? icon;
  final bool showDot;
  final bool tabularFigures;
  final String? semanticLabel;

  const NetScopeBadge({
    super.key,
    required this.label,
    this.role = NetScopeSemanticRole.neutral,
    this.shape = NetScopeBadgeShape.compact,
    this.icon,
    this.showDot = false,
    this.tabularFigures = true,
    this.semanticLabel,
  });

  const NetScopeBadge.pill({
    super.key,
    required this.label,
    this.role = NetScopeSemanticRole.monitoring,
    this.icon,
    this.showDot = true,
    this.tabularFigures = true,
    this.semanticLabel,
  }) : shape = NetScopeBadgeShape.pill;

  static ({Color background, Color foreground, Color accent, Color border})
      resolveColors(BuildContext context, NetScopeSemanticRole role) {
    final colorScheme = Theme.of(context).colorScheme;
    final semantic = context.netScopeColors;

    return switch (role) {
      NetScopeSemanticRole.primary => (
          background: colorScheme.primaryContainer,
          foreground: colorScheme.onPrimaryContainer,
          accent: colorScheme.primary,
          border: colorScheme.primary.withValues(alpha: 0.35),
        ),
      NetScopeSemanticRole.neutral => (
          background: colorScheme.surfaceContainerHigh,
          foreground: colorScheme.onSurfaceVariant,
          accent: colorScheme.outline,
          border: colorScheme.outlineVariant,
        ),
      NetScopeSemanticRole.monitoring => (
          background: semantic.monitoringContainer,
          foreground: semantic.onMonitoringContainer,
          accent: semantic.monitoring,
          border: semantic.monitoring.withValues(alpha: 0.35),
        ),
      NetScopeSemanticRole.download => (
          background: semantic.downloadContainer,
          foreground: semantic.onDownloadContainer,
          accent: semantic.download,
          border: semantic.download.withValues(alpha: 0.35),
        ),
      NetScopeSemanticRole.upload => (
          background: semantic.uploadContainer,
          foreground: semantic.onUploadContainer,
          accent: semantic.upload,
          border: semantic.upload.withValues(alpha: 0.35),
        ),
      NetScopeSemanticRole.analytics => (
          background: semantic.analyticsContainer,
          foreground: semantic.onAnalyticsContainer,
          accent: semantic.analytics,
          border: semantic.analytics.withValues(alpha: 0.35),
        ),
      NetScopeSemanticRole.warning => (
          background: semantic.warningContainer,
          foreground: semantic.onWarningContainer,
          accent: semantic.warning,
          border: semantic.warning.withValues(alpha: 0.4),
        ),
      NetScopeSemanticRole.error => (
          background: colorScheme.errorContainer,
          foreground: colorScheme.onErrorContainer,
          accent: colorScheme.error,
          border: colorScheme.error.withValues(alpha: 0.4),
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final palette = resolveColors(context, role);
    final textTheme = Theme.of(context).textTheme;

    final borderRadius = shape == NetScopeBadgeShape.pill
        ? NetScopeTokens.pillBorderRadius
        : NetScopeTokens.chipBorderRadius;

    final padding = shape == NetScopeBadgeShape.pill
        ? const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 4)
        : const EdgeInsetsDirectional.symmetric(horizontal: 8, vertical: 3);

    var baseStyle = (textTheme.labelSmall ?? const TextStyle(fontSize: 12))
        .copyWith(color: palette.foreground);
    if (tabularFigures) {
      baseStyle = baseStyle.withTabularFigures();
    }

    return Semantics(
      label: semanticLabel ?? label,
      container: true,
      excludeSemantics: semanticLabel != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.background,
          borderRadius: borderRadius,
          border: Border.all(
            color: palette.border,
            width: NetScopeTokens.hairlineBorderWidth,
          ),
        ),
        child: Padding(
          padding: padding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showDot) ...[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: palette.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ] else if (icon != null) ...[
                Icon(icon, size: 13, color: palette.accent),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  label,
                  style: baseStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
