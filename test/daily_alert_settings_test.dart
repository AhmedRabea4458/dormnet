import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/features/alerts/data/datasources/alert_settings_local_datasource.dart';
import 'package:dormnet_mini/features/alerts/data/repositories/alert_settings_repository.dart';
import 'package:dormnet_mini/features/alerts/domain/entities/daily_usage_alert_settings.dart';

void main() {
  late AppDatabase db;
  late AlertSettingsRepository repo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = AlertSettingsRepository(
      localDataSource: AlertSettingsLocalDataSource(db),
    );
  });

  tearDown(() async {
    await db.close();
  });

  group('ALT-01: DailyUsageAlertSettings & persistence', () {
    test('returns safe defaults when nothing has been saved yet', () async {
      final settings = await repo.getSettings();

      expect(settings.enabled, isFalse);
      expect(settings.dailyLimitBytes, isNull);
      expect(settings.thresholds, const [50, 80, 100]);
    });

    test('enabling and disabling preserves configured limit and thresholds', () async {
      const twoGb = 2 * DailyUsageAlertSettings.bytesPerGb;
      await repo.setDailyLimitBytes(twoGb);
      await repo.setThresholds(const [40, 75, 100]);

      final enabled = await repo.setEnabled(true);
      expect(enabled.enabled, isTrue);
      expect(enabled.dailyLimitBytes, twoGb);
      expect(enabled.thresholds, const [40, 75, 100]);

      final disabled = await repo.setEnabled(false);
      expect(disabled.enabled, isFalse);
      expect(disabled.dailyLimitBytes, twoGb);
      expect(disabled.thresholds, const [40, 75, 100]);
    });

    test('accepts positive limits and converts GB to exact integer bytes', () async {
      final bytes = DailyUsageAlertSettings.gbToBytes(1.5);
      expect(bytes, (1.5 * DailyUsageAlertSettings.bytesPerGb).round());

      final saved = await repo.setDailyLimitBytes(bytes);
      expect(saved.dailyLimitBytes, bytes);
    });

    test('rejects zero, negative, and non-finite limits', () async {
      await expectLater(
        repo.setDailyLimitBytes(0),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      await expectLater(
        repo.setDailyLimitBytes(-1024),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      expect(
        () => DailyUsageAlertSettings.gbToBytes(0),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      expect(
        () => DailyUsageAlertSettings.gbToBytes(-2),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      expect(
        () => DailyUsageAlertSettings.gbToBytes(double.nan),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      expect(
        () => DailyUsageAlertSettings.gbToBytes(double.infinity),
        throwsA(isA<AlertSettingsValidationException>()),
      );
    });

    test('validates thresholds: non-empty, 1..100, unique, and sorted', () async {
      final saved = await repo.setThresholds(const [100, 1, 50, 80]);
      expect(saved.thresholds, const [1, 50, 80, 100]);

      await expectLater(
        repo.setThresholds(const []),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      await expectLater(
        repo.setThresholds(const [0, 50]),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      await expectLater(
        repo.setThresholds(const [-10, 80]),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      await expectLater(
        repo.setThresholds(const [50, 50, 100]),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      await expectLater(
        repo.setThresholds(const [50, 101]),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      await expectLater(
        repo.setThresholds(const [50, 1000]),
        throwsA(isA<AlertSettingsValidationException>()),
      );
    });

    test('rejects enabling alerts without a positive daily limit', () async {
      await expectLater(
        repo.setEnabled(true),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      await expectLater(
        repo.saveSettings(const DailyUsageAlertSettings(
          enabled: true,
          dailyLimitBytes: null,
        )),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      await expectLater(
        repo.saveSettings(const DailyUsageAlertSettings(
          enabled: true,
          dailyLimitBytes: 0,
        )),
        throwsA(isA<AlertSettingsValidationException>()),
      );
      await expectLater(
        repo.saveSettings(const DailyUsageAlertSettings(
          enabled: true,
          dailyLimitBytes: -512,
        )),
        throwsA(isA<AlertSettingsValidationException>()),
      );

      // Clearing the limit while alerts are enabled must also fail.
      await repo.saveSettings(const DailyUsageAlertSettings(
        enabled: true,
        dailyLimitBytes: DailyUsageAlertSettings.bytesPerGb,
      ));
      await expectLater(
        repo.setDailyLimitBytes(null),
        throwsA(isA<AlertSettingsValidationException>()),
      );
    });

    test('settings persist across recreating repository over the same database', () async {
      const fiveGb = 5 * DailyUsageAlertSettings.bytesPerGb;
      await repo.saveSettings(const DailyUsageAlertSettings(
        enabled: true,
        dailyLimitBytes: fiveGb,
        thresholds: [25, 60, 90],
      ));

      final recreated = AlertSettingsRepository(
        localDataSource: AlertSettingsLocalDataSource(db),
      );
      final loaded = await recreated.getSettings();

      expect(loaded.enabled, isTrue);
      expect(loaded.dailyLimitBytes, fiveGb);
      expect(loaded.thresholds, const [25, 60, 90]);
    });

    test('updating one setting preserves the other settings', () async {
      const threeGb = 3 * DailyUsageAlertSettings.bytesPerGb;
      await repo.saveSettings(const DailyUsageAlertSettings(
        enabled: true,
        dailyLimitBytes: threeGb,
        thresholds: [50, 80, 100],
      ));

      final afterThresholds = await repo.setThresholds(const [30, 70, 95]);
      expect(afterThresholds.enabled, isTrue);
      expect(afterThresholds.dailyLimitBytes, threeGb);
      expect(afterThresholds.thresholds, const [30, 70, 95]);

      final afterLimit = await repo.setDailyLimitBytes(1024 * 1024);
      expect(afterLimit.enabled, isTrue);
      expect(afterLimit.dailyLimitBytes, 1024 * 1024);
      expect(afterLimit.thresholds, const [30, 70, 95]);

      final afterDisabled = await repo.setEnabled(false);
      expect(afterDisabled.enabled, isFalse);

      final afterCleared = await repo.setDailyLimitBytes(null);
      expect(afterCleared.enabled, isFalse);
      expect(afterCleared.dailyLimitBytes, isNull);
      expect(afterCleared.thresholds, const [30, 70, 95]);
    });

    test('supports large valid byte values without precision loss', () async {
      const largeBytes = 500 * DailyUsageAlertSettings.bytesPerGb; // 500 GiB
      final saved = await repo.setDailyLimitBytes(largeBytes);
      expect(saved.dailyLimitBytes, largeBytes);

      final loaded = await repo.getSettings();
      expect(loaded.dailyLimitBytes, largeBytes);
    });
  });
}
