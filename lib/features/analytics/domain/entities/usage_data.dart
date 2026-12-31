class UsageOverviewData {
  final int downloadBytes;
  final int uploadBytes;
  final int totalBytes;

  const UsageOverviewData({
    required this.downloadBytes,
    required this.uploadBytes,
    required this.totalBytes,
  });

  static const empty = UsageOverviewData(
    downloadBytes: 0,
    uploadBytes: 0,
    totalBytes: 0,
  );
}

class DailyUsage {
  final DateTime date; // reporting-day midnight
  final int totalBytes;
  final int downloadBytes;
  final int uploadBytes;

  const DailyUsage({
    required this.date,
    required this.totalBytes,
    this.downloadBytes = 0,
    this.uploadBytes = 0,
  });
}

/// Aggregate of every session that matches a Usage Analysis filter.
///
/// [dailyUsage] buckets a session by the local date of its **start time**. A
/// session that spans midnight is therefore counted once, on its start day;
/// the stored data has no per-day samples, so splitting it would mean making
/// numbers up.
///
/// [measuredBytes], [recoveredBytes] and [manualBytes] break the total down
/// by record type (MAN-04). They sum to [totalBytes].
class UsageAnalysisData {
  final int downloadBytes;
  final int uploadBytes;
  final int totalBytes;
  final int sessionCount;
  final List<DailyUsage> dailyUsage;

  /// Bytes from automatic live monitoring sessions.
  final int measuredBytes;

  /// Bytes recovered after a monitoring interruption (NFR-07).
  final int recoveredBytes;

  /// Bytes entered manually by the user (MAN-04).
  final int manualBytes;

  const UsageAnalysisData({
    required this.downloadBytes,
    required this.uploadBytes,
    required this.totalBytes,
    required this.sessionCount,
    required this.dailyUsage,
    this.measuredBytes = 0,
    this.recoveredBytes = 0,
    this.manualBytes = 0,
  });

  static const empty = UsageAnalysisData(
    downloadBytes: 0,
    uploadBytes: 0,
    totalBytes: 0,
    sessionCount: 0,
    dailyUsage: [],
    measuredBytes: 0,
    recoveredBytes: 0,
    manualBytes: 0,
  );

  bool get isEmpty => sessionCount == 0;

  /// True when any recovered or manual bytes exist and showing the breakdown
  /// adds meaningful information over the combined total.
  bool get hasBreakdown => recoveredBytes > 0 || manualBytes > 0;
}
