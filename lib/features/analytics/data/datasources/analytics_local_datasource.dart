import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';

class AnalyticsLocalDataSource {
  final AppDatabase _db;

  AnalyticsLocalDataSource([AppDatabase? db]) : _db = db ?? AppDatabase.instance;

  Future<List<Session>> getSessionsForAnalytics({
    DateTime? startDate,
    DateTime? endDate,
    int? networkId,
    bool unassignedOnly = false,
  }) async {
    final query = _db.select(_db.sessions);

    if (unassignedOnly) {
      query.where((tbl) => tbl.networkId.isNull());
    } else if (networkId != null) {
      query.where((tbl) => tbl.networkId.equals(networkId));
    }

    if (startDate != null && endDate != null) {
      query.where(
        (tbl) =>
            tbl.startTime.isBiggerOrEqualValue(startDate) &
            tbl.startTime.isSmallerOrEqualValue(endDate),
      );
    } else if (startDate != null) {
      query.where((tbl) => tbl.startTime.isBiggerOrEqualValue(startDate));
    } else if (endDate != null) {
      query.where((tbl) => tbl.startTime.isSmallerOrEqualValue(endDate));
    }

    return query.get();
  }
}
