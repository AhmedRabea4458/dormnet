import '../entities/usage_data.dart';

export '../entities/usage_data.dart';

/// Read-only data contract of the Analytics feature.
abstract interface class AnalyticsRepository {
  /// Aggregate usage totals for sessions within the given date range.
  Future<UsageOverviewData> getUsageOverview({
    DateTime? startDate,
    DateTime? endDate,
  });

  /// Per-day totals grouped by local date, sorted ascending.
  Future<List<DailyUsage>> getDailyUsage({
    DateTime? startDate,
    DateTime? endDate,
    int? networkId,
    bool unassignedOnly = false,
  });

  /// Totals, session count and daily buckets for the Usage Analysis card.
  Future<UsageAnalysisData> getUsageAnalysis({
    DateTime? startDate,
    DateTime? endDate,
    int? networkId,
    bool unassignedOnly = false,
  });
}
