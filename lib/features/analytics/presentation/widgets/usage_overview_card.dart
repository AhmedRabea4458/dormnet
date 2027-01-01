import 'package:flutter/material.dart';
import '../../../../core/utils/date_filter.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/reporting_time.dart';
import '../../../../core/widgets/usage_bar_chart.dart';
import '../../domain/entities/usage_data.dart';

class UsageOverviewCard extends StatelessWidget {
  final UsageOverviewData overviewData;
  final List<DailyUsage> dailyUsage;
  final DateFilterValue filter;
  final bool isLoading;
  final String? errorMessage;
  final ValueChanged<DateFilterValue> onFilterChanged;
  final VoidCallback? onRetry;

  const UsageOverviewCard({
    super.key,
    required this.overviewData,
    required this.dailyUsage,
    required this.filter,
    required this.isLoading,
    this.errorMessage,
    required this.onFilterChanged,
    this.onRetry,
  });

  Future<void> _pickCustomRange(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
      initialDateRange:
          (filter.customStart != null && filter.customEnd != null)
              ? DateTimeRange(
                  start: filter.customStart!, end: filter.customEnd!)
              : DateTimeRange(
                  start: now.subtract(const Duration(days: 7)), end: now),
    );
    if (picked != null) {
      onFilterChanged(DateFilterValue(
        type: DateFilterType.custom,
        customStart: picked.start,
        customEnd: picked.end,
      ));
    }
  }

  /// Zero-fills [dailyUsage] across the selected period so the chart renders
  /// one consistent slot per day.
  ///
  /// The repository only returns days that have usage; without this, sparse
  /// periods stretch the few data-days across the full chart width. Ranges
  /// longer than 62 days (open-ended / very long custom ranges) are left as-is.
  List<DailyUsage> _paddedDailyUsage() {
    final (start, end) = filter.toDateRange();
    if (start == null || end == null) return dailyUsage;

    final startDay = ReportingTime.reportingDay(start);
    final endDay = ReportingTime.reportingDay(end);
    final dayCount = endDay.difference(startDay).inDays + 1;
    if (dayCount <= 0 || dayCount > 62) return dailyUsage;

    final byDay = {
      for (final d in dailyUsage)
        DateTime(d.date.year, d.date.month, d.date.day): d.totalBytes,
    };
    return [
      for (var i = 0; i < dayCount; i++)
        DailyUsage(
          date: startDay.add(Duration(days: i)),
          totalBytes: byDay[startDay.add(Duration(days: i))] ?? 0,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────
            Row(
              children: [
                Icon(Icons.bar_chart_rounded,
                    size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Usage Overview',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const Spacer(),
                // Period selector dropdown
                DropdownButtonHideUnderline(
                  child: DropdownButton<DateFilterType>(
                    value: filter.type,
                    isDense: true,
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: DateFilterType.today,
                        child: Text('Today'),
                      ),
                      DropdownMenuItem(
                        value: DateFilterType.yesterday,
                        child: Text('Yesterday'),
                      ),
                      DropdownMenuItem(
                        value: DateFilterType.last7Days,
                        child: Text('Last 7 Days'),
                      ),
                      DropdownMenuItem(
                        value: DateFilterType.last30Days,
                        child: Text('Last 30 Days'),
                      ),
                      DropdownMenuItem(
                        value: DateFilterType.thisMonth,
                        child: Text('This Month'),
                      ),
                      DropdownMenuItem(
                        value: DateFilterType.custom,
                        child: Text('Custom Range'),
                      ),
                    ],
                    onChanged: (type) {
                      if (type == null) return;
                      if (type == DateFilterType.custom) {
                        _pickCustomRange(context);
                      } else {
                        onFilterChanged(DateFilterValue(type: type));
                      }
                    },
                  ),
                ),
              ],
            ),

            // Scope disclaimer (PD-02 / UX-03)
            const SizedBox(height: 2),
            Text(
              'Recorded usage (includes manual entries) • excludes live session',
              style: TextStyle(
                fontSize: 11.5,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.85),
              ),
            ),

            // Show custom range tap-to-edit label
            if (filter.type == DateFilterType.custom &&
                filter.customStart != null &&
                filter.customEnd != null) ...[
              const SizedBox(height: 2),
              GestureDetector(
                onTap: () => _pickCustomRange(context),
                child: Text(
                  filter.label,
                  style: TextStyle(
                    fontSize: 11,
                    color: colorScheme.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            if (isLoading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (errorMessage != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 28,
                      color: colorScheme.error,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      errorMessage!,
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onErrorContainer,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (onRetry != null) ...[
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: onRetry,
                        icon: const Icon(Icons.refresh_rounded, size: 16),
                        label: const Text('Retry'),
                      ),
                    ],
                  ],
                ),
              )
            else if (overviewData.totalBytes == 0)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.2),
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.history_toggle_off_rounded,
                      size: 32,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No recorded usage in this period',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Completed monitoring sessions and manual entries appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              // ── Metrics ─────────────────────────────────────────────
              _MetricRow(
                icon: Icons.download_rounded,
                label: 'Download',
                value: AppFormatters.formatBytes(overviewData.downloadBytes),
                color: Colors.blue,
              ),
              const SizedBox(height: 6),
              _MetricRow(
                icon: Icons.upload_rounded,
                label: 'Upload',
                value: AppFormatters.formatBytes(overviewData.uploadBytes),
                color: Colors.orange,
              ),
              const SizedBox(height: 6),
              _MetricRow(
                icon: Icons.sync_alt_rounded,
                label: 'Total',
                value: AppFormatters.formatBytes(overviewData.totalBytes),
                color: Colors.purple,
              ),

              const SizedBox(height: 16),

              // ── Bar chart ───────────────────────────────────────────
              UsageBarChart(dailyUsage: _paddedDailyUsage()),

              const SizedBox(height: 4),
              Text(
                'All recorded usage (measured, recovered & manual) · all networks',
                style: TextStyle(
                  fontSize: 10,
                  color: colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Private widgets ────────────────────────────────────────────────────────

class _MetricRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MetricRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(label,
            style:
                const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
              fontSize: 13, fontWeight: FontWeight.w700, color: color),
        ),
      ],
    );
  }
}
