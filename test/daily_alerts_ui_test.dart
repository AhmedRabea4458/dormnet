import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/features/alerts/data/datasources/alert_settings_local_datasource.dart';
import 'package:dormnet_mini/features/alerts/data/repositories/alert_settings_repository.dart';
import 'package:dormnet_mini/features/alerts/data/services/daily_usage_alert_notifier.dart';
import 'package:dormnet_mini/features/alerts/domain/entities/daily_usage_alert_settings.dart';
import 'package:dormnet_mini/features/alerts/domain/entities/daily_usage_status.dart';
import 'package:dormnet_mini/features/alerts/domain/usecases/calculate_daily_usage.dart';
import 'package:dormnet_mini/features/alerts/presentation/cubit/daily_alerts_cubit.dart';
import 'package:dormnet_mini/features/alerts/presentation/pages/alerts_settings_page.dart';
import 'package:dormnet_mini/features/alerts/presentation/widgets/daily_usage_alert_card.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';
import 'package:dormnet_mini/l10n/generated/app_localizations.dart';

class _FakeAlertNotifier implements DailyUsageAlertNotifier {
  AlertNotificationPermissionStatus permissionStatus =
      AlertNotificationPermissionStatus.granted;
  AlertNotificationPermissionStatus? nextRequestResult;
  int showAlertCalls = 0;
  int requestPermissionCalls = 0;
  int openSettingsCalls = 0;
  bool? lastOpenChannelArg;

  @override
  Future<AlertDeliveryResult> showAlert({
    required int notificationId,
    required String title,
    required String body,
  }) async {
    showAlertCalls++;
    return AlertDeliveryResult.deliveredOk;
  }

  @override
  Future<AlertNotificationPermissionStatus> checkPermissionStatus() async =>
      permissionStatus;

  @override
  Future<AlertNotificationPermissionStatus> requestPermission() async {
    requestPermissionCalls++;
    if (nextRequestResult != null) {
      permissionStatus = nextRequestResult!;
    }
    return permissionStatus;
  }

  @override
  Future<bool> openNotificationSettings({bool openChannel = false}) async {
    openSettingsCalls++;
    lastOpenChannelArg = openChannel;
    return true;
  }
}

void main() {
  final ref = DateTime.utc(2026, 11, 20, 12, 0);

  group('DailyUsageAlertCard states', () {
    Widget wrap(Widget child) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        );

    testWidgets('shows No limit state', (tester) async {
      final status = DailyUsageStatus(
        state: DailyUsageStatusState.noLimitConfigured,
        reportingDay: DateTime(2026, 11, 20),
        usedBytes: 1024,
        measuredBytes: 1024,
        recoveredBytes: 0,
        limitBytes: null,
        remainingBytes: null,
        usagePercentage: null,
        limitReached: false,
      );

      await tester.pumpWidget(wrap(DailyUsageAlertCard(
        settings: DailyUsageAlertSettings.defaults,
        status: status,
        onTap: () {},
      )));

      expect(find.text('No limit'), findsOneWidget);
      expect(find.textContaining('No limit set'), findsOneWidget);
    });

    testWidgets('shows Disabled state with configured limit', (tester) async {
      final status = DailyUsageStatus(
        state: DailyUsageStatusState.ok,
        reportingDay: DateTime(2026, 11, 20),
        usedBytes: 512,
        measuredBytes: 512,
        recoveredBytes: 0,
        limitBytes: 1024,
        remainingBytes: 512,
        usagePercentage: 50.0,
        limitReached: false,
      );

      await tester.pumpWidget(wrap(DailyUsageAlertCard(
        settings: const DailyUsageAlertSettings(
          enabled: false,
          dailyLimitBytes: 1024,
        ),
        status: status,
        onTap: () {},
      )));

      expect(find.text('Disabled'), findsOneWidget);
    });

    testWidgets('shows Approaching and Limit reached states', (tester) async {
      final approaching = DailyUsageStatus(
        state: DailyUsageStatusState.ok,
        reportingDay: DateTime(2026, 11, 20),
        usedBytes: 850,
        measuredBytes: 850,
        recoveredBytes: 0,
        limitBytes: 1000,
        remainingBytes: 150,
        usagePercentage: 85.0,
        limitReached: false,
      );

      await tester.pumpWidget(wrap(DailyUsageAlertCard(
        settings: const DailyUsageAlertSettings(
          enabled: true,
          dailyLimitBytes: 1000,
        ),
        status: approaching,
        onTap: () {},
      )));
      expect(find.text('Approaching'), findsOneWidget);

      final reached = DailyUsageStatus(
        state: DailyUsageStatusState.ok,
        reportingDay: DateTime(2026, 11, 20),
        usedBytes: 1000,
        measuredBytes: 1000,
        recoveredBytes: 0,
        limitBytes: 1000,
        remainingBytes: 0,
        usagePercentage: 100.0,
        limitReached: true,
      );

      await tester.pumpWidget(wrap(DailyUsageAlertCard(
        settings: const DailyUsageAlertSettings(
          enabled: true,
          dailyLimitBytes: 1000,
        ),
        status: reached,
        onTap: () {},
      )));
      expect(find.text('Limit reached'), findsOneWidget);
    });

    testWidgets('shows Unavailable state and never displays 0 B', (tester) async {
      final unavailable = DailyUsageStatus.unavailable(
        reportingDay: DateTime(2026, 11, 20),
        errorMessage: 'DB error',
      );

      await tester.pumpWidget(wrap(DailyUsageAlertCard(
        settings: const DailyUsageAlertSettings(
          enabled: true,
          dailyLimitBytes: 1000,
        ),
        status: unavailable,
        onTap: () {},
      )));

      expect(find.text('Unavailable'), findsOneWidget);
      expect(find.text('0 B'), findsNothing);
    });
  });

  group('AlertsSettingsPage integration', () {
    late AppDatabase db;
    late AlertSettingsRepository settingsRepo;
    late DailyUsageCalculator calculator;
    late _FakeAlertNotifier notifier;
    late DailyAlertsCubit cubit;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      settingsRepo = AlertSettingsRepository(
        localDataSource: AlertSettingsLocalDataSource(db),
      );
      calculator = DailyUsageCalculator(
        analyticsLocalDataSource: AnalyticsLocalDataSource(db),
        settingsRepository: settingsRepo,
      );
      notifier = _FakeAlertNotifier();
      cubit = DailyAlertsCubit(
        settingsRepository: settingsRepo,
        calculator: calculator,
        notifier: notifier,
      );
    });

    tearDown(() async {
      await cubit.close();
      await db.close();
    });

    testWidgets('enables alerts, validates limit, selects thresholds, and never sends notifications on rebuild', (tester) async {
      await db.into(db.sessions).insert(SessionsCompanion.insert(
            startTime: ref,
            endTime: ref.add(const Duration(minutes: 5)),
            durationSeconds: 300,
            downloadBytes: 512 * 1024 * 1024,
            uploadBytes: 0,
            totalBytes: 512 * 1024 * 1024,
            recordType: const Value('measured'),
          ));

      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AlertsSettingsPage(cubit: cubit, referenceTime: ref),
      ));
      await tester.pumpAndSettle();

      // Enable without a limit -> shows validation error and does not persist.
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Settings'));
      await tester.tap(find.text('Save Settings'));
      await tester.pumpAndSettle();

      expect(
        find.text('Enter a positive daily limit in GB to enable alerts.'),
        findsOneWidget,
      );
      expect((await settingsRepo.getSettings()).enabled, isFalse);

      // Enter valid 2 GB limit, toggle off 50% threshold, save.
      await tester.ensureVisible(find.byType(TextField));
      await tester.enterText(find.byType(TextField), '2');
      await tester.tap(find.text('50%'));
      await tester.ensureVisible(find.text('Save Settings'));
      await tester.tap(find.text('Save Settings'));
      await tester.pumpAndSettle();

      final saved = await settingsRepo.getSettings();
      expect(saved.enabled, isTrue);
      expect(saved.dailyLimitBytes, 2 * DailyUsageAlertSettings.bytesPerGb);
      expect(saved.thresholds, const [80, 100]);

      // UI rebuilds and saves must never directly fire notifications.
      expect(notifier.showAlertCalls, 0);
    });

    testWidgets('shows notification permission blocked state and opens Android settings', (tester) async {
      notifier.permissionStatus = const AlertNotificationPermissionStatus(
        enabled: false,
        reason: 'permission_denied',
      );

      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AlertsSettingsPage(cubit: cubit, referenceTime: ref),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Notifications blocked in settings'), findsOneWidget);
      expect(find.text('Open Notification Settings'), findsOneWidget);

      await tester.ensureVisible(find.text('Open Notification Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open Notification Settings'));
      await tester.pumpAndSettle();
      expect(notifier.openSettingsCalls, 1);
    });

    testWidgets('tapping DailyUsageAlertCard navigates to AlertsSettingsPage', (tester) async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: DailyUsageAlertCard(
              settings: DailyUsageAlertSettings.defaults,
              status: null,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => AlertsSettingsPage(
                      cubit: cubit,
                      referenceTime: ref,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ));

      await tester.tap(find.text('Daily Usage Alert'));
      await tester.pumpAndSettle();

      expect(find.text("Today's Counted Usage"), findsOneWidget);
      expect(find.text('Enable Daily Alerts'), findsOneWidget);
    });
  });
}
