import 'formatters.dart';
import 'reporting_time.dart';

enum DateFilterType {
  today,
  yesterday,
  thisWeek,
  last7Days,
  last30Days,
  thisMonth,
  custom,
  allTime,
}

class DateFilterValue {
  final DateFilterType type;
  final DateTime? customStart;
  final DateTime? customEnd;

  const DateFilterValue({
    this.type = DateFilterType.today,
    this.customStart,
    this.customEnd,
  });

  String get label {
    switch (type) {
      case DateFilterType.today:
        return 'Today';
      case DateFilterType.yesterday:
        return 'Yesterday';
      case DateFilterType.thisWeek:
        return 'This Week';
      case DateFilterType.last7Days:
        return 'Last 7 Days';
      case DateFilterType.last30Days:
        return 'Last 30 Days';
      case DateFilterType.thisMonth:
        return 'This Month';
      case DateFilterType.allTime:
        return 'All Time';
      case DateFilterType.custom:
        if (customStart != null && customEnd != null) {
          return '${AppFormatters.formatDate(customStart!)} – ${AppFormatters.formatDate(customEnd!)}';
        }
        return 'Custom Range';
    }
  }

  /// Resolves the filter into an `Africa/Cairo` (Decision D-08)
  /// `[startDate, endDate]` boundary, independent of device timezone.
  ///
  /// Pass [referenceTime] in tests to anchor against a fixed instant instead
  /// of the current system clock.
  (DateTime?, DateTime?) toDateRange([DateTime? referenceTime]) {
    final nowCairo = ReportingTime.toCairoWallTime(
      referenceTime ?? DateTime.now(),
    );

    switch (type) {
      case DateFilterType.allTime:
        return (null, null);

      case DateFilterType.today:
        final start = ReportingTime.startOfCairoDay(
          nowCairo.year,
          nowCairo.month,
          nowCairo.day,
        );
        final end = ReportingTime.endOfCairoDay(
          nowCairo.year,
          nowCairo.month,
          nowCairo.day,
        );
        return (start, end);

      case DateFilterType.yesterday:
        final start = ReportingTime.startOfCairoDay(
          nowCairo.year,
          nowCairo.month,
          nowCairo.day - 1,
        );
        final end = ReportingTime.endOfCairoDay(
          nowCairo.year,
          nowCairo.month,
          nowCairo.day - 1,
        );
        return (start, end);

      case DateFilterType.last7Days:
        final start = ReportingTime.startOfCairoDay(
          nowCairo.year,
          nowCairo.month,
          nowCairo.day - 6,
        );
        final end = ReportingTime.endOfCairoDay(
          nowCairo.year,
          nowCairo.month,
          nowCairo.day,
        );
        return (start, end);

      case DateFilterType.thisWeek:
        // Week starts on Monday, using Africa/Cairo reporting dates.
        final daysSinceMonday = nowCairo.weekday - DateTime.monday;
        final start = ReportingTime.startOfCairoDay(
          nowCairo.year,
          nowCairo.month,
          nowCairo.day - daysSinceMonday,
        );
        final end = ReportingTime.endOfCairoDay(
          nowCairo.year,
          nowCairo.month,
          nowCairo.day,
        );
        return (start, end);

      case DateFilterType.last30Days:
        final start = ReportingTime.startOfCairoDay(
          nowCairo.year,
          nowCairo.month,
          nowCairo.day - 29,
        );
        final end = ReportingTime.endOfCairoDay(
          nowCairo.year,
          nowCairo.month,
          nowCairo.day,
        );
        return (start, end);

      case DateFilterType.thisMonth:
        final start = ReportingTime.startOfCairoDay(
          nowCairo.year,
          nowCairo.month,
          1,
        );
        final end = ReportingTime.endOfCairoDay(
          nowCairo.year,
          nowCairo.month,
          nowCairo.day,
        );
        return (start, end);

      case DateFilterType.custom:
        if (customStart != null && customEnd != null) {
          if (customStart!.isAfter(customEnd!)) {
            throw ArgumentError('Start date cannot be after end date.');
          }
          final start = ReportingTime.startOfCairoDay(
            customStart!.year,
            customStart!.month,
            customStart!.day,
          );
          final end = ReportingTime.endOfCairoDay(
            customEnd!.year,
            customEnd!.month,
            customEnd!.day,
          );
          return (start, end);
        }
        return (null, null);
    }
  }
}

