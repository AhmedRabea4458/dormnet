import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';

/// Persists which alert thresholds have been successfully delivered for each
/// `Africa/Cairo` reporting day (`YYYY-MM-DD`).
class AlertDeliveryLocalDataSource {
  final AppDatabase _db;

  AlertDeliveryLocalDataSource([AppDatabase? db])
      : _db = db ?? AppDatabase.instance;

  /// Returns all thresholds already delivered for [reportingDayKey].
  Future<Set<int>> getDeliveredThresholds(String reportingDayKey) async {
    final rows = await (_db.select(_db.dailyAlertDeliveries)
          ..where((tbl) => tbl.reportingDay.equals(reportingDayKey)))
        .get();
    return rows.map((row) => row.thresholdPercent).toSet();
  }

  /// Returns delivered threshold percentages mapped to their actual delivery
  /// timestamps for [reportingDayKey].
  Future<Map<int, DateTime>> getDeliveredThresholdTimes(
    String reportingDayKey,
  ) async {
    final rows = await (_db.select(_db.dailyAlertDeliveries)
          ..where((tbl) => tbl.reportingDay.equals(reportingDayKey)))
        .get();
    return {
      for (final row in rows) row.thresholdPercent: row.deliveredAt,
    };
  }

  /// Records a successful delivery. Uses `insertOrIgnore` so concurrent or
  /// retried writes for the same `(reportingDay, thresholdPercent)` stay safe.
  Future<void> markDelivered({
    required String reportingDayKey,
    required int thresholdPercent,
    required int notificationId,
    required DateTime deliveredAt,
  }) async {
    await _db.into(_db.dailyAlertDeliveries).insert(
          DailyAlertDeliveriesCompanion.insert(
            reportingDay: reportingDayKey,
            thresholdPercent: thresholdPercent,
            notificationId: notificationId,
            deliveredAt: deliveredAt,
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }
}
