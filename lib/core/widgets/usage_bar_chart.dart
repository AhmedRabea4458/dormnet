import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../features/analytics/domain/entities/usage_data.dart';
import '../../l10n/generated/app_localizations.dart';

/// Small daily bar chart shared by the Dashboard overview and the History
/// Usage Analysis tab.
///
/// Each bar is one local calendar day; the label is `month/day`. Data comes
/// from [DailyUsage], which buckets a session by its start date. Days with no
/// usage render as an empty slot, and bars are width-capped so short periods
/// (e.g. a single day) don't stretch into full-width blocks.
class UsageBarChart extends StatelessWidget {
  final List<DailyUsage> dailyUsage;
  final double height;

  /// Maximum width of an individual bar, so sparse periods (e.g. one day)
  /// don't render as a solid full-width rectangle.
  static const double _maxBarWidth = 28;

  const UsageBarChart({
    super.key,
    required this.dailyUsage,
    this.height = 80,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (dailyUsage.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            l10n.noUsageDataPeriod,
            style: TextStyle(
              fontSize: 12,
              color:
                  Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
      );
    }

    final maxBytes = dailyUsage.map((d) => d.totalBytes).reduce(max);
    final count = dailyUsage.length;

    // Adaptive label step to prevent crowding on longer periods (e.g. 14 or 30 days)
    final labelInterval = count > 14
        ? (count > 20 ? 4 : 2)
        : 1;

    // Keep the time axis chronological left-to-right even in RTL locales.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(dailyUsage.length, (index) {
          final day = dailyUsage[index];
          final ratio = maxBytes > 0 ? day.totalBytes / maxBytes : 0.0;
          // A day with no usage gets an empty slot rather than a minimum-height
          // bar, so the chart's shape reflects the real data.
          final heightFactor = day.totalBytes > 0 ? ratio.clamp(0.05, 1.0) : 0.0;
          
          // Determine if we should show the label for this bar
          final isFirst = index == 0;
          final isLast = index == count - 1;
          final isStep = index % labelInterval == 0;
          final showLabel = isFirst || isLast || isStep;
          final label = AppFormatters.formatChartMonthDay(
            day.date,
            locale: l10n.localeName,
          );

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        widthFactor: 1.0,
                        heightFactor: heightFactor,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: _maxBarWidth,
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.7),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(3),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  SizedBox(
                    height: 12,
                    child: showLabel
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 8.5,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.7),
                              ),
                              maxLines: 1,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            );
          }),
        ),
      ),
    );
  }
}
