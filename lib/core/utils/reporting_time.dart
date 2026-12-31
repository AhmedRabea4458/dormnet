/// Approved reporting-day timezone helper (**Decision D-08: `Africa/Cairo`**).
///
/// NetScope defines each reporting calendar day as `00:00:00.000` to
/// `23:59:59.999` in `Africa/Cairo`, independent of the device's local timezone.
/// This matches native Android's `TimeZone.getTimeZone("Africa/Cairo")` midnight
/// rotation without adding any external timezone package dependency.
///
/// Egypt DST (reinstated 2023):
/// - Starts: last Friday of April at 00:00 EET (22:00 UTC on the preceding Thursday) -> UTC+3
/// - Ends:   last Thursday of October at 24:00 EEST (21:00 UTC on that Thursday) -> UTC+2
class ReportingTime {
  const ReportingTime._();

  static const String timeZoneId = 'Africa/Cairo';
  static const Duration standardOffset = Duration(hours: 2);
  static const Duration daylightOffset = Duration(hours: 3);

  /// Returns the UTC offset for `Africa/Cairo` at [dateTime].
  static Duration offsetAt(DateTime dateTime) {
    final utc = dateTime.toUtc();
    if (utc.year < 2023) return standardOffset;

    final dstStartUtc = _lastWeekdayOfMonth(utc.year, DateTime.april, DateTime.friday)
        .subtract(standardOffset); // 22:00 UTC Thursday
    final dstEndUtc = _lastWeekdayOfMonth(utc.year, DateTime.october, DateTime.thursday)
        .add(const Duration(days: 1))
        .subtract(daylightOffset); // 21:00 UTC Thursday

    final isDst = !utc.isBefore(dstStartUtc) && utc.isBefore(dstEndUtc);
    return isDst ? daylightOffset : standardOffset;
  }

  /// Returns a UTC-marked [DateTime] whose fields represent the `Africa/Cairo`
  /// wall-clock date and time for [dateTime].
  ///
  /// Use this only for reading year/month/day/hour/minute/second components
  /// or formatting — never persist it as a real UTC instant.
  static DateTime toCairoWallTime(DateTime dateTime) {
    final utc = dateTime.toUtc();
    return utc.add(offsetAt(utc));
  }

  /// Returns the calendar day bucket (`year, month, day` at midnight) in
  /// `Africa/Cairo` for [dateTime].
  static DateTime reportingDay(DateTime dateTime) {
    final cairo = toCairoWallTime(dateTime);
    return DateTime(cairo.year, cairo.month, cairo.day);
  }

  /// Returns the exact real instant corresponding to `00:00:00.000` on
  /// `(year, month, day)` in `Africa/Cairo` (as a UTC [DateTime]).
  static DateTime startOfCairoDay(int year, int month, int day) {
    final naiveUtc = DateTime.utc(year, month, day);
    // Estimate using standard offset, then refine with the offset at that instant.
    final approx = naiveUtc.subtract(standardOffset);
    final actualOffset = offsetAt(approx);
    return naiveUtc.subtract(actualOffset);
  }

  /// Returns the exact real instant corresponding to `23:59:59.999` on
  /// `(year, month, day)` in `Africa/Cairo` (as a UTC [DateTime]).
  static DateTime endOfCairoDay(int year, int month, int day) {
    final nextDayStart = startOfCairoDay(year, month, day + 1);
    return nextDayStart.subtract(const Duration(milliseconds: 1));
  }

  /// Returns the `(start, end)` instants for the `Africa/Cairo` calendar day
  /// containing [dateTime].
  static (DateTime start, DateTime end) dayBounds(DateTime dateTime) {
    final cairo = toCairoWallTime(dateTime);
    return (
      startOfCairoDay(cairo.year, cairo.month, cairo.day),
      endOfCairoDay(cairo.year, cairo.month, cairo.day),
    );
  }

  /// Midnight UTC of the last occurrence of [weekday] in `(year, month)`.
  static DateTime _lastWeekdayOfMonth(int year, int month, int weekday) {
    final lastDayOfMonth = DateTime.utc(year, month + 1, 0);
    final diff = (lastDayOfMonth.weekday - weekday + 7) % 7;
    return DateTime.utc(year, month, lastDayOfMonth.day - diff);
  }
}
