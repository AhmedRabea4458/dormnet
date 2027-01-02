import 'package:flutter/material.dart';

import '../../../../core/theme/netscope_design_system.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/repositories/sessions_repository.dart';

class SessionCard extends StatelessWidget {
  final SessionWithNetwork item;
  final VoidCallback onTap;

  /// When [onSelectionChanged] is provided the card shows a checkbox, so
  /// Unassigned sessions can be selected for reassignment.
  final bool selected;
  final ValueChanged<bool>? onSelectionChanged;

  const SessionCard({
    super.key,
    required this.item,
    required this.onTap,
    this.selected = false,
    this.onSelectionChanged,
  });

  static Widget buildRecordTypePill(BuildContext context, SessionWithNetwork item) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    if (item.isManual) {
      return NetScopeBadge(
        label: l10n.manual,
        role: NetScopeSemanticRole.analytics,
        shape: NetScopeBadgeShape.pill,
        tabularFigures: false,
      );
    }

    if (item.isRecovered) {
      // Recovered uses the tertiary cyan/teal container token in Stitch.
      return DecoratedBox(
        decoration: BoxDecoration(
          color: colorScheme.tertiaryContainer,
          borderRadius: NetScopeTokens.pillBorderRadius,
          border: Border.all(
            color: colorScheme.tertiary.withValues(alpha: 0.35),
            width: NetScopeTokens.hairlineBorderWidth,
          ),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 10,
            vertical: 3,
          ),
          child: Text(
            l10n.recovered,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: colorScheme.onTertiaryContainer,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      );
    }

    return NetScopeBadge(
      label: l10n.measured,
      role: NetScopeSemanticRole.monitoring,
      shape: NetScopeBadgeShape.pill,
      tabularFigures: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.netScopeColors;
    final textStyles = context.netScopeTextStyles;
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final isDark = theme.brightness == Brightness.dark;

    final s = item.session;
    final duration = Duration(seconds: s.durationSeconds);
    final isUnassigned = s.networkId == null;
    final hasValidDuration =
        s.durationSeconds > 0 && (!item.isManual || item.hasExactTimestamps);

    final durationText = hasValidDuration
        ? AppFormatters.formatDuration(duration, locale: locale)
        : l10n.unknown;

    final timeRangeText = hasValidDuration
        ? '${AppFormatters.formatTime(s.startTime, locale: locale)} – '
            '${AppFormatters.formatTime(s.endTime, locale: locale)}'
        : (item.isManual && !item.hasExactTimestamps)
            ? l10n.dateOnly
            : '${AppFormatters.formatTime(s.startTime, locale: locale)} – '
                '${AppFormatters.formatTime(s.endTime, locale: locale)}';

    final displayNetworkName = isUnassigned ? l10n.unassigned : item.networkName;

    return NetScopeCard(
      margin: const EdgeInsets.only(bottom: 10),
      selected: selected,
      onTap: onTap,
      backgroundColor: isDark
          ? colorScheme.surfaceContainerLow
          : colorScheme.surfaceContainerLowest,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 14,
        vertical: 13,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Row 1: Checkbox + Network + Record-Type Pill + Duration ────
          Row(
            children: [
              if (onSelectionChanged != null) ...[
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Checkbox(
                    value: selected,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (value) =>
                        onSelectionChanged!(value ?? false),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Icon(
                isUnassigned
                    ? Icons.help_outline_rounded
                    : Icons.wifi_rounded,
                size: 17,
                color: isUnassigned
                    ? colorScheme.onSurfaceVariant
                    : colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      displayNetworkName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    buildRecordTypePill(context, item),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 92),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    durationText,
                    style: textStyles.monoSm.copyWith(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // ── Row 2: Prominent Total Metric & Time Range ─────────────────
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    AppFormatters.formatBytes(s.totalBytes, locale: locale),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: semantic.analytics,
                    ).withTabularFigures(),
                  ),
                ),
              ),
              const SizedBox(width: NetScopeTokens.spaceSm),
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    timeRangeText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ).withTabularFigures(),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // ── Row 3: Inline Down & Up Metrics ────────────────────────────
          Wrap(
            spacing: 14,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.downLabelPrefix,
                    style: textStyles.monoSm.copyWith(
                      color: semantic.download,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    AppFormatters.formatBytes(s.downloadBytes, locale: locale),
                    style: textStyles.monoSm.copyWith(
                      color: semantic.download,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.upLabelPrefix,
                    style: textStyles.monoSm.copyWith(
                      color: semantic.upload,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    AppFormatters.formatBytes(s.uploadBytes, locale: locale),
                    style: textStyles.monoSm.copyWith(
                      color: semantic.upload,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
