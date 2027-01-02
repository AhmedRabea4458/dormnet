import 'package:flutter/material.dart';

import '../../../../core/theme/netscope_design_system.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/services/daily_usage_alert_notifier.dart';
import '../../domain/entities/daily_usage_alert_settings.dart';
import '../../domain/entities/daily_usage_status.dart';

/// Compact Dashboard card summarizing today's global daily usage against the
/// configured limit and opening Alerts settings on tap.
class DailyUsageAlertCard extends StatelessWidget {
  final DailyUsageAlertSettings settings;
  final DailyUsageStatus? status;
  final AlertNotificationPermissionStatus? permissionStatus;
  final VoidCallback? onRequestPermission;
  final bool isLoading;
  final VoidCallback onTap;

  const DailyUsageAlertCard({
    super.key,
    required this.settings,
    required this.status,
    this.permissionStatus,
    this.onRequestPermission,
    this.isLoading = false,
    required this.onTap,
  });

  static String _formatUsedOverLimit(
    int usedBytes,
    int limitBytes,
    AppLocalizations l10n,
  ) {
    const gb = 1024 * 1024 * 1024;
    const mb = 1024 * 1024;
    final locale = l10n.localeName;
    if (limitBytes >= gb && usedBytes >= gb ~/ 10) {
      final usedGb = AppFormatters.formatPercentNumber(
        usedBytes / gb,
        decimals: 2,
        locale: locale,
      );
      final limitGb = AppFormatters.formatPercentNumber(
        limitBytes / gb,
        decimals: 2,
        locale: locale,
      );
      return '$usedGb / $limitGb ${l10n.unitGb}';
    }
    if (limitBytes >= mb && limitBytes < gb && usedBytes >= mb ~/ 10) {
      final usedMb = AppFormatters.formatPercentNumber(
        usedBytes / mb,
        decimals: 2,
        locale: locale,
      );
      final limitMb = AppFormatters.formatPercentNumber(
        limitBytes / mb,
        decimals: 2,
        locale: locale,
      );
      return '$usedMb / $limitMb ${l10n.unitMb}';
    }
    return '${AppFormatters.formatBytes(usedBytes, locale: locale)} / '
        '${AppFormatters.formatBytes(limitBytes, locale: locale)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.netScopeColors;
    final textStyles = context.netScopeTextStyles;
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final currentStatus = status;

    IconData leadingIcon = Icons.notifications_active_outlined;
    Color accentColor = colorScheme.primary;
    String? statusBadgeLabel;
    NetScopeSemanticRole statusBadgeRole = NetScopeSemanticRole.neutral;
    String? quotaHeadline;
    String footerText;
    double? progress;

    if (isLoading && currentStatus == null) {
      leadingIcon = Icons.notifications_none_rounded;
      accentColor = colorScheme.onSurfaceVariant;
      statusBadgeLabel = l10n.alertLoading;
      statusBadgeRole = NetScopeSemanticRole.neutral;
      footerText = l10n.alertLoadingSubtitle;
    } else if (currentStatus == null || currentStatus.isUnavailable) {
      leadingIcon = Icons.notifications_paused_outlined;
      accentColor = semantic.warning;
      statusBadgeLabel = l10n.unavailableValue;
      statusBadgeRole = NetScopeSemanticRole.warning;
      footerText = l10n.alertUnavailableSubtitle;
    } else if (!currentStatus.hasLimit) {
      leadingIcon = Icons.notifications_none_rounded;
      accentColor = colorScheme.onSurfaceVariant;
      statusBadgeLabel = l10n.alertNoLimit;
      statusBadgeRole = NetScopeSemanticRole.neutral;
      final used = AppFormatters.formatBytes(
        currentStatus.usedBytes ?? 0,
        locale: locale,
      );
      footerText = l10n.alertNoLimitSubtitle(used);
    } else {
      final usedBytes = currentStatus.usedBytes ?? 0;
      final limitBytes = currentStatus.limitBytes!;
      final remainingBytes = currentStatus.remainingBytes ?? 0;
      final pct = currentStatus.usagePercentage ?? 0.0;
      progress = (pct / 100.0).clamp(0.0, 1.0);

      quotaHeadline = _formatUsedOverLimit(usedBytes, limitBytes, l10n);
      final remStr = AppFormatters.formatBytes(remainingBytes, locale: locale);
      final pctStr = AppFormatters.formatPercentNumber(pct, locale: locale);

      if (!settings.enabled) {
        leadingIcon = Icons.notifications_off_outlined;
        accentColor = colorScheme.outline;
        statusBadgeLabel = l10n.alertDisabled;
        statusBadgeRole = NetScopeSemanticRole.neutral;
        footerText = l10n.alertFooterRemaining(pctStr, remStr);
      } else if (currentStatus.limitReached) {
        leadingIcon = Icons.notifications_active_rounded;
        accentColor = colorScheme.error;
        statusBadgeLabel = l10n.alertLimitReached;
        statusBadgeRole = NetScopeSemanticRole.error;
        footerText = l10n.alertFooterLimitReached(pctStr);
      } else if (pct >= 80.0) {
        leadingIcon = Icons.notifications_active_outlined;
        accentColor = semantic.warning;
        statusBadgeLabel = l10n.alertApproaching;
        statusBadgeRole = NetScopeSemanticRole.warning;
        footerText = l10n.alertFooterRemaining(pctStr, remStr);
      } else {
        leadingIcon = Icons.notifications_active_outlined;
        accentColor = pct >= 50.0 ? semantic.warning : colorScheme.primary;
        footerText = l10n.alertFooterRemaining(pctStr, remStr);
      }
    }

    return NetScopeCard(
      onTap: onTap,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: NetScopeTokens.spaceLg,
        vertical: 14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Row 1: Title, Optional Status Badge, and Used / Limit ───────
          Row(
            children: [
              Icon(
                leadingIcon,
                size: 19,
                color: accentColor,
              ),
              const SizedBox(width: NetScopeTokens.spaceSm),
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: NetScopeTokens.spaceSm,
                  runSpacing: NetScopeTokens.spaceXs,
                  children: [
                    Text(
                      l10n.alertCardTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (statusBadgeLabel != null && quotaHeadline != null)
                      NetScopeBadge(
                        label: statusBadgeLabel,
                        role: statusBadgeRole,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: NetScopeTokens.spaceSm),
              if (quotaHeadline != null)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 136),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      quotaHeadline,
                      style: textStyles.monoMd.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                )
              else if (statusBadgeLabel != null)
                Flexible(
                  flex: 0,
                  child: NetScopeBadge(
                    label: statusBadgeLabel,
                    role: statusBadgeRole,
                  ),
                ),
            ],
          ),

          // ── Row 2: Progress Bar with Threshold Markers ──────────────────
          if (progress != null) ...[
            const SizedBox(height: 10),
            _AlertThresholdProgressBar(
              progress: progress,
              color: accentColor,
              trackColor: colorScheme.surfaceContainerHigh,
              thresholds: settings.thresholds,
            ),
          ],

          const SizedBox(height: 10),

          // ── Row 3: Remaining Summary + Configure Link ───────────────────
          Row(
            children: [
              Expanded(
                child: Text(
                  footerText,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: NetScopeTokens.spaceMd),
              Text(
                l10n.configure,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AlertThresholdProgressBar extends StatelessWidget {
  final double progress;
  final Color color;
  final Color trackColor;
  final List<int> thresholds;

  const _AlertThresholdProgressBar({
    required this.progress,
    required this.color,
    required this.trackColor,
    required this.thresholds,
  });

  @override
  Widget build(BuildContext context) {
    final markerColor = Theme.of(context).colorScheme.surfaceContainerLowest;
    final interiorThresholds =
        thresholds.where((t) => t > 0 && t < 100).toList(growable: false);

    return SizedBox(
      height: 8,
      child: ClipRRect(
        borderRadius: NetScopeTokens.pillBorderRadius,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(color: trackColor),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: progress,
                    heightFactor: 1.0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: NetScopeTokens.pillBorderRadius,
                      ),
                    ),
                  ),
                ),
                for (final t in interiorThresholds)
                  PositionedDirectional(
                    start: (width * (t / 100.0)).clamp(0.0, width - 1.5),
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 1.5,
                      color: markerColor.withValues(alpha: 0.55),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
