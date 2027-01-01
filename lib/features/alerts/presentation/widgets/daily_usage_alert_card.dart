import 'package:flutter/material.dart';

import '../../../../core/theme/netscope_design_system.dart';
import '../../../../core/utils/formatters.dart';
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

  static String _formatUsedOverLimit(int usedBytes, int limitBytes) {
    const gb = 1024 * 1024 * 1024;
    const mb = 1024 * 1024;
    if (limitBytes >= gb && usedBytes >= gb ~/ 10) {
      final usedGb = (usedBytes / gb).toStringAsFixed(2);
      final limitGb = (limitBytes / gb).toStringAsFixed(2);
      return '$usedGb / $limitGb GB';
    }
    if (limitBytes >= mb && limitBytes < gb && usedBytes >= mb ~/ 10) {
      final usedMb = (usedBytes / mb).toStringAsFixed(2);
      final limitMb = (limitBytes / mb).toStringAsFixed(2);
      return '$usedMb / $limitMb MB';
    }
    return '${AppFormatters.formatBytes(usedBytes)} / '
        '${AppFormatters.formatBytes(limitBytes)}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.netScopeColors;
    final textStyles = context.netScopeTextStyles;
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
      statusBadgeLabel = 'Loading';
      statusBadgeRole = NetScopeSemanticRole.neutral;
      footerText = 'Loading daily usage...';
    } else if (currentStatus == null || currentStatus.isUnavailable) {
      leadingIcon = Icons.notifications_paused_outlined;
      accentColor = semantic.warning;
      statusBadgeLabel = 'Unavailable';
      statusBadgeRole = NetScopeSemanticRole.warning;
      footerText = 'Usage unavailable — cannot read confirmed data';
    } else if (!currentStatus.hasLimit) {
      leadingIcon = Icons.notifications_none_rounded;
      accentColor = colorScheme.onSurfaceVariant;
      statusBadgeLabel = 'No limit';
      statusBadgeRole = NetScopeSemanticRole.neutral;
      final used = AppFormatters.formatBytes(currentStatus.usedBytes ?? 0);
      footerText = '$used used today • No limit set';
    } else {
      final usedBytes = currentStatus.usedBytes ?? 0;
      final limitBytes = currentStatus.limitBytes!;
      final remainingBytes = currentStatus.remainingBytes ?? 0;
      final pct = currentStatus.usagePercentage ?? 0.0;
      progress = (pct / 100.0).clamp(0.0, 1.0);

      quotaHeadline = _formatUsedOverLimit(usedBytes, limitBytes);
      final remStr = AppFormatters.formatBytes(remainingBytes);
      final pctLabel = '${pct.toStringAsFixed(0)}% of daily limit';

      if (!settings.enabled) {
        leadingIcon = Icons.notifications_off_outlined;
        accentColor = colorScheme.outline;
        statusBadgeLabel = 'Disabled';
        statusBadgeRole = NetScopeSemanticRole.neutral;
        footerText = '$pctLabel • $remStr left';
      } else if (currentStatus.limitReached) {
        leadingIcon = Icons.notifications_active_rounded;
        accentColor = colorScheme.error;
        statusBadgeLabel = 'Limit reached';
        statusBadgeRole = NetScopeSemanticRole.error;
        footerText = '$pctLabel • Limit reached';
      } else if (pct >= 80.0) {
        leadingIcon = Icons.notifications_active_outlined;
        accentColor = semantic.warning;
        statusBadgeLabel = 'Approaching';
        statusBadgeRole = NetScopeSemanticRole.warning;
        footerText = '$pctLabel • $remStr left';
      } else {
        leadingIcon = Icons.notifications_active_outlined;
        accentColor = pct >= 50.0 ? semantic.warning : colorScheme.primary;
        footerText = '$pctLabel • $remStr left';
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
                      'Daily Usage Alert',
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
                'Configure',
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
