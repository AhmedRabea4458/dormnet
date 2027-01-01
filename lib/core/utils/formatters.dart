import 'reporting_time.dart';

class AppFormatters {
  const AppFormatters._();

  /// Format raw byte count into readable units (B, KB, MB, GB).
  static String formatBytes(int bytes) {
    if (bytes < 0) return '0 B';
    if (bytes < 1024) return '$bytes B';

    const kb = 1024;
    const mb = kb * 1024;
    const gb = mb * 1024;

    if (bytes < mb) {
      return '${(bytes / kb).toStringAsFixed(2)} KB';
    }
    if (bytes < gb) {
      return '${(bytes / mb).toStringAsFixed(2)} MB';
    }
    return '${(bytes / gb).toStringAsFixed(2)} GB';
  }

  /// Format duration into a readable "HH:MM:SS" or "MM:SS" string.
  static String formatDuration(Duration duration) {
    if (duration.isNegative) return '00:00';
    final h = duration.inHours;
    final m = duration.inMinutes % 60;
    final s = duration.inSeconds % 60;

    if (h > 0) {
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  /// Format date and time in `Africa/Cairo` reporting time (Decision D-08).
  static String formatDateTime(DateTime dt) {
    final cairo = ReportingTime.toCairoWallTime(dt);
    final month = _monthName(cairo.month);
    final day = cairo.day.toString().padLeft(2, '0');
    final year = cairo.year;
    final time = formatTime(dt);
    return '$month $day, $year • $time';
  }

  /// Format date only in `Africa/Cairo` reporting time (Decision D-08).
  static String formatDate(DateTime dt) {
    final cairo = ReportingTime.toCairoWallTime(dt);
    return _formatYmd(cairo.year, cairo.month, cairo.day);
  }

  /// Format an already-resolved calendar date (`year, month, day`, such as a
  /// [ReportingTime.reportingDay] bucket or a calendar date picker value)
  /// without applying an additional timezone conversion.
  static String formatCalendarDate(DateTime calendarDate) {
    return _formatYmd(
      calendarDate.year,
      calendarDate.month,
      calendarDate.day,
    );
  }

  static String _formatYmd(int year, int monthNum, int dayNum) {
    final month = _monthName(monthNum);
    final day = dayNum.toString().padLeft(2, '0');
    return '$month $day, $year';
  }

  /// Format time only in `Africa/Cairo` reporting time (Decision D-08).
  static String formatTime(DateTime dt, {bool withSeconds = false}) {
    final cairo = ReportingTime.toCairoWallTime(dt);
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

