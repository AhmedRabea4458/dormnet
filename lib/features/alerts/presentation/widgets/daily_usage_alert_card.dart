import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../domain/entities/daily_usage_alert_settings.dart';
import '../../domain/entities/daily_usage_status.dart';

/// Compact Dashboard card summarizing today's global daily usage against the
/// configured limit and opening Alerts settings on tap.
class DailyUsageAlertCard extends StatelessWidget {
  final DailyUsageAlertSettings settings;
  final DailyUsageStatus? status;
  final bool isLoading;
  final VoidCallback onTap;

  const DailyUsageAlertCard({
    super.key,
    required this.settings,
    required this.status,
    this.isLoading = false,
    required this.onTap,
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
      subtitle = '$used used today • No limit set';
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
                    Icons.notifications_outlined,
                    size: 18,
                    color: badgeColor,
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
            ],
          ),
        ),
      ),
    );
  }
}
