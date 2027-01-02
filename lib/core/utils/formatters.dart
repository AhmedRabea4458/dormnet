import 'package:intl/intl.dart';

import 'reporting_time.dart';

class AppFormatters {
  const AppFormatters._();

  /// Format raw byte count into readable units (B, KB, MB, GB).
  ///
  /// Preserves exact English output when [locale] is null or English, while
  /// formatting numeric digits with [NumberFormat] for non-English locales.
  static String formatBytes(int bytes, {String? locale}) {
    final isNonEn = locale != null && !locale.startsWith('en');
    if (bytes < 0) {
      return isNonEn ? '${NumberFormat.decimalPattern(locale).format(0)} B' : '0 B';
    }
    if (bytes < 1024) {
      final n = isNonEn
          ? NumberFormat.decimalPattern(locale).format(bytes)
          : '$bytes';
      return '$n B';
    }

    const kb = 1024;
    const mb = kb * 1024;
    const gb = mb * 1024;

    String fmtDec(double value) => isNonEn
        ? NumberFormat('#0.00', locale).format(value)
        : value.toStringAsFixed(2);

    if (bytes < mb) {
      return '${fmtDec(bytes / kb)} KB';
    }
    if (bytes < gb) {
      return '${fmtDec(bytes / mb)} MB';
    }
    return '${fmtDec(bytes / gb)} GB';
  }

  /// Format an integer count respecting [locale] when non-English.
  static String formatInt(int value, {String? locale}) {
    if (locale != null && !locale.startsWith('en')) {
      return NumberFormat.decimalPattern(locale).format(value);
    }
    return '$value';
  }

  /// Format a percentage integer/rounded value respecting [locale] when non-English.
  static String formatPercentNumber(num value, {int decimals = 0, String? locale}) {
    if (locale != null && !locale.startsWith('en')) {
      final pattern = decimals > 0 ? '#0.${'0' * decimals}' : '#0';
      return NumberFormat(pattern, locale).format(value);
    }
    return value.toStringAsFixed(decimals);
  }

  /// Format a pre-resolved calendar date (`year, month, day`, such as a
  /// reporting-day bucket or date-picker selection) without shifting timezones.
  static String formatCalendarDate(DateTime date, {String? locale}) {
    final clean = DateTime.utc(date.year, date.month, date.day);
    if (locale != null && !locale.startsWith('en')) {
      return DateFormat('MMM d, y', locale).format(clean);
    }
    final month = _monthName(clean.month);
    final day = clean.day.toString().padLeft(2, '0');
    return '$month $day, ${clean.year}';
  }

  /// Format compact `month/day` chart axis label respecting [locale].
  static String formatChartMonthDay(DateTime date, {String? locale}) {
    if (locale != null && !locale.startsWith('en')) {
      final m = NumberFormat.decimalPattern(locale).format(date.month);
      final d = NumberFormat.decimalPattern(locale).format(date.day);
      return '$m/$d';
    }
    return '${date.month}/${date.day}';
  }

  /// Format duration into a readable "HH:MM:SS" or "MM:SS" string.
  ///
  /// Preserves exact English output when [locale] is null or English, while
  /// formatting digits with [NumberFormat] for non-English locales.
  static String formatDuration(Duration duration, {String? locale}) {
    final isNonEn = locale != null && !locale.startsWith('en');
    String two(int value) => isNonEn
        ? NumberFormat('00', locale).format(value)
        : value.toString().padLeft(2, '0');

    if (duration.isNegative) return '${two(0)}:${two(0)}';
    final h = duration.inHours;
    final m = duration.inMinutes % 60;
    final s = duration.inSeconds % 60;

    if (h > 0) {
      return '${two(h)}:${two(m)}:${two(s)}';
    }
    return '${two(m)}:${two(s)}';
  }

  /// Format date and time in `Africa/Cairo` reporting time (Decision D-08).
  static String formatDateTime(DateTime dt, {String? locale}) {
    final cairo = ReportingTime.toCairoWallTime(dt);
    if (locale != null && !locale.startsWith('en')) {
      final formatted = DateFormat('MMM d, y • hh:mm a', locale).format(cairo);
      return formatted;
    }
    final month = _monthName(cairo.month);
    final day = cairo.day.toString().padLeft(2, '0');
    final year = cairo.year;
    final time = formatTime(dt, locale: locale);
    return '$month $day, $year • $time';
  }

  /// Format date only in `Africa/Cairo` reporting time (Decision D-08).
  static String formatDate(DateTime dt, {String? locale}) {
    final cairo = ReportingTime.toCairoWallTime(dt);
    if (locale != null && !locale.startsWith('en')) {
      return DateFormat('MMM d, y', locale).format(cairo);
    }
    final month = _monthName(cairo.month);
    final day = cairo.day.toString().padLeft(2, '0');
    final year = cairo.year;
    return '$month $day, $year';
  }

  /// Format time only in `Africa/Cairo` reporting time (Decision D-08).
  static String formatTime(
    DateTime dt, {
    bool withSeconds = false,
    String? locale,
  }) {
    final cairo = ReportingTime.toCairoWallTime(dt);
    if (locale != null && !locale.startsWith('en')) {
      return DateFormat(withSeconds ? 'hh:mm:ss a' : 'hh:mm a', locale)
          .format(cairo);
    }
    final hour24 = cairo.hour;
    final period = hour24 >= 12 ? 'PM' : 'AM';
    final hour12 = hour24 == 0 ? 12 : (hour24 > 12 ? hour24 - 12 : hour24);
    final m = cairo.minute.toString().padLeft(2, '0');

    if (withSeconds) {
      final s = cairo.second.toString().padLeft(2, '0');
      return '${hour12.toString().padLeft(2, '0')}:$m:$s $period';
    }
    return '${hour12.toString().padLeft(2, '0')}:$m $period';
  }

  static String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    if (month >= 1 && month <= 12) {
      return months[month - 1];
    }
    return '';
  }
}
