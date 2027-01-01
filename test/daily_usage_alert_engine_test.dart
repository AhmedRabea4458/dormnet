import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/features/alerts/data/datasources/alert_delivery_local_datasource.dart';
import 'package:dormnet_mini/features/alerts/data/datasources/alert_settings_local_datasource.dart';
import 'package:dormnet_mini/features/alerts/data/repositories/alert_settings_repository.dart';
import 'package:dormnet_mini/features/alerts/data/services/daily_usage_alert_notifier.dart';
import 'package:dormnet_mini/features/alerts/domain/entities/daily_usage_alert_settings.dart';
import 'package:dormnet_mini/features/alerts/domain/usecases/calculate_daily_usage.dart';
import 'package:dormnet_mini/features/alerts/domain/usecases/daily_usage_alert_engine.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';

class _SentAlert {
  final int notificationId;
  final String title;
  final String body;
  _SentAlert(this.notificationId, this.title, this.body);
}

class _FakeNotifier implements DailyUsageAlertNotifier {
  final List<_SentAlert> sent = [];
  AlertDeliveryResult Function(int notificationId)? responder;
  Duration? delay;

  @override
  Future<AlertDeliveryResult> showAlert({
    required int notificationId,
    required String title,
    required String body,
  }) async {
    if (delay != null) {
      await Future<void>.delayed(delay!);
    }
    final result = responder?.call(notificationId) ?? AlertDeliveryResult.deliveredOk;
    if (result.delivered) {
      sent.add(_SentAlert(notificationId, title, body));
    }
    return result;
  }

  @override
  Future<AlertNotificationPermissionStatus> checkPermissionStatus() async =>
      AlertNotificationPermissionStatus.granted;

  @override
  Future<AlertNotificationPermissionStatus> requestPermission() async =>
      AlertNotificationPermissionStatus.granted;

  @override
  Future<bool> openNotificationSettings({bool openChannel = false}) async =>
      true;
}

class _ThrowingAnalyticsDataSource extends AnalyticsLocalDataSource {
  _ThrowingAnalyticsDataSource(super.db);

  @override
  Future<List<Session>> getSessionsForAnalytics({
    DateTime? startDate,
    DateTime? endDate,
    int? networkId,
    bool unassignedOnly = false,
  }) async =>
      throw Exception('DB unavailable');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late AlertSettingsRepository settingsRepo;
  late AlertDeliveryLocalDataSource deliveryStore;
  late DailyUsageCalculator calculator;
  late _FakeNotifier notifier;
  late DailyUsageAlertEngine engine;

  // 2026-11-20 12:00 UTC = 2026-11-20 14:00 Africa/Cairo (EET).
  final day1 = DateTime.utc(2026, 11, 20, 12, 0);
  // 2026-11-20 22:05 UTC = 2026-11-21 00:05 Africa/Cairo (next reporting day).
  final day2 = DateTime.utc(2026, 11, 20, 22, 5);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    settingsRepo = AlertSettingsRepository(
      localDataSource: AlertSettingsLocalDataSource(db),
    );
    deliveryStore = AlertDeliveryLocalDataSource(db);
    calculator = DailyUsageCalculator(
      analyticsLocalDataSource: AnalyticsLocalDataSource(db),
      settingsRepository: settingsRepo,
    );
    notifier = _FakeNotifier();
    engine = DailyUsageAlertEngine(
      settingsRepository: settingsRepo,
      calculator: calculator,
      deliveryStore: deliveryStore,
      notifier: notifier,
    );

    await settingsRepo.saveSettings(const DailyUsageAlertSettings(
      enabled: true,
      dailyLimitBytes: 1000,
      thresholds: [50, 80, 100],
    ));
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> insertSession({
    required DateTime startTime,
    required int totalBytes,
    String recordType = 'measured',
  }) async {
    await db.into(db.sessions).insert(SessionsCompanion.insert(
          startTime: startTime,
          endTime: startTime.add(const Duration(minutes: 5)),
          durationSeconds: 300,
          downloadBytes: totalBytes,
          uploadBytes: 0,
          totalBytes: totalBytes,
          recordType: Value(recordType),
        ));
  }

  group('ALT-03: DailyUsageAlertEngine', () {
    test('fires 50%, 80%, and 100% once each as usage grows', () async {
      await insertSession(startTime: day1, totalBytes: 500);
      var res = await engine.evaluate(referenceTime: day1);
      expect(res.notifiedThresholds, const [50]);
      expect(notifier.sent.length, 1);

      // Re-evaluating at same usage sends nothing.
      res = await engine.evaluate(referenceTime: day1);
      expect(res.notifiedThresholds, isEmpty);
      expect(notifier.sent.length, 1);

      await insertSession(startTime: day1, totalBytes: 300); // 800 total
      res = await engine.evaluate(referenceTime: day1);
      expect(res.notifiedThresholds, const [80]);

      await insertSession(startTime: day1, totalBytes: 200); // 1000 total
      res = await engine.evaluate(referenceTime: day1);
      expect(res.notifiedThresholds, const [100]);
      expect(notifier.sent.length, 3);
    });

    test('jumping below 50% to above 80% triggers both 50% and 80%', () async {
      await insertSession(startTime: day1, totalBytes: 850);
      final res = await engine.evaluate(referenceTime: day1);

      expect(res.notifiedThresholds, const [50, 80]);
      expect(notifier.sent.length, 2);
      expect(notifier.sent[0].title, contains('50%'));
      expect(notifier.sent[1].title, contains('80%'));
    });

    test('new Africa/Cairo reporting day resets notification eligibility', () async {
      await insertSession(startTime: day1, totalBytes: 900);
      final firstDay = await engine.evaluate(referenceTime: day1);
      expect(firstDay.notifiedThresholds, const [50, 80]);

      // Next Cairo day (22:05 UTC = 00:05 EET Nov 21).
      await insertSession(startTime: day2, totalBytes: 600);
      final nextDay = await engine.evaluate(referenceTime: day2);
      expect(nextDay.notifiedThresholds, const [50]);
      expect(notifier.sent.length, 3);
    });

    test('app restart reconciliation does not duplicate already delivered alerts', () async {
      await insertSession(startTime: day1, totalBytes: 850);
      await engine.evaluate(referenceTime: day1);
      expect(notifier.sent.length, 2);

      // Recreate engine/store/repository over same DB to simulate restart.
      final restartedNotifier = _FakeNotifier();
      final restartedEngine = DailyUsageAlertEngine(
        settingsRepository: AlertSettingsRepository(
          localDataSource: AlertSettingsLocalDataSource(db),
        ),
        calculator: DailyUsageCalculator(
          analyticsLocalDataSource: AnalyticsLocalDataSource(db),
          settingsRepository: AlertSettingsRepository(
            localDataSource: AlertSettingsLocalDataSource(db),
          ),
        ),
        deliveryStore: AlertDeliveryLocalDataSource(db),
        notifier: restartedNotifier,
      );

      final res = await restartedEngine.evaluate(referenceTime: day1);
      expect(res.notifiedThresholds, isEmpty);
      expect(restartedNotifier.sent, isEmpty);
    });

    test('skips notifications when alerts are disabled and reconciles cleanly when re-enabled', () async {
      await settingsRepo.setEnabled(false);
      await insertSession(startTime: day1, totalBytes: 900);

      final disabledRes = await engine.evaluate(referenceTime: day1);
      expect(disabledRes.skipped, isTrue);
      expect(disabledRes.skipReason, 'alerts_disabled');
      expect(notifier.sent, isEmpty);

      await settingsRepo.setEnabled(true);
      final reenabledRes = await engine.evaluate(referenceTime: day1);
      expect(reenabledRes.notifiedThresholds, const [50, 80]);

      // Re-evaluating again does not duplicate.
      final repeatRes = await engine.evaluate(referenceTime: day1);
      expect(repeatRes.notifiedThresholds, isEmpty);
    });

    test('excludes manual entries through DailyUsageCalculator', () async {
      await insertSession(startTime: day1, totalBytes: 9999, recordType: 'manual');
      final res = await engine.evaluate(referenceTime: day1);

      expect(res.notifiedThresholds, isEmpty);
      expect(notifier.sent, isEmpty);
    });

    test('unavailable usage does not trigger false notifications', () async {
      final unavailableEngine = DailyUsageAlertEngine(
        settingsRepository: settingsRepo,
        calculator: DailyUsageCalculator(
          analyticsLocalDataSource: _ThrowingAnalyticsDataSource(db),
          settingsRepository: settingsRepo,
        ),
        deliveryStore: deliveryStore,
        notifier: notifier,
      );

      final res = await unavailableEngine.evaluate(referenceTime: day1);
      expect(res.skipped, isTrue);
      expect(res.skipReason, 'usage_unavailable');
      expect(notifier.sent, isEmpty);
    });

    test('permission denial or delivery failure does not mark delivered and retries later', () async {
      await insertSession(startTime: day1, totalBytes: 600);
      notifier.responder = (_) => const AlertDeliveryResult(
            delivered: false,
            reason: 'permission_denied',
          );

      final denied = await engine.evaluate(referenceTime: day1);
      expect(denied.notifiedThresholds, isEmpty);
      expect(denied.failedThresholds, const [50]);

      // Later permission is granted: retry delivers 50%.
      notifier.responder = (_) => AlertDeliveryResult.deliveredOk;
      final retried = await engine.evaluate(referenceTime: day1);
      expect(retried.notifiedThresholds, const [50]);
      expect(retried.failedThresholds, isEmpty);
    });

    test('concurrent evaluations serialize and do not send duplicates', () async {
      await insertSession(startTime: day1, totalBytes: 600);
      notifier.delay = const Duration(milliseconds: 25);

      await Future.wait([
        engine.evaluate(referenceTime: day1),
        engine.evaluate(referenceTime: day1),
        engine.evaluate(referenceTime: day1),
      ]);

      expect(notifier.sent.length, 1);
    });
  });

  group('ALT-03: NativeDailyUsageAlertNotifier MethodChannel contract', () {
    const channel = MethodChannel('com.dormnet/device');
    const nativeNotifier = NativeDailyUsageAlertNotifier();

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('forwards payload and reports delivered=false on permission_denied', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'showDailyUsageAlert');
        final args = call.arguments as Map;
        expect(args['notificationId'], 42);
        return {'delivered': false, 'reason': 'permission_denied'};
      });

      final res = await nativeNotifier.showAlert(
        notificationId: 42,
        title: 'Alert',
        body: 'Body',
      );
      expect(res.delivered, isFalse);
      expect(res.reason, 'permission_denied');
    });

    test('reports delivered=true when native channel succeeds', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        return {'delivered': true, 'reason': null};
      });

      final res = await nativeNotifier.showAlert(
        notificationId: 99,
        title: 'Alert',
        body: 'Body',
      );
      expect(res.delivered, isTrue);
    });
  });
}
