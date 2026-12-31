import '../../../../core/utils/reporting_time.dart';
import '../../domain/repositories/analytics_repository.dart';
import '../datasources/analytics_local_datasource.dart';

/// Analytics repository implementation on top of [AnalyticsLocalDataSource].
///
/// Querying raw sessions is delegated to the DataSource, while analytical
/// aggregation, day bucketing, sorting, and summary metrics are computed here.
class AnalyticsRepositoryImpl implements AnalyticsRepository {
  final AnalyticsLocalDataSource _dataSource;

  AnalyticsRepositoryImpl({AnalyticsLocalDataSource? dataSource})
      : _dataSource = dataSource ?? AnalyticsLocalDataSource();

  @override
  Future<UsageOverviewData> getUsageOverview({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final rows = await _dataSource.getSessionsForAnalytics(
      startDate: startDate,
      endDate: endDate,
    );

    int dl = 0, ul = 0, total = 0;
    for (final s in rows) {
      dl += s.downloadBytes;
      ul += s.uploadBytes;
      total += s.totalBytes;
    }

    return UsageOverviewData(
      downloadBytes: dl,
      uploadBytes: ul,
      totalBytes: total,
    );
    // Note: UsageOverviewData is a simple totals-only aggregate used by the
    // Dashboard overview card; recordType breakdown is only surfaced in
    // UsageAnalysisData (see getUsageAnalysis below).
  }

  @override
  Future<List<DailyUsage>> getDailyUsage({
    DateTime? startDate,
    DateTime? endDate,
    int? networkId,
    bool unassignedOnly = false,
  }) async {
    final rows = await _dataSource.getSessionsForAnalytics(
      startDate: startDate,
      endDate: endDate,
      networkId: networkId,
      unassignedOnly: unassignedOnly,
    );

    final Map<DateTime, int> byDay = {};
    for (final s in rows) {
      final day = ReportingTime.reportingDay(s.startTime);
      byDay[day] = (byDay[day] ?? 0) + s.totalBytes;
    }

    return byDay.entries
        .map((e) => DailyUsage(date: e.key, totalBytes: e.value))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  @override
  Future<UsageAnalysisData> getUsageAnalysis({
    DateTime? startDate,
    DateTime? endDate,
    int? networkId,
    bool unassignedOnly = false,
  }) async {
    final rows = await _dataSource.getSessionsForAnalytics(
      startDate: startDate,
      endDate: endDate,
      networkId: networkId,
      unassignedOnly: unassignedOnly,
    );

    final Map<DateTime, int> byDay = {};
    int dl = 0, ul = 0, total = 0;
    int measured = 0, recovered = 0, manual = 0;
    for (final s in rows) {
      dl += s.downloadBytes;
      ul += s.uploadBytes;
      total += s.totalBytes;

      // Break down totals by recordType (MAN-04).
      switch (s.recordType) {
        case 'recovered':
          recovered += s.totalBytes;
        case 'manual':
          manual += s.totalBytes;
        default:
          measured += s.totalBytes;
      }

      final day = ReportingTime.reportingDay(s.startTime);
      byDay[day] = (byDay[day] ?? 0) + s.totalBytes;
    }

    final daily = byDay.entries
        .map((e) => DailyUsage(date: e.key, totalBytes: e.value))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    return UsageAnalysisData(
      downloadBytes: dl,
      uploadBytes: ul,
      totalBytes: total,
      sessionCount: rows.length,
      dailyUsage: daily,
      measuredBytes: measured,
      recoveredBytes: recovered,
      manualBytes: manual,
    );
  }
}
