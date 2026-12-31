import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/daily_usage_alert_settings.dart';

/// Local Drift persistence for the singleton global daily alert settings row.
class AlertSettingsLocalDataSource {
  static const int singletonRowId = 1;

  final AppDatabase _db;

  AlertSettingsLocalDataSource([AppDatabase? db])
      : _db = db ?? AppDatabase.instance;

  Future<DailyUsageAlertSettings> readSettings() async {
    final row = await (_db.select(_db.dailyAlertSettings)
          ..where((tbl) => tbl.id.equals(singletonRowId)))
        .getSingleOrNull();

    if (row == null) return DailyUsageAlertSettings.defaults;

    List<int> parsedThresholds = DailyUsageAlertSettings.defaultThresholds;
    try {
      final decoded = jsonDecode(row.thresholdsJson);
      if (decoded is List) {
        final values = decoded
            .whereType<num>()
            .map((e) => e.toInt())
            .toList(growable: false);
        parsedThresholds =
            DailyUsageAlertSettings.validateAndSortThresholds(values);
      }
    } catch (_) {
      parsedThresholds = DailyUsageAlertSettings.defaultThresholds;
    }

    final safeLimit =
        (row.dailyLimitBytes != null && row.dailyLimitBytes! > 0)
            ? row.dailyLimitBytes
            : null;

    return DailyUsageAlertSettings(
      enabled: row.alertsEnabled,
      dailyLimitBytes: safeLimit,
      thresholds: parsedThresholds,
    );
  }

  Future<void> writeSettings(DailyUsageAlertSettings settings) async {
    final companion = DailyAlertSettingsCompanion(
      id: const Value(singletonRowId),
      alertsEnabled: Value(settings.enabled),
      dailyLimitBytes: Value(settings.dailyLimitBytes),
      thresholdsJson: Value(jsonEncode(settings.thresholds)),
    );

    await _db.into(_db.dailyAlertSettings).insertOnConflictUpdate(companion);
  }
}
