import 'package:equatable/equatable.dart';

enum DailyUsageStatusState {
  /// Usage was read and a valid positive daily limit is configured.
  ok,

  /// Usage was read successfully, but no positive daily limit is configured.
  noLimitConfigured,

  /// Usage or settings could not be read; never treated as confirmed zero usage.
  unavailable,
}

/// Result of calculating global daily usage for the current `Africa/Cairo`
/// reporting day (ALT-02).
///
/// Counts `measured` and `recovered` sessions only; `manual` entries are
/// explicitly excluded.
class DailyUsageStatus extends Equatable {
  final DailyUsageStatusState state;
  final DateTime reportingDay;

  /// Total eligible bytes (`measured + recovered`), or `null` when unavailable.
  final int? usedBytes;
  final int? measuredBytes;
  final int? recoveredBytes;

  /// Configured global daily limit in bytes, or `null` if unconfigured.
  final int? limitBytes;

  /// Remaining bytes before reaching [limitBytes], clamped at `0`.
  /// `null` when no limit is configured or usage is unavailable.
  final int? remainingBytes;

  /// Percentage of [limitBytes] consumed (e.g. `50.0` for 50%), or `null`
  /// when no limit is configured or usage is unavailable. Never `NaN`/`Infinity`.
  final double? usagePercentage;

  /// True iff usage is available, a positive limit is configured, and
  /// `usedBytes >= limitBytes`.
  final bool limitReached;

  final String? errorMessage;

  const DailyUsageStatus({
    required this.state,
    required this.reportingDay,
    required this.usedBytes,
    required this.measuredBytes,
    required this.recoveredBytes,
    required this.limitBytes,
    required this.remainingBytes,
    required this.usagePercentage,
    required this.limitReached,
    this.errorMessage,
  });

  factory DailyUsageStatus.unavailable({
    required DateTime reportingDay,
    required String errorMessage,
    int? limitBytes,
  }) {
    return DailyUsageStatus(
      state: DailyUsageStatusState.unavailable,
      reportingDay: reportingDay,
      usedBytes: null,
      measuredBytes: null,
      recoveredBytes: null,
      limitBytes: limitBytes,
      remainingBytes: null,
      usagePercentage: null,
      limitReached: false,
      errorMessage: errorMessage,
    );
  }

  bool get isUnavailable => state == DailyUsageStatusState.unavailable;
  bool get hasLimit => limitBytes != null && limitBytes! > 0;

  /// Returns all [thresholds] that have been reached or crossed using exact
  /// arbitrary-precision integer arithmetic (`used * 100 >= threshold * limit`).
  ///
  /// Returns an empty list when unavailable or when no positive limit is set.
  List<int> crossedThresholds(List<int> thresholds) {
    if (isUnavailable || !hasLimit || usedBytes == null) {
      return const [];
    }

    final usedBig = BigInt.from(usedBytes!);
    final limitBig = BigInt.from(limitBytes!);
    final hundred = BigInt.from(100);
    final lhs = usedBig * hundred;

    final crossed = <int>[];
    for (final threshold in thresholds) {
      if (threshold > 0 && lhs >= BigInt.from(threshold) * limitBig) {
        crossed.add(threshold);
      }
    }
    crossed.sort();
    return List.unmodifiable(crossed);
  }

  @override
  List<Object?> get props => [
        state,
        reportingDay,
        usedBytes,
        measuredBytes,
        recoveredBytes,
        limitBytes,
        remainingBytes,
        usagePercentage,
        limitReached,
        errorMessage,
      ];
}
