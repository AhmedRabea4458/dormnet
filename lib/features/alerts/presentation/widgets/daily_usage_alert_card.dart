import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../data/services/daily_usage_alert_notifier.dart';
import '../../domain/entities/daily_usage_alert_settings.dart';
import '../../domain/entities/daily_usage_status.dart';

/// Compact Dashboard card summarizing today's global daily usage against the
/// configured limit, surfacing notification readiness, and opening Alerts
/// settings on tap.
class DailyUsageAlertCard extends StatelessWidget {
  final DailyUsageAlertSettings settings;
  final DailyUsageStatus? status;
  final AlertNotificationPermissionStatus? permissionStatus;
  final bool isLoading;
  final VoidCallback onTap;
  final VoidCallback? onRequestPermission;
  final VoidCallback? onOpenSettings;

  const DailyUsageAlertCard({
    super.key,
    required this.settings,
    required this.status,
    this.permissionStatus,
    this.isLoading = false,
    required this.onTap,
    this.onRequestPermission,
    this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final currentStatus = status;

    final String subtitle;
    final String badgeText;
    final Color badgeColor;
    double? progress;

    if (isLoading && currentStatus == null) {
      subtitle = 'Loading daily usage...';
      badgeText = 'Loading';
      badgeColor = colorScheme.onSurfaceVariant;
    } else if (currentStatus == null || currentStatus.isUnavailable) {
      subtitle = 'Usage unavailable — cannot read confirmed data';
      badgeText = 'Unavailable';
      badgeColor = Colors.amber.shade800;
    } else if (!currentStatus.hasLimit) {
      final used = AppFormatters.formatBytes(currentStatus.usedBytes ?? 0);
      subtitle = '$used counted today • No limit set';
      badgeText = 'No limit';
      badgeColor = colorScheme.onSurfaceVariant;
    } else {
      final usedBytes = currentStatus.usedBytes ?? 0;
      final limitBytes = currentStatus.limitBytes!;
      final remainingBytes = currentStatus.remainingBytes ?? 0;
      final pct = currentStatus.usagePercentage ?? 0.0;
      progress = (pct / 100.0).clamp(0.0, 1.0);

      final usedStr = AppFormatters.formatBytes(usedBytes);
      final limitStr = AppFormatters.formatBytes(limitBytes);
      final remStr = AppFormatters.formatBytes(remainingBytes);

      if (!settings.enabled) {
        subtitle = '$usedStr / $limitStr • $remStr remaining';
        badgeText = 'Disabled';
        badgeColor = colorScheme.onSurfaceVariant;
      } else if (currentStatus.limitReached) {
        subtitle = '$usedStr / $limitStr • Limit reached';
        badgeText = 'Limit reached';
        badgeColor = colorScheme.error;
      } else if (pct >= 80.0) {
        subtitle = '$usedStr / $limitStr • $remStr remaining';
        badgeText = 'Approaching';
        badgeColor = Colors.amber.shade800;
      } else {
        subtitle = '$usedStr / $limitStr • $remStr remaining';
        badgeText = '${pct.toStringAsFixed(0)}%';
        badgeColor = colorScheme.primary;
      }
    }

    final readiness = permissionStatus?.readiness;
    final showReadinessWarning = readiness != null &&
        readiness != NotificationReadiness.allowed &&
        readiness != NotificationReadiness.unknown;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    showReadinessWarning
                        ? Icons.notifications_off_outlined
                        : Icons.notifications_outlined,
                    size: 18,
                    color: showReadinessWarning
                        ? Colors.amber.shade800
                        : badgeColor,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Daily Usage Alert',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: badgeColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12.5,
                  color: colorScheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (currentStatus != null && !currentStatus.isUnavailable) ...[
                const SizedBox(height: 4),
                Text(
                  "Today's counted usage: Measured + Recovered (manual excluded)",
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.85),
                  ),
                ),
              ],
              if (progress != null) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    color: badgeColor,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                  ),
                ),
              ],
              if (settings.enabled &&
                  currentStatus != null &&
                  currentStatus.hasLimit) ...[
                const SizedBox(height: 6),
                Text(
                  'Checked when NetScope opens, resumes, or syncs usage.',
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                  ),
                ),
              ],
              if (showReadinessWarning) ...[
                const SizedBox(height: 10),
                _buildReadinessBanner(context, readiness),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReadinessBanner(
    BuildContext context,
    NotificationReadiness readiness,
  ) {
    final canPrompt = permissionStatus?.canRequestInApp ?? false;
    final String warningText = switch (readiness) {
      NotificationReadiness.notRequested =>
        'Notifications not turned on yet — limit alerts will not appear.',
      NotificationReadiness.denied =>
        'Notifications off — allow notification permission to get limit alerts.',
      NotificationReadiness.channelDisabled =>
        'Daily Usage Alerts channel is off in Android settings.',
      NotificationReadiness.permanentlyDenied ||
      NotificationReadiness.notificationsDisabled =>
        'Notifications off in Android settings — you will not get limit alerts.',
      _ => 'Notifications are not ready.',
    };

    final String actionLabel = canPrompt
        ? 'Turn on'
        : (readiness == NotificationReadiness.channelDisabled
            ? 'Channel settings'
            : 'Settings');

    final VoidCallback actionCallback = canPrompt
        ? (onRequestPermission ?? onTap)
        : (onOpenSettings ?? onTap);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 16,
            color: Colors.amber.shade900,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              warningText,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: Colors.amber.shade900,
              ),
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: actionCallback,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              actionLabel,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Colors.amber.shade900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
