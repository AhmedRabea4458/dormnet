import '../../../../core/utils/reporting_time.dart';
import '../../../analytics/data/datasources/analytics_local_datasource.dart';
import '../../data/repositories/alert_settings_repository.dart';
import '../entities/daily_usage_status.dart';

/// Deterministic daily usage calculator for global daily alerts (ALT-02).
///
/// Aggregates `measured` and `recovered` sessions (including Unassigned
/// recovered records) for the current `Africa/Cairo` reporting day (Decision
/// D-08), while explicitly excluding `manual` historical entries.
class DailyUsageCalculator {
  final AnalyticsLocalDataSource _analyticsLocalDataSource;
  final AlertSettingsRepository _settingsRepository;

  DailyUsageCalculator({
    AnalyticsLocalDataSource? analyticsLocalDataSource,
    AlertSettingsRepository? settingsRepository,
  })  : _analyticsLocalDataSource =
            analyticsLocalDataSource ?? AnalyticsLocalDataSource(),
        _settingsRepository = settingsRepository ?? AlertSettingsRepository();

  /// Calculates daily usage status at [referenceTime] (defaults to now).
  ///
  /// Pass [limitBytesOverride] when the caller already loaded settings or
  /// wants to evaluate a candidate limit without re-querying settings storage.
  Future<DailyUsageStatus> calculate({
    DateTime? referenceTime,
    int? limitBytesOverride,
    bool useLimitOverride = false,
  }) async {
    final now = referenceTime ?? DateTime.now();
    final day = ReportingTime.reportingDay(now);
    final (start, end) = ReportingTime.dayBounds(now);

    int? limitBytes;
    try {
      if (useLimitOverride) {
        limitBytes = (limitBytesOverride != null && limitBytesOverride > 0)
            ? limitBytesOverride
            : null;
      } else {
        final settings = await _settingsRepository.getSettings();
        limitBytes =
            (settings.dailyLimitBytes != null && settings.dailyLimitBytes! > 0)
                ? settings.dailyLimitBytes
                : null;
      }
    } catch (e) {
      return DailyUsageStatus.unavailable(
        reportingDay: day,
        errorMessage: 'Failed to read daily alert settings: $e',
      );
    }

    try {
      final rows = await _analyticsLocalDataSource.getSessionsForAnalytics(
        startDate: start,
        endDate: end,
      );

      final seenIds = <int>{};
      int measured = 0;
      int recovered = 0;

      for (final session in rows) {
        // Defensive guard against double counting if a query returns duplicates.
        if (!seenIds.add(session.id)) continue;

        final bytes = session.totalBytes;
        if (bytes < 0) continue;

        switch (session.recordType) {
          case 'measured':
            measured += bytes;
            break;
          case 'recovered':
            recovered += bytes;
            break;
          case 'manual':
            // Explicitly excluded from daily usage alerts.
            break;
          default:
            // Unknown record types are never fabricated into alert usage.
            break;
        }
      }

      final usedBytes = measured + recovered;

      if (limitBytes == null || limitBytes <= 0) {
        return DailyUsageStatus(
          state: DailyUsageStatusState.noLimitConfigured,
          reportingDay: day,
          usedBytes: usedBytes,
          measuredBytes: measured,
          recoveredBytes: recovered,
          limitBytes: null,
          remainingBytes: null,
          usagePercentage: null,
          limitReached: false,
        );
      }

      final remaining = usedBytes >= limitBytes ? 0 : limitBytes - usedBytes;
      final percentage = _computePercentage(usedBytes, limitBytes);
      final reached = usedBytes >= limitBytes;

      return DailyUsageStatus(
        state: DailyUsageStatusState.ok,
        reportingDay: day,
        usedBytes: usedBytes,
        measuredBytes: measured,
        recoveredBytes: recovered,
        limitBytes: limitBytes,
        remainingBytes: remaining,
        usagePercentage: percentage,
        limitReached: reached,
      );
    } catch (e) {
      return DailyUsageStatus.unavailable(
        reportingDay: day,
        limitBytes: limitBytes,
        errorMessage: 'Failed to read daily usage: $e',
      );
    }
  }

  /// Computes percentage without integer overflow or `NaN`/`Infinity`.
  static double _computePercentage(int usedBytes, int limitBytes) {
    if (limitBytes <= 0 || usedBytes <= 0) return 0.0;
    final raw = (usedBytes / limitBytes) * 100.0;
    if (raw.isNaN || raw.isInfinite) return 0.0;
    return raw;
  }
}
