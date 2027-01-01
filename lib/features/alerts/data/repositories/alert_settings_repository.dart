import '../../../../core/utils/app_error_code.dart';
import '../../domain/entities/daily_usage_alert_settings.dart';
import '../datasources/alert_settings_local_datasource.dart';

/// Repository managing persisted global daily usage alert settings (ALT-01).
class AlertSettingsRepository {
  final AlertSettingsLocalDataSource _localDataSource;

  AlertSettingsRepository({
    AlertSettingsLocalDataSource? localDataSource,
  }) : _localDataSource = localDataSource ?? AlertSettingsLocalDataSource();

  /// Returns the persisted settings, or safe defaults if none were saved yet.
  Future<DailyUsageAlertSettings> getSettings() =>
      _localDataSource.readSettings();

  /// Validates and persists the full [settings] object.
  Future<DailyUsageAlertSettings> saveSettings(
    DailyUsageAlertSettings settings,
  ) async {
    DailyUsageAlertSettings.validateLimitBytes(settings.dailyLimitBytes);
    if (settings.enabled && settings.dailyLimitBytes == null) {
      throw const AlertSettingsValidationException(
        'Cannot enable daily usage alerts without a positive daily limit.',
        code: AppErrorCode.alertsEnableWithoutLimit,
      );
    }
    final normalizedThresholds =
        DailyUsageAlertSettings.validateAndSortThresholds(settings.thresholds);

    final normalized = DailyUsageAlertSettings(
      enabled: settings.enabled,
      dailyLimitBytes: settings.dailyLimitBytes,
      thresholds: normalizedThresholds,
    );

    await _localDataSource.writeSettings(normalized);
    return normalized;
  }

  /// Enables or disables alerts without clearing the limit or thresholds.
  Future<DailyUsageAlertSettings> setEnabled(bool enabled) async {
    final current = await getSettings();
    return saveSettings(current.copyWith(enabled: enabled));
  }

  /// Updates the global daily limit (in exact integer bytes) while preserving
  /// the enabled flag and thresholds. Pass `null` to clear the limit.
  Future<DailyUsageAlertSettings> setDailyLimitBytes(int? limitBytes) async {
    DailyUsageAlertSettings.validateLimitBytes(limitBytes);
    final current = await getSettings();
    return saveSettings(
      limitBytes == null
          ? current.copyWith(clearDailyLimit: true)
          : current.copyWith(dailyLimitBytes: limitBytes),
    );
  }

  /// Updates alert percentage thresholds while preserving the enabled flag
  /// and configured limit.
  Future<DailyUsageAlertSettings> setThresholds(List<int> thresholds) async {
    final normalizedThresholds =
        DailyUsageAlertSettings.validateAndSortThresholds(thresholds);
    final current = await getSettings();
    return saveSettings(current.copyWith(thresholds: normalizedThresholds));
  }
}
