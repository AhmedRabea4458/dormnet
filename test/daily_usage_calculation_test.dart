import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/features/alerts/data/datasources/alert_settings_local_datasource.dart';
import 'package:dormnet_mini/features/alerts/data/repositories/alert_settings_repository.dart';
import 'package:dormnet_mini/features/alerts/domain/entities/daily_usage_alert_settings.dart';
import 'package:dormnet_mini/features/alerts/domain/entities/daily_usage_status.dart';
import 'package:dormnet_mini/features/alerts/domain/usecases/calculate_daily_usage.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';

/// Test double that returns controlled/duplicate sessions or throws on read.
class _FakeAnalyticsDataSource extends AnalyticsLocalDataSource {
  final Future<List<Session>> Function() handler;
  _FakeAnalyticsDataSource(AppDatabase db, this.handler) : super(db);

  @override
  Future<List<Session>> getSessionsForAnalytics({
    DateTime? startDate,
    DateTime? endDate,
    int? networkId,
    bool unassignedOnly = false,
  }) =>
      handler();
}

void main() {
  late AppDatabase db;
  late AlertSettingsRepository settingsRepo;
  late DailyUsageCalculator calculator;

  // Fixed reference: 2026-11-20 12:00 UTC (14:00 Africa/Cairo EET).
  final ref = DateTime.utc(2026, 11, 20, 12, 0);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settingsRepo = AlertSettingsRepository(
      localDataSource: AlertSettingsLocalDataSource(db),
    );
    calculator = DailyUsageCalculator(
      analyticsLocalDataSource: AnalyticsLocalDataSource(db),
      settingsRepository: settingsRepo,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> insertSession({
    required DateTime startTime,
    required int totalBytes,
    String recordType = 'measured',
    int? networkId,
    String? sourceUuid,
  }) async {
    await db.into(db.sessions).insert(SessionsCompanion.insert(
          networkId: Value(networkId),
          startTime: startTime,
          endTime: startTime.add(const Duration(minutes: 5)),
          durationSeconds: 300,
          downloadBytes: totalBytes,
          uploadBytes: 0,
          totalBytes: totalBytes,
          recordType: Value(recordType),
          sourceUuid: Value(sourceUuid),
        ));
  }

  group('ALT-02: DailyUsageCalculator', () {
    test('counts measured-only usage accurately', () async {
      await settingsRepo.setDailyLimitBytes(1000);
      await insertSession(startTime: ref, totalBytes: 300, recordType: 'measured');
      await insertSession(
        startTime: ref.add(const Duration(hours: 1)),
        totalBytes: 200,
        recordType: 'measured',
      );

      final status = await calculator.calculate(referenceTime: ref);
      expect(status.state, DailyUsageStatusState.ok);
      expect(status.usedBytes, 500);
      expect(status.measuredBytes, 500);
      expect(status.recoveredBytes, 0);
      expect(status.remainingBytes, 500);
      expect(status.usagePercentage, closeTo(50.0, 0.0001));
      expect(status.limitReached, isFalse);
      expect(status.crossedThresholds(const [50, 80, 100]), const [50]);
    });

    test('counts recovered-only usage including Unassigned recovered records', () async {
      await settingsRepo.setDailyLimitBytes(1000);
      await insertSession(
        startTime: ref,
        totalBytes: 850,
        recordType: 'recovered',
        networkId: null,
        sourceUuid: 'gap-1_recovered',
      );

      final status = await calculator.calculate(referenceTime: ref);
      expect(status.usedBytes, 850);
      expect(status.measuredBytes, 0);
      expect(status.recoveredBytes, 850);
      expect(status.remainingBytes, 150);
      expect(status.usagePercentage, closeTo(85.0, 0.0001));
      expect(status.crossedThresholds(const [50, 80, 100]), const [50, 80]);
    });

    test('combines measured and recovered while explicitly excluding manual entries', () async {
      await settingsRepo.setDailyLimitBytes(1000);
      await insertSession(startTime: ref, totalBytes: 400, recordType: 'measured');
      await insertSession(
        startTime: ref.add(const Duration(minutes: 10)),
        totalBytes: 300,
        recordType: 'recovered',
      );
      await insertSession(
        startTime: ref.add(const Duration(minutes: 20)),
        totalBytes: 9999,
        recordType: 'manual',
      );

      final status = await calculator.calculate(referenceTime: ref);
      expect(status.usedBytes, 700);
      expect(status.measuredBytes, 400);
      expect(status.recoveredBytes, 300);
      expect(status.remainingBytes, 300);
      expect(status.limitReached, isFalse);
    });

    test('respects Africa/Cairo midnight boundaries', () async {
      await settingsRepo.setDailyLimitBytes(1000);

      // 2026-11-19 21:59 UTC = 2026-11-19 23:59 EET (previous Cairo day)
      await insertSession(
        startTime: DateTime.utc(2026, 11, 19, 21, 59, 59),
        totalBytes: 500,
      );
      // 2026-11-19 22:00 UTC = 2026-11-20 00:00 EET (current Cairo day)
      await insertSession(
        startTime: DateTime.utc(2026, 11, 19, 22, 0, 0),
        totalBytes: 250,
      );
      // 2026-11-20 21:59 UTC = 2026-11-20 23:59 EET (current Cairo day)
      await insertSession(
        startTime: DateTime.utc(2026, 11, 20, 21, 59, 59),
        totalBytes: 150,
      );
      // 2026-11-20 22:00 UTC = 2026-11-21 00:00 EET (next Cairo day)
      await insertSession(
        startTime: DateTime.utc(2026, 11, 20, 22, 0, 0),
        totalBytes: 700,
      );

      final status = await calculator.calculate(referenceTime: ref);
      expect(status.reportingDay, DateTime(2026, 11, 20));
      expect(status.usedBytes, 400); // 250 + 150 only
    });

    test('clamps remaining bytes at zero when limit is exceeded and detects all crossed thresholds', () async {
      await settingsRepo.setDailyLimitBytes(1000);
      await insertSession(startTime: ref, totalBytes: 1250);

      final status = await calculator.calculate(referenceTime: ref);
      expect(status.usedBytes, 1250);
      expect(status.remainingBytes, 0);
      expect(status.usagePercentage, closeTo(125.0, 0.0001));
      expect(status.limitReached, isTrue);
      expect(status.crossedThresholds(const [50, 80, 100]), const [50, 80, 100]);
    });

    test('handles no configured limit safely', () async {
      await insertSession(startTime: ref, totalBytes: 420);

      final status = await calculator.calculate(referenceTime: ref);
      expect(status.state, DailyUsageStatusState.noLimitConfigured);
      expect(status.usedBytes, 420);
      expect(status.limitBytes, isNull);
      expect(status.remainingBytes, isNull);
      expect(status.usagePercentage, isNull);
      expect(status.limitReached, isFalse);
      expect(status.crossedThresholds(const [50, 80, 100]), isEmpty);
    });

    test('handles empty usage day with confirmed zero usage', () async {
      await settingsRepo.setDailyLimitBytes(1000);

      final status = await calculator.calculate(referenceTime: ref);
      expect(status.state, DailyUsageStatusState.ok);
      expect(status.usedBytes, 0);
      expect(status.remainingBytes, 1000);
      expect(status.usagePercentage, 0.0);
      expect(status.limitReached, isFalse);
    });

    test('changing the limit does not reset today usage', () async {
      await settingsRepo.setDailyLimitBytes(1000);
      await insertSession(startTime: ref, totalBytes: 600);

      await settingsRepo.setDailyLimitBytes(500);
      final status = await calculator.calculate(referenceTime: ref);
      expect(status.usedBytes, 600);
      expect(status.limitBytes, 500);
      expect(status.remainingBytes, 0);
      expect(status.limitReached, isTrue);
    });

    test('returns unavailable state on read error instead of confirmed zero usage', () async {
      final failingCalc = DailyUsageCalculator(
        analyticsLocalDataSource: _FakeAnalyticsDataSource(
          db,
          () async => throw Exception('DB read failed'),
        ),
        settingsRepository: settingsRepo,
      );

      final status = await failingCalc.calculate(referenceTime: ref);
      expect(status.state, DailyUsageStatusState.unavailable);
      expect(status.isUnavailable, isTrue);
      expect(status.usedBytes, isNull);
      expect(status.measuredBytes, isNull);
      expect(status.recoveredBytes, isNull);
      expect(status.remainingBytes, isNull);
      expect(status.usagePercentage, isNull);
      expect(status.limitReached, isFalse);
      expect(status.errorMessage, contains('DB read failed'));
    });

    test('does not double count duplicate session rows returned by source', () async {
      final dup = Session(
        id: 42,
        networkId: null,
        startTime: ref,
        endTime: ref.add(const Duration(minutes: 5)),
        durationSeconds: 300,
        downloadBytes: 300,
        uploadBytes: 200,
        totalBytes: 500,
        sourceUuid: 'dup-uuid',
        connectionPeriodId: null,
        recordType: 'measured',
        notes: null,
        hasExactTimestamps: true,
      );

      final dupCalc = DailyUsageCalculator(
        analyticsLocalDataSource: _FakeAnalyticsDataSource(
          db,
          () async => [dup, dup],
        ),
        settingsRepository: settingsRepo,
      );
      await settingsRepo.setDailyLimitBytes(1000);

      final status = await dupCalc.calculate(referenceTime: ref);
      expect(status.usedBytes, 500);
      expect(status.measuredBytes, 500);
    });

    test('handles very large byte values safely without overflow in crossedThresholds', () async {
      const limit = 100 * DailyUsageAlertSettings.bytesPerGb;
      const used = 80 * DailyUsageAlertSettings.bytesPerGb;

      await settingsRepo.setDailyLimitBytes(limit);
      await insertSession(startTime: ref, totalBytes: used);

      final status = await calculator.calculate(referenceTime: ref);
      expect(status.usedBytes, used);
      expect(status.remainingBytes, limit - used);
      expect(status.usagePercentage, closeTo(80.0, 0.0001));
      expect(status.crossedThresholds(const [50, 80, 100]), const [50, 80]);
    });
  });
}
