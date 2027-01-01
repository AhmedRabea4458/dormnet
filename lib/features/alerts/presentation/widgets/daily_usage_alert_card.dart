import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../l10n/generated/app_localizations.dart';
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
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final currentStatus = status;

    final String subtitle;
    final String badgeText;
    final Color badgeColor;
    double? progress;

    if (isLoading && currentStatus == null) {
      subtitle = l10n.alertLoadingSubtitle;
      badgeText = l10n.alertLoading;
      badgeColor = colorScheme.onSurfaceVariant;
    } else if (currentStatus == null || currentStatus.isUnavailable) {
      subtitle = l10n.alertUnavailableSubtitle;
      badgeText = l10n.unavailableValue;
      badgeColor = Colors.amber.shade800;
    } else if (!currentStatus.hasLimit) {
      final used = AppFormatters.formatBytes(
        currentStatus.usedBytes ?? 0,
        locale: locale,
      );
      subtitle = l10n.alertNoLimitSubtitle(used);
      badgeText = l10n.alertNoLimit;
      badgeColor = colorScheme.onSurfaceVariant;
    } else {
      final usedBytes = currentStatus.usedBytes ?? 0;
      final limitBytes = currentStatus.limitBytes!;
      final remainingBytes = currentStatus.remainingBytes ?? 0;
      final pct = currentStatus.usagePercentage ?? 0.0;
      progress = (pct / 100.0).clamp(0.0, 1.0);

      final usedStr = AppFormatters.formatBytes(usedBytes, locale: locale);
      final limitStr = AppFormatters.formatBytes(limitBytes, locale: locale);
      final remStr = AppFormatters.formatBytes(remainingBytes, locale: locale);

      if (!settings.enabled) {
        subtitle = l10n.alertSubtitleRemaining(usedStr, limitStr, remStr);
        badgeText = l10n.alertDisabled;
        badgeColor = colorScheme.onSurfaceVariant;
      } else if (currentStatus.limitReached) {
        subtitle = l10n.alertSubtitleLimitReached(usedStr, limitStr);
        badgeText = l10n.alertLimitReached;
        badgeColor = colorScheme.error;
      } else if (pct >= 80.0) {
        subtitle = l10n.alertSubtitleRemaining(usedStr, limitStr, remStr);
        badgeText = l10n.alertApproaching;
        badgeColor = Colors.amber.shade800;
      } else {
        subtitle = l10n.alertSubtitleRemaining(usedStr, limitStr, remStr);
        badgeText = l10n.percentLabel(
          AppFormatters.formatPercentNumber(pct, locale: locale),
        );
        badgeColor = colorScheme.primary;
      }
    }

    final chevronIcon = Directionality.of(context) == TextDirection.rtl
        ? Icons.chevron_left_rounded
        : Icons.chevron_right_rounded;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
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
                  Expanded(
                    child: Text(
                      l10n.alertCardTitle,
                      style: const TextStyle(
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
                    chevronIcon,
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
