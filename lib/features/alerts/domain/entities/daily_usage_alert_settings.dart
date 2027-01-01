import 'package:equatable/equatable.dart';

import '../../../../core/utils/app_error_code.dart';

/// Thrown when daily usage alert settings fail validation.
class AlertSettingsValidationException implements Exception {
  final String message;
  final AppErrorCode? code;
  final String? detail;
  const AlertSettingsValidationException(this.message, {this.code, this.detail});

  @override
  String toString() => message;
}

/// Global Daily Usage Alert settings (ALT-01).
///
/// One global limit applies across all networks for the current `Africa/Cairo`
/// reporting day (Decision D-08), counting `measured` and `recovered` usage
/// only (excluding `manual` entries).
class DailyUsageAlertSettings extends Equatable {
  /// Default alert percentage thresholds.
  static const List<int> defaultThresholds = [50, 80, 100];

  /// Binary gigabyte multiplier matching `AppFormatters.formatBytes` (1 GiB = 1024^3 B).
  static const int bytesPerGb = 1024 * 1024 * 1024;

  /// Maximum valid integer byte value (signed 64-bit max).
  static const int maxLimitBytes = 0x7FFFFFFFFFFFFFFF;

  /// Maximum allowed threshold percentage value.
  static const int maxThresholdPercent = 100;

  final bool enabled;
  final int? dailyLimitBytes;
  final List<int> thresholds;

  const DailyUsageAlertSettings({
    this.enabled = false,
    this.dailyLimitBytes,
    this.thresholds = defaultThresholds,
  });

  /// Safe default configuration: alerts disabled, no limit set, 50/80/100%.
  static const defaults = DailyUsageAlertSettings();

  /// Converts a positive gigabyte value [gb] into exact integer bytes.
  ///
  /// Uses `1024 * 1024 * 1024` bytes per GB to stay consistent with
  /// `AppFormatters.formatBytes`. Throws [AlertSettingsValidationException]
  /// if [gb] is non-finite, non-positive, or overflows signed 64-bit int.
  static int gbToBytes(num gb) {
    if (gb.isNaN || gb.isInfinite) {
      throw const AlertSettingsValidationException(
        'Daily limit must be a finite number.',
        code: AppErrorCode.alertsNonFinite,
      );
    }
    if (gb <= 0) {
      throw const AlertSettingsValidationException(
        'Daily limit must be greater than zero.',
        code: AppErrorCode.alertsNotPositive,
      );
    }

    final maxGb = maxLimitBytes / bytesPerGb;
    if (gb >= maxGb) {
      throw const AlertSettingsValidationException(
        'Daily limit exceeds the maximum supported value.',
        code: AppErrorCode.alertsExceedsMax,
      );
    }

    final bytes = (gb.toDouble() * bytesPerGb).round();
    if (bytes <= 0) {
      throw const AlertSettingsValidationException(
        'Daily limit must be at least 1 byte.',
        code: AppErrorCode.alertsBelowOneByte,
      );
    }
    return bytes;
  }

  /// Validates [limitBytes]. `null` is allowed (meaning no limit configured).
  static void validateLimitBytes(int? limitBytes) {
    if (limitBytes == null) return;
    if (limitBytes <= 0) {
      throw const AlertSettingsValidationException(
        'Daily limit bytes must be greater than zero.',
        code: AppErrorCode.alertsLimitBytesNotPositive,
      );
    }
  }

  /// Validates and returns a sorted copy of [thresholds].
  ///
  /// Thresholds must be non-empty, strictly positive, unique, and
  /// `<= maxThresholdPercent`.
  static List<int> validateAndSortThresholds(List<int> thresholds) {
    if (thresholds.isEmpty) {
      throw const AlertSettingsValidationException(
        'At least one alert threshold is required.',
        code: AppErrorCode.alertsThresholdsEmpty,
      );
    }

    final seen = <int>{};
    for (final value in thresholds) {
      if (value <= 0 || value > maxThresholdPercent) {
        throw AlertSettingsValidationException(
          'Alert threshold must be between 1 and $maxThresholdPercent.',
          code: AppErrorCode.alertsThresholdRange,
        );
      }
      if (!seen.add(value)) {
        throw AlertSettingsValidationException(
          'Duplicate alert threshold: $value%.',
          code: AppErrorCode.alertsDuplicateThreshold,
          detail: '$value',
        );
      }
    }

    final sorted = List<int>.from(seen)..sort();
    return List.unmodifiable(sorted);
  }

  DailyUsageAlertSettings copyWith({
    bool? enabled,
    int? dailyLimitBytes,
    bool clearDailyLimit = false,
    List<int>? thresholds,
  }) {
    return DailyUsageAlertSettings(
      enabled: enabled ?? this.enabled,
      dailyLimitBytes:
          clearDailyLimit ? null : (dailyLimitBytes ?? this.dailyLimitBytes),
      thresholds: thresholds ?? this.thresholds,
    );
  }

  @override
  List<Object?> get props => [enabled, dailyLimitBytes, thresholds];
}
