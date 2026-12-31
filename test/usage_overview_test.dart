import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/utils/date_filter.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';
import 'package:dormnet_mini/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:dormnet_mini/features/analytics/domain/entities/usage_data.dart';

void main() {
  late AppDatabase db;
  late AnalyticsRepositoryImpl repo;

  // Fixed reference time: Thursday, 13 Nov 2026, 12:00
  final ref = DateTime(2026, 11, 13, 12, 0);

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    repo = AnalyticsRepositoryImpl(dataSource: AnalyticsLocalDataSource(db));
  });

  tearDown(() async {
    await db.close();
  });

  // ── Helpers ──────────────────────────────────────────────────────────────────

  Future<void> insertSession({
    int? networkId,
    required DateTime startTime,
    required DateTime endTime,
    int durationSeconds = 60,
    int downloadBytes = 0,
    int uploadBytes = 0,
    int? totalBytes,
  }) async {
    await db.into(db.sessions).insert(SessionsCompanion.insert(
          networkId: Value(networkId),
          startTime: startTime,
          endTime: endTime,
          durationSeconds: durationSeconds,
          downloadBytes: downloadBytes,
          uploadBytes: uploadBytes,
          totalBytes: totalBytes ?? (downloadBytes + uploadBytes),
        ));
  }

  // ── Tests ─────────────────────────────────────────────────────────────────────

  group('UsageOverview aggregation tests', () {
    test('1. correct download, upload, total aggregation', () async {
      await insertSession(
        startTime: DateTime(2026, 11, 13, 10, 0),
        endTime: DateTime(2026, 11, 13, 10, 5),
        downloadBytes: 100,
        uploadBytes: 50,
        totalBytes: 150,
      );
      await insertSession(
        startTime: DateTime(2026, 11, 13, 11, 0),
        endTime: DateTime(2026, 11, 13, 11, 5),
        downloadBytes: 200,
        uploadBytes: 80,
        totalBytes: 280,
      );

      final overview = await repo.getUsageOverview(
        startDate: DateTime(2026, 11, 13),
        endDate: DateTime(2026, 11, 13, 23, 59, 59, 999),
      );

      expect(overview.downloadBytes, 300);
      expect(overview.uploadBytes, 130);
      expect(overview.totalBytes, 430);
    });

    test('2. today filter includes sessions today, excludes yesterday', () async {
      // Session today
      await insertSession(
        startTime: DateTime(2026, 11, 13, 9, 0),
        endTime: DateTime(2026, 11, 13, 9, 5),
        downloadBytes: 500,
        uploadBytes: 100,
        totalBytes: 600,
      );
      // Session yesterday — must NOT be included
      await insertSession(
        startTime: DateTime(2026, 11, 12, 9, 0),
        endTime: DateTime(2026, 11, 12, 9, 5),
        downloadBytes: 999,
        uploadBytes: 999,
        totalBytes: 1998,
      );

      final filter = const DateFilterValue(type: DateFilterType.today);
      final (start, end) = filter.toDateRange(ref);
      final overview =
          await repo.getUsageOverview(startDate: start, endDate: end);

      expect(overview.downloadBytes, 500);
      expect(overview.uploadBytes, 100);
      expect(overview.totalBytes, 600);
    });

    test('3. yesterday filter returns only yesterday sessions', () async {
      await insertSession(
        startTime: DateTime(2026, 11, 12, 15, 0),
        endTime: DateTime(2026, 11, 12, 15, 5),
        downloadBytes: 300,
        uploadBytes: 200,
        totalBytes: 500,
      );
      // Today — excluded
      await insertSession(
        startTime: DateTime(2026, 11, 13, 9, 0),
        endTime: DateTime(2026, 11, 13, 9, 5),
        downloadBytes: 100,
        uploadBytes: 50,
        totalBytes: 150,
      );

      final filter = const DateFilterValue(type: DateFilterType.yesterday);
      final (start, end) = filter.toDateRange(ref);
      final overview =
          await repo.getUsageOverview(startDate: start, endDate: end);

      expect(overview.downloadBytes, 300);
      expect(overview.uploadBytes, 200);
      expect(overview.totalBytes, 500);
    });

    test('4. last 7 days includes within range, excludes older', () async {
      // 6 days ago (day 7 of the range, included)
      await insertSession(
        startTime: DateTime(2026, 11, 7, 10, 0),
        endTime: DateTime(2026, 11, 7, 10, 5),
        downloadBytes: 100,
        uploadBytes: 0,
        totalBytes: 100,
      );
      // 8 days ago (excluded)
      await insertSession(
        startTime: DateTime(2026, 11, 5, 10, 0),
        endTime: DateTime(2026, 11, 5, 10, 5),
        downloadBytes: 999,
        uploadBytes: 0,
        totalBytes: 999,
      );

      final filter = const DateFilterValue(type: DateFilterType.last7Days);
      final (start, end) = filter.toDateRange(ref);
      final overview =
          await repo.getUsageOverview(startDate: start, endDate: end);

      expect(overview.totalBytes, 100);
    });

    test('5. last 30 days includes within range, excludes older', () async {
      // 29 days ago (included)
      await insertSession(
        startTime: DateTime(2026, 10, 15, 10, 0),
        endTime: DateTime(2026, 10, 15, 10, 5),
        downloadBytes: 200,
        uploadBytes: 0,
        totalBytes: 200,
      );
      // 31 days ago (excluded)
      await insertSession(
        startTime: DateTime(2026, 10, 13, 10, 0),
        endTime: DateTime(2026, 10, 13, 10, 5),
        downloadBytes: 999,
        uploadBytes: 0,
        totalBytes: 999,
      );

      final filter = const DateFilterValue(type: DateFilterType.last30Days);
      final (start, end) = filter.toDateRange(ref);
      final overview =
          await repo.getUsageOverview(startDate: start, endDate: end);

      expect(overview.totalBytes, 200);
    });

    test('6. this month filter includes only current month sessions', () async {
      // Nov 1 (included)
      await insertSession(
        startTime: DateTime(2026, 11, 1, 10, 0),
        endTime: DateTime(2026, 11, 1, 10, 5),
        downloadBytes: 400,
        uploadBytes: 0,
        totalBytes: 400,
      );
      // Oct 31 (excluded)
      await insertSession(
        startTime: DateTime(2026, 10, 31, 10, 0),
        endTime: DateTime(2026, 10, 31, 10, 5),
        downloadBytes: 999,
        uploadBytes: 0,
        totalBytes: 999,
      );

      final filter = const DateFilterValue(type: DateFilterType.thisMonth);
      final (start, end) = filter.toDateRange(ref);
      final overview =
          await repo.getUsageOverview(startDate: start, endDate: end);

      expect(overview.totalBytes, 400);
    });

    test('7. custom range works; invalid range throws ArgumentError', () async {
      await insertSession(
        startTime: DateTime(2026, 11, 10, 10, 0),
        endTime: DateTime(2026, 11, 10, 10, 5),
        downloadBytes: 100,
        uploadBytes: 0,
        totalBytes: 100,
      );
      await insertSession(
        startTime: DateTime(2026, 11, 11, 10, 0),
        endTime: DateTime(2026, 11, 11, 10, 5),
        downloadBytes: 200,
        uploadBytes: 0,
        totalBytes: 200,
      );

      const filter = DateFilterValue(
        type: DateFilterType.custom,
        customStart: null, // will be overridden below
        customEnd: null,
      );
      final validFilter = DateFilterValue(
        type: DateFilterType.custom,
        customStart: DateTime(2026, 11, 10),
        customEnd: DateTime(2026, 11, 11),
      );
      final (start, end) = validFilter.toDateRange();
      final overview =
          await repo.getUsageOverview(startDate: start, endDate: end);
      expect(overview.totalBytes, 300);

      // Invalid: start after end
      final invalidFilter = DateFilterValue(
        type: DateFilterType.custom,
        customStart: DateTime(2026, 11, 15),
        customEnd: DateTime(2026, 11, 10),
      );
      expect(() => invalidFilter.toDateRange(), throwsArgumentError);

      // Suppress unused warning
      expect(filter.type, DateFilterType.custom);
    });

    test('8. sessions outside period are excluded', () async {
      await insertSession(
        startTime: DateTime(2026, 11, 13, 10, 0),
        endTime: DateTime(2026, 11, 13, 10, 5),
        downloadBytes: 100,
        uploadBytes: 0,
        totalBytes: 100,
      );
      // Outside: Nov 14
      await insertSession(
        startTime: DateTime(2026, 11, 14, 10, 0),
        endTime: DateTime(2026, 11, 14, 10, 5),
        downloadBytes: 999,
        uploadBytes: 0,
        totalBytes: 999,
      );

      final overview = await repo.getUsageOverview(
        startDate: DateTime(2026, 11, 13),
        endDate: DateTime(2026, 11, 13, 23, 59, 59),
      );
      expect(overview.totalBytes, 100);
    });

    test('9. empty period returns zeros', () async {
      final overview = await repo.getUsageOverview(
        startDate: DateTime(2026, 11, 13),
        endDate: DateTime(2026, 11, 13, 23, 59, 59, 999),
      );
      expect(overview.downloadBytes, 0);
      expect(overview.uploadBytes, 0);
      expect(overview.totalBytes, 0);
    });

    test(
        '10. daily grouping: same day summed; different days separate entries',
        () async {
      // Two sessions on Nov 13
      await insertSession(
        startTime: DateTime(2026, 11, 13, 9, 0),
        endTime: DateTime(2026, 11, 13, 9, 5),
        totalBytes: 100,
      );
      await insertSession(
        startTime: DateTime(2026, 11, 13, 14, 0),
        endTime: DateTime(2026, 11, 13, 14, 5),
        totalBytes: 200,
      );
      // One session on Nov 12
      await insertSession(
        startTime: DateTime(2026, 11, 12, 10, 0),
        endTime: DateTime(2026, 11, 12, 10, 5),
        totalBytes: 50,
      );

      final daily = await repo.getDailyUsage(
        startDate: DateTime(2026, 11, 12),
        endDate: DateTime(2026, 11, 13, 23, 59, 59),
      );

      expect(daily.length, 2);
      final nov12 = daily.firstWhere((d) => d.date.day == 12);
      final nov13 = daily.firstWhere((d) => d.date.day == 13);
      expect(nov12.totalBytes, 50);
      expect(nov13.totalBytes, 300); // 100 + 200
    });

    test('11. active session not included in overview (not yet persisted)',
        () async {
      // DB is empty — simulates a live-only session
      final overview = await repo.getUsageOverview(
        startDate: DateTime(2026, 11, 13),
        endDate: DateTime(2026, 11, 13, 23, 59, 59),
      );
      expect(overview.totalBytes, 0);
    });

    test('12. after stop+persist, getUsageOverview returns updated data',
        () async {
      // Simulate saveSession (called on Stop)
      await insertSession(
        networkId: null,
        startTime: DateTime(2026, 11, 13, 10, 0),
        endTime: DateTime(2026, 11, 13, 10, 5),
        durationSeconds: 300,
        downloadBytes: 150,
        uploadBytes: 75,
        totalBytes: 225,
      );

      final overview = await repo.getUsageOverview(
        startDate: DateTime(2026, 11, 13),
        endDate: DateTime(2026, 11, 13, 23, 59, 59, 999),
      );
      expect(overview.downloadBytes, 150);
      expect(overview.uploadBytes, 75);
      expect(overview.totalBytes, 225);
    });

    test('13. UsageOverviewData.empty has all zeros', () {
      const empty = UsageOverviewData.empty;
      expect(empty.downloadBytes, 0);
      expect(empty.uploadBytes, 0);
      expect(empty.totalBytes, 0);
    });
  });
}

