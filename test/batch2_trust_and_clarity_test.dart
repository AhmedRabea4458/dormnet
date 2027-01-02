import 'package:drift/drift.dart' hide Column, isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/app/app_shell.dart';
import 'package:dormnet_mini/app/pages/history_page.dart';
import 'package:dormnet_mini/app/service_locator.dart';
import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/services/usage_sync_coordinator.dart';
import 'package:dormnet_mini/core/services/wifi_traffic_service.dart';
import 'package:dormnet_mini/core/utils/date_filter.dart';
import 'package:dormnet_mini/core/utils/reporting_time.dart';
import 'package:dormnet_mini/features/alerts/data/datasources/alert_delivery_local_datasource.dart';
import 'package:dormnet_mini/features/alerts/data/datasources/alert_settings_local_datasource.dart';
import 'package:dormnet_mini/features/alerts/data/repositories/alert_settings_repository.dart';
import 'package:dormnet_mini/features/alerts/data/services/daily_usage_alert_notifier.dart';
import 'package:dormnet_mini/features/alerts/domain/entities/daily_usage_alert_settings.dart';
import 'package:dormnet_mini/features/alerts/domain/usecases/calculate_daily_usage.dart';
import 'package:dormnet_mini/features/alerts/domain/usecases/daily_usage_alert_engine.dart';
import 'package:dormnet_mini/features/alerts/presentation/cubit/daily_alerts_cubit.dart';
import 'package:dormnet_mini/features/alerts/presentation/pages/alerts_settings_page.dart';
import 'package:dormnet_mini/features/alerts/presentation/widgets/daily_usage_alert_card.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';
import 'package:dormnet_mini/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:dormnet_mini/features/analytics/domain/repositories/analytics_repository.dart';
import 'package:dormnet_mini/features/analytics/presentation/cubit/usage_analysis_cubit.dart';
import 'package:dormnet_mini/features/analytics/presentation/cubit/usage_overview_cubit.dart';
import 'package:dormnet_mini/features/analytics/presentation/widgets/usage_overview_card.dart';
import 'package:dormnet_mini/features/monitoring/data/datasources/monitoring_native_data_source.dart';
import 'package:dormnet_mini/features/monitoring/data/repositories/monitoring_repository_impl.dart';
import 'package:dormnet_mini/features/monitoring/domain/repositories/monitoring_repository.dart';
import 'package:dormnet_mini/features/monitoring/presentation/cubit/monitoring_cubit.dart';
import 'package:dormnet_mini/features/monitoring/presentation/cubit/monitoring_state.dart';
import 'package:dormnet_mini/features/monitoring/presentation/widgets/current_session_card.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_local_datasource.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_native_datasource.dart';
import 'package:dormnet_mini/features/networks/data/repositories/networks_repository.dart';
import 'package:dormnet_mini/features/networks/presentation/cubit/networks_cubit.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_local_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_native_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/reassignment_repository.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';
import 'package:dormnet_mini/features/sessions/presentation/cubit/sessions_cubit.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/manual_entry_sheet.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/session_card.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/session_details_sheet.dart';
import 'package:dormnet_mini/l10n/generated/app_localizations.dart';

import 'support/fake_monitoring_service.dart';

class _TestAlertNotifier implements DailyUsageAlertNotifier {
  AlertNotificationPermissionStatus permissionStatus =
      AlertNotificationPermissionStatus.granted;
  AlertNotificationPermissionStatus? onRequestResult;
  bool shouldDeliver = true;
  final List<({int id, String title, String body})> delivered = [];
  int requestCalls = 0;
  int openSettingsCalls = 0;
  bool? lastOpenChannel;

  @override
  Future<AlertDeliveryResult> showAlert({
    required int notificationId,
    required String title,
    required String body,
  }) async {
    if (!permissionStatus.enabled || !shouldDeliver) {
      return const AlertDeliveryResult(
        delivered: false,
        reason: 'permission_denied',
      );
    }
    delivered.add((id: notificationId, title: title, body: body));
    return AlertDeliveryResult.deliveredOk;
  }

  @override
  Future<AlertNotificationPermissionStatus> checkPermissionStatus() async =>
      permissionStatus;

  @override
  Future<AlertNotificationPermissionStatus> requestPermission() async {
    requestCalls++;
    if (onRequestResult != null) {
      permissionStatus = onRequestResult!;
    }
    return permissionStatus;
  }

  @override
  Future<bool> openNotificationSettings({bool openChannel = false}) async {
    openSettingsCalls++;
    lastOpenChannel = openChannel;
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late FakeMonitoringService fakeNative;
  late SessionsRepository sessionsRepo;
  late NetworksRepository networksRepo;
  late ReassignmentRepository reassignmentRepo;
  late AnalyticsRepositoryImpl analyticsRepo;
  late AlertSettingsRepository alertSettingsRepo;
  late AlertDeliveryLocalDataSource deliveryStore;
  late DailyUsageCalculator dailyCalculator;
  late _TestAlertNotifier alertNotifier;
  late DailyUsageAlertEngine alertEngine;
  late UsageSyncCoordinator syncCoordinator;
  late MonitoringRepository monitoringRepo;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    fakeNative = FakeMonitoringService();
    final sessionsLocal = SessionsLocalDataSource(db);
    sessionsRepo = SessionsRepository(
      localDataSource: sessionsLocal,
      nativeDataSource: SessionsNativeDataSource(fakeNative),
    );
    networksRepo = NetworksRepository(
      NetworksLocalDataSource(db),
      NetworksNativeDataSource(fakeNative),
    );
    reassignmentRepo = ReassignmentRepository(localDataSource: sessionsLocal);
    analyticsRepo = AnalyticsRepositoryImpl(
      dataSource: AnalyticsLocalDataSource(db),
    );
    alertSettingsRepo = AlertSettingsRepository(
      localDataSource: AlertSettingsLocalDataSource(db),
    );
    deliveryStore = AlertDeliveryLocalDataSource(db);
    dailyCalculator = DailyUsageCalculator(
      analyticsLocalDataSource: AnalyticsLocalDataSource(db),
      settingsRepository: alertSettingsRepo,
    );
    alertNotifier = _TestAlertNotifier();
    alertEngine = DailyUsageAlertEngine(
      settingsRepository: alertSettingsRepo,
      calculator: dailyCalculator,
      deliveryStore: deliveryStore,
      notifier: alertNotifier,
    );
    syncCoordinator = UsageSyncCoordinator(
      sessionsRepository: sessionsRepo,
      alertEngine: alertEngine,
    );
    monitoringRepo = MonitoringRepositoryImpl(
      dataSource: MonitoringDataSourceImpl(wifiTrafficService: fakeNative),
    );

    getIt.registerSingleton<SessionsRepository>(sessionsRepo);
    getIt.registerSingleton<NetworksRepository>(networksRepo);
    getIt.registerSingleton<ReassignmentRepository>(reassignmentRepo);
    getIt.registerSingleton<AnalyticsRepository>(analyticsRepo);
    getIt.registerSingleton<MonitoringRepository>(monitoringRepo);
    getIt.registerSingleton<AlertSettingsRepository>(alertSettingsRepo);
    getIt.registerSingleton<AlertDeliveryLocalDataSource>(deliveryStore);
    getIt.registerSingleton<DailyUsageCalculator>(dailyCalculator);
    getIt.registerSingleton<DailyUsageAlertNotifier>(alertNotifier);
    getIt.registerSingleton<DailyUsageAlertEngine>(alertEngine);
    getIt.registerSingleton<UsageSyncCoordinator>(syncCoordinator);

    getIt.registerFactory<MonitoringCubit>(
      () => MonitoringCubit(
        repository: monitoringRepo,
        sessionsRepository: sessionsRepo,
        alertEngine: alertEngine,
        syncCoordinator: syncCoordinator,
      ),
    );
    getIt.registerFactory<NetworksCubit>(
      () => NetworksCubit(repository: networksRepo),
    );
    getIt.registerFactory<SessionsCubit>(
      () => SessionsCubit(
        sessionsRepository: sessionsRepo,
        networksRepository: networksRepo,
        reassignmentRepository: reassignmentRepo,
        alertEngine: alertEngine,
        syncCoordinator: syncCoordinator,
      ),
    );
    getIt.registerFactory<UsageOverviewCubit>(
      () => UsageOverviewCubit(repository: analyticsRepo),
    );
    getIt.registerFactory<UsageAnalysisCubit>(
      () => UsageAnalysisCubit(repository: analyticsRepo),
    );
    getIt.registerFactory<DailyAlertsCubit>(
      () => DailyAlertsCubit(
        settingsRepository: alertSettingsRepo,
        calculator: dailyCalculator,
        notifier: alertNotifier,
        deliveryStore: deliveryStore,
        alertEngine: alertEngine,
      ),
    );
  });

  tearDown(() async {
    await getIt.reset();
    await db.close();
  });

  group('UX-01: Recovered records are protected from reassignment', () {
    test('ReassignmentRepository rejects recovered and manual records, allows measured unassigned', () async {
      final dorm = await networksRepo.addNetwork('Dorm WiFi');
      final now = DateTime.utc(2026, 11, 20, 12, 0);

      final measured = await sessionsRepo.importPendingSession(
        sourceUuid: 'uuid-measured-1',
        networkId: null,
        startTime: now,
        endTime: now.add(const Duration(minutes: 10)),
        durationSeconds: 600,
        downloadBytes: 10 * 1024 * 1024,
        uploadBytes: 2 * 1024 * 1024,
      );
      final recovered = await sessionsRepo.importPendingSession(
        sourceUuid: 'uuid-gap-1_recovered',
        networkId: null,
        startTime: now.add(const Duration(minutes: 20)),
        endTime: now.add(const Duration(minutes: 30)),
        durationSeconds: 600,
        downloadBytes: 5 * 1024 * 1024,
        uploadBytes: 1 * 1024 * 1024,
      );
      final manual = await sessionsRepo.createManualEntry(
        date: DateTime(2026, 11, 20),
        downloadBytes: 20 * 1024 * 1024,
        uploadBytes: 0,
      );

      // Recovered alone -> rejected
      await expectLater(
        () => reassignmentRepo.reassignSessions(
          sessionIds: [recovered!.id],
          targetNetworkId: dorm.id,
        ),
        throwsA(isA<ReassignmentException>()),
      );

      // Mixed measured + recovered -> rejected atomically (neither modified)
      await expectLater(
        () => reassignmentRepo.reassignSessions(
          sessionIds: [measured!.id, recovered!.id],
          targetNetworkId: dorm.id,
        ),
        throwsA(isA<ReassignmentException>()),
      );
      expect((await sessionsRepo.getSessionById(measured!.id))!.networkId, isNull);
      expect((await sessionsRepo.getSessionById(recovered!.id))!.networkId, isNull);

      // Manual -> rejected
      await expectLater(
        () => reassignmentRepo.reassignSessions(
          sessionIds: [manual.id],
          targetNetworkId: dorm.id,
        ),
        throwsA(isA<ReassignmentException>()),
      );

      // Measured unassigned -> allowed, and recordType/UUID preserved
      final opId = await reassignmentRepo.reassignSessions(
        sessionIds: [measured.id],
        targetNetworkId: dorm.id,
      );
      expect(opId, isPositive);
      final updated = (await sessionsRepo.getSessionById(measured.id))!;
      expect(updated.networkId, dorm.id);
      expect(updated.recordType, 'measured');
      expect(updated.sourceUuid, 'uuid-measured-1');
    });

    testWidgets('HistoryPage excludes recovered and manual records from multi-select while keeping measured selectable', (tester) async {
      final now = DateTime.utc(2026, 11, 20, 10, 0);
      await sessionsRepo.importPendingSession(
        sourceUuid: 'm-1',
        networkId: null,
        startTime: now,
        endTime: now.add(const Duration(minutes: 5)),
        durationSeconds: 300,
        downloadBytes: 1024 * 1024,
        uploadBytes: 0,
      );
      await sessionsRepo.importPendingSession(
        sourceUuid: 'r-1_recovered',
        networkId: null,
        startTime: now.add(const Duration(minutes: 10)),
        endTime: now.add(const Duration(minutes: 15)),
        durationSeconds: 300,
        downloadBytes: 2 * 1024 * 1024,
        uploadBytes: 0,
      );
      await sessionsRepo.createManualEntry(
        date: DateTime(2026, 11, 20),
        downloadBytes: 3 * 1024 * 1024,
        uploadBytes: 0,
      );

      await tester.pumpWidget(const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HistoryPage(),
      ));
      await tester.pumpAndSettle();

      expect(find.byType(SessionCard), findsNWidgets(3));
      // Only the 1 measured unassigned session gets a Checkbox!
      expect(find.byType(Checkbox), findsOneWidget);

      // Tapping the Recovered card opens SessionDetailsSheet with read-only explanation and no edit/reassign action.
      await tester.tap(find.text('Unassigned (Recovered)'));
      await tester.pumpAndSettle();

      expect(find.byType(SessionDetailsSheet), findsOneWidget);
      expect(
        find.textContaining('read-only for network reassignment'),
        findsOneWidget,
      );
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Reassign'), findsNothing);
    });
  });

  group('UX-02 & UX-11: Date-only manual display and manual entry explanations', () {
    testWidgets('Date-only manual entry shows Date only / Time not recorded and never 00:00 or noon range', (tester) async {
      await sessionsRepo.createManualEntry(
        date: DateTime(2026, 11, 20),
        downloadBytes: 50 * 1024 * 1024,
        uploadBytes: 10 * 1024 * 1024,
      );

      await tester.pumpWidget(const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HistoryPage(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Date only'), findsOneWidget);
      expect(find.text('Time not recorded'), findsOneWidget);
      expect(find.text('00:00'), findsNothing);
      expect(find.textContaining('12:00 PM'), findsNothing);

      // Open details sheet and verify consistency
      await tester.tap(find.byType(SessionCard));
      await tester.pumpAndSettle();

      expect(find.text('Time not recorded (Date only)'), findsOneWidget);
      expect(find.text('00:00'), findsNothing);
    });

    testWidgets('Timed manual entry retains actual time range and duration', (tester) async {
      // 08:00 UTC = 10:00 AM Cairo, 09:30 UTC = 11:30 AM Cairo (01:30:00)
      await sessionsRepo.createManualEntry(
        date: DateTime(2026, 11, 20),
        startTime: DateTime.utc(2026, 11, 20, 8, 0),
        endTime: DateTime.utc(2026, 11, 20, 9, 30),
        downloadBytes: 100 * 1024 * 1024,
        uploadBytes: 0,
      );

      await tester.pumpWidget(const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: HistoryPage(),
      ));
      await tester.pumpAndSettle();

      expect(find.text('01:30:00'), findsOneWidget);
      expect(find.text('10:00 AM – 11:30 AM'), findsOneWidget);
      expect(find.text('Date only'), findsNothing);
    });

    testWidgets('ManualEntrySheet explains alert exclusion and optional date-only time behavior', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ManualEntrySheet(
            sessionsRepository: sessionsRepo,
            networks: const [],
          ),
        ),
      ));

      expect(
        find.textContaining('excluded from daily limit alerts'),
        findsOneWidget,
      );
      expect(
        find.textContaining('leave both blank to record a date only'),
        findsOneWidget,
      );
    });
  });

  group('UX-03: Explicit usage scopes across Overview and Daily Alerts', () {
    testWidgets('1 GB measured + 0.5 GB recovered + 2 GB manual shows 3.50 GB recorded vs 1.50 GB alert-counted with explicit scope labels', (tester) async {
      const gb = DailyUsageAlertSettings.bytesPerGb;
      final ref = DateTime.utc(2026, 11, 20, 12, 0);

      await alertSettingsRepo.saveSettings(const DailyUsageAlertSettings(
        enabled: true,
        dailyLimitBytes: 5 * gb,
      ));

      await sessionsRepo.importPendingSession(
        sourceUuid: 'scope-m1',
        networkId: null,
        startTime: DateTime.utc(2026, 11, 20, 8, 0),
        endTime: DateTime.utc(2026, 11, 20, 8, 30),
        durationSeconds: 1800,
        downloadBytes: gb,
        uploadBytes: 0,
      );
      await sessionsRepo.importPendingSession(
        sourceUuid: 'scope-r1_recovered',
        networkId: null,
        startTime: DateTime.utc(2026, 11, 20, 9, 0),
        endTime: DateTime.utc(2026, 11, 20, 9, 10),
        durationSeconds: 600,
        downloadBytes: gb ~/ 2,
        uploadBytes: 0,
      );
      await db.into(db.sessions).insert(SessionsCompanion.insert(
            startTime: DateTime.utc(2026, 11, 20, 10, 0),
            endTime: DateTime.utc(2026, 11, 20, 10, 0),
            durationSeconds: 0,
            downloadBytes: 2 * gb,
            uploadBytes: 0,
            totalBytes: 2 * gb,
            recordType: const Value('manual'),
            hasExactTimestamps: const Value(false),
          ));

      final (start, end) = const DateFilterValue(type: DateFilterType.today)
          .toDateRange(ref);
      final overview = await analyticsRepo.getUsageOverview(
        startDate: start,
        endDate: end,
      );
      final alertStatus = await dailyCalculator.calculate(referenceTime: ref);

      expect(overview.totalBytes, (3.5 * gb).round());
      expect(alertStatus.usedBytes, (1.5 * gb).round());

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                UsageOverviewCard(
                  overviewData: overview,
                  dailyUsage: const <DailyUsage>[],
                  filter: const DateFilterValue(type: DateFilterType.today),
                  isLoading: false,
                  onFilterChanged: (_) {},
                ),
                DailyUsageAlertCard(
                  settings: const DailyUsageAlertSettings(
                    enabled: true,
                    dailyLimitBytes: 5 * gb,
                  ),
                  status: alertStatus,
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      ));

      expect(
        find.text('Recorded usage (includes manual entries) • excludes live session'),
        findsOneWidget,
      );
      expect(find.text('3.50 GB'), findsWidgets);
      expect(
        find.text("Today's counted usage: Measured + Recovered (manual excluded)"),
        findsOneWidget,
      );
      expect(find.textContaining('1.50 GB / 5.00 GB'), findsOneWidget);
    });
  });

  group('UX-08: Africa/Cairo reporting-day grouping and copy', () {
    testWidgets('History groups instants around Cairo midnight consistently regardless of non-Cairo timestamps', (tester) async {
      // Reference instant: 2026-11-20 22:30 UTC -> Nov 21 00:30 Africa/Cairo ("Today" = Nov 21 Cairo)
      final refCairoNov21 = DateTime.utc(2026, 11, 20, 22, 30);

      // Session A: 2026-11-20 21:45 UTC -> Nov 20 23:45 Cairo ("Yesterday")
      await sessionsRepo.saveSession(
        networkId: null,
        startTime: DateTime.utc(2026, 11, 20, 21, 45),
        endTime: DateTime.utc(2026, 11, 20, 21, 55),
        durationSeconds: 600,
        downloadBytes: 100,
        uploadBytes: 0,
      );

      // Session B: 2026-11-20 22:05 UTC -> Nov 21 00:05 Cairo ("Today", even though still Nov 20 in UTC & New York!)
      await sessionsRepo.saveSession(
        networkId: null,
        startTime: DateTime.utc(2026, 11, 20, 22, 5),
        endTime: DateTime.utc(2026, 11, 20, 22, 15),
        durationSeconds: 600,
        downloadBytes: 200,
        uploadBytes: 0,
      );

      expect(
        ReportingTime.reportingDay(DateTime.utc(2026, 11, 20, 21, 45)),
        DateTime(2026, 11, 20),
      );
      expect(
        ReportingTime.reportingDay(DateTime.utc(2026, 11, 20, 22, 5)),
        DateTime(2026, 11, 21),
      );

      await tester.pumpWidget(MaterialApp(
        home: HistoryPage(referenceTime: refCairoNov21),
      ));
      await tester.pumpAndSettle();

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Yesterday'), findsOneWidget);
      expect(find.textContaining('Reporting day: Africa/Cairo'), findsOneWidget);

      // Switch to Usage Analysis tab and verify footnote says midnight Africa/Cairo, never local midnight
      await tester.tap(find.text('Usage Analysis'));
      await tester.pumpAndSettle();

      expect(find.textContaining('midnight Africa/Cairo'), findsOneWidget);
      expect(find.textContaining('local midnight'), findsNothing);
    });
  });

  group('UX-04, UX-05, UX-09 & UX-22: Notification readiness, presets, thresholds & centralized sync', () {
    testWidgets('Never labels not_requested as denied; triggers in-app permission request and shows channel settings when channel disabled', (tester) async {
      alertNotifier.permissionStatus =
          AlertNotificationPermissionStatus.notRequested;
      alertNotifier.onRequestResult =
          AlertNotificationPermissionStatus.granted;

      final alertsCubit = getIt<DailyAlertsCubit>();
      addTearDown(alertsCubit.close);

      await tester.pumpWidget(MaterialApp(
        home: AlertsSettingsPage(
          cubit: alertsCubit,
          referenceTime: DateTime.utc(2026, 11, 20, 12, 0),
        ),
      ));
      await tester.pumpAndSettle();

      // Not requested yet -> never claims "denied"
      expect(find.text('Notifications not turned on yet'), findsOneWidget);
      expect(find.textContaining('denied'), findsNothing);
      expect(find.text('Turn on Notifications'), findsOneWidget);

      // Persistent background timing disclosure is present
      expect(
        find.textContaining('If Android stops the app in the background'),
        findsOneWidget,
      );

      // Request permission in-app -> transitions to allowed
      await tester.tap(find.text('Turn on Notifications'));
      await tester.pumpAndSettle();

      expect(alertNotifier.requestCalls, 1);
      expect(find.text('Notifications allowed'), findsOneWidget);

      // Simulate channel disabled -> routes directly to channel settings
      alertNotifier.permissionStatus = const AlertNotificationPermissionStatus(
        enabled: false,
        reason: 'channel_disabled',
      );
      await alertsCubit.load(referenceTime: DateTime.utc(2026, 11, 20, 12, 0));
      await tester.pumpAndSettle();

      expect(find.text('Daily Usage Alerts channel turned off'), findsOneWidget);
      await tester.tap(find.text('Open Channel Settings'));
      await tester.pumpAndSettle();
      expect(alertNotifier.openSettingsCalls, 1);
      expect(alertNotifier.lastOpenChannel, isTrue);
    });

    testWidgets('Dashboard DailyUsageAlertCard surfaces notification readiness independently', (tester) async {
      const gb = DailyUsageAlertSettings.bytesPerGb;
      final status = await dailyCalculator.calculate(
        referenceTime: DateTime.utc(2026, 11, 20, 12, 0),
        limitBytesOverride: 5 * gb,
        useLimitOverride: true,
      );

      var turnOnTapped = false;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: DailyUsageAlertCard(
            settings: const DailyUsageAlertSettings(
              enabled: true,
              dailyLimitBytes: 5 * gb,
            ),
            status: status,
            permissionStatus: AlertNotificationPermissionStatus.notRequested,
            onTap: () {},
            onRequestPermission: () => turnOnTapped = true,
          ),
        ),
      ));

      expect(
        find.textContaining('Notifications not turned on yet'),
        findsOneWidget,
      );
      await tester.tap(find.text('Turn on'));
      expect(turnOnTapped, isTrue);
    });

    testWidgets('UX-09: Presets (2/5/10 GB), live GB threshold previews, and Reached/Next/Not reached states work', (tester) async {
      const gb = DailyUsageAlertSettings.bytesPerGb;
      final ref = DateTime.utc(2026, 11, 20, 14, 0);

      // Insert 3 GB measured usage (with a 5 GB limit -> 60%: 50% Reached today, 80% Next, 100% Not reached)
      await sessionsRepo.importPendingSession(
        sourceUuid: 'thresh-m1',
        networkId: null,
        startTime: DateTime.utc(2026, 11, 20, 10, 0),
        endTime: DateTime.utc(2026, 11, 20, 11, 0),
        durationSeconds: 3600,
        downloadBytes: 3 * gb,
        uploadBytes: 0,
      );

      final alertsCubit = getIt<DailyAlertsCubit>();
      addTearDown(alertsCubit.close);

      await tester.pumpWidget(MaterialApp(
        home: AlertsSettingsPage(cubit: alertsCubit, referenceTime: ref),
      ));
      await tester.pumpAndSettle();

      // Tap 5 GB preset -> immediately updates threshold previews without saving yet!
      await tester.ensureVisible(find.text('5 GB'));
      await tester.tap(find.text('5 GB'));
      await tester.pumpAndSettle();

      expect(find.text('50% = 2.5 GB'), findsOneWidget);
      expect(find.text('80% = 4 GB'), findsOneWidget);
      expect(find.text('100% = 5 GB'), findsOneWidget);
      expect(find.text('Reached today'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Not reached'), findsOneWidget);
      expect(
        find.textContaining('at most one alert per Africa/Cairo reporting day'),
        findsOneWidget,
      );

      // Tap 10 GB preset -> 3 GB is 30%, so 50% becomes Next!
      await tester.tap(find.text('10 GB'));
      await tester.pumpAndSettle();
      expect(find.text('50% = 5 GB'), findsOneWidget);
      expect(find.text('80% = 8 GB'), findsOneWidget);
      expect(find.text('100% = 10 GB'), findsOneWidget);
      expect(find.text('Reached today'), findsNothing);
      expect(find.text('Next'), findsOneWidget);
    });

    test('UX-22: History refresh ingests pending sessions AND reconciles alerts with dedupe and permission retry', () async {
      const gb = DailyUsageAlertSettings.bytesPerGb;
      final now = DateTime.now().toUtc();

      await alertSettingsRepo.saveSettings(const DailyUsageAlertSettings(
        enabled: true,
        dailyLimitBytes: 5 * gb,
        thresholds: [50, 80, 100],
      ));

      // Queue a 4.2 GB pending session (crosses 50% and 80%) while notifications are denied.
      alertNotifier.permissionStatus = const AlertNotificationPermissionStatus(
        enabled: false,
        reason: 'denied',
      );
      fakeNative.pending.add({
        'uuid': 'hist-sync-80',
        'startTimeMs': now.subtract(const Duration(minutes: 20)).millisecondsSinceEpoch,
        'endTimeMs': now.subtract(const Duration(minutes: 5)).millisecondsSinceEpoch,
        'durationSeconds': 900,
        'downloadBytes': (4.2 * gb).round(),
        'uploadBytes': 0,
        'networkId': null,
        'periodId': 'p-hist-1',
      });

      final cubit = getIt<SessionsCubit>();
      addTearDown(cubit.close);

      // First History fetch ingests the session; delivery fails because permission is denied (NOT marked delivered).
      await cubit.fetch();
      expect(cubit.state.sessions.length, 1);
      expect(alertNotifier.delivered, isEmpty);

      // Grant notification permission and refresh History again -> reconciles & delivers 50% and 80% once!
      alertNotifier.permissionStatus =
          AlertNotificationPermissionStatus.granted;
      await cubit.refresh(silent: true);
      expect(alertNotifier.delivered.length, 2);

      // Subsequent History refresh or Monitoring sync must not duplicate already-delivered thresholds.
      await cubit.refresh(silent: true);
      await syncCoordinator.syncPendingAndReconcile();
      expect(alertNotifier.delivered.length, 2);
    });
  });

  group('UX-06 & UX-07: Cross-tab freshness and unavailable Wi-Fi SSID UX', () {
    testWidgets('UX-06: Completing a session or adding a manual entry refreshes History, Usage Analysis, and Dashboard without pull-to-refresh', (tester) async {
      fakeNative.setWifi(connected: true, ssid: 'DormNet');

      await tester.pumpWidget(const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AppShell(),
      ));
      await tester.pumpAndSettle();

      // Switch to History initially -> empty
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('No sessions recorded yet'), findsOneWidget);

      // Back to Dashboard, simulate completed pending session arriving, then switch to History
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();

      final now = DateTime.now();
      fakeNative.pending.add({
        'uuid': 'fresh-session-1',
        'startTimeMs': now.subtract(const Duration(minutes: 4)).millisecondsSinceEpoch,
        'endTimeMs': now.millisecondsSinceEpoch,
        'durationSeconds': 240,
        'downloadBytes': 25 * 1024 * 1024,
        'uploadBytes': 5 * 1024 * 1024,
        'networkId': null,
        'periodId': 'p-fresh',
      });

      // Switch to History -> session appears automatically without pull-to-refresh!
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.byType(SessionCard), findsOneWidget);
      expect(find.text('30.00 MB'), findsOneWidget);

      // Create a manual entry and return to Dashboard -> Usage Overview reflects 30 MB + 50 MB = 80 MB!
      await sessionsRepo.createManualEntry(
        date: now,
        downloadBytes: 50 * 1024 * 1024,
        uploadBytes: 0,
      );
      syncCoordinator.notifyUsageChanged();

      // Switch to Usage Analysis tab -> sees both sessions
      await tester.tap(find.text('Usage Analysis'));
      await tester.pumpAndSettle();
      expect(find.text('80.00 MB'), findsOneWidget);

      // Switch back to Dashboard -> Usage Overview shows updated 80.00 MB
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('80.00 MB'), findsWidgets);
    });

    test('UX-07: Denying location and notification permissions never blocks monitoring and granting restores SSID without restart', () async {
      fakeNative.setWifi(connected: true, ssid: null);
      fakeNative.locationPermission = const LocationPermissionStatus(
        granted: false,
        canReadSsid: false,
        status: 'denied',
      );
      alertNotifier.permissionStatus = const AlertNotificationPermissionStatus(
        enabled: false,
        reason: 'denied',
      );

      final monitoringCubit = getIt<MonitoringCubit>();
      addTearDown(monitoringCubit.close);
      await monitoringCubit.initialize();

      // Denying both location and notifications must NOT block monitoring!
      final started = await monitoringCubit.startMonitoring();
      expect(started, isTrue);
      expect(monitoringCubit.state.status, MonitoringStatus.active);
      expect(monitoringCubit.state.detectedSsid, isNull);
      expect(
        monitoringCubit.state.locationPermission.readiness,
        SsidPermissionReadiness.denied,
      );

      // Grant location permission and simulate SSID becoming readable without restarting app
      fakeNative.locationPermission = LocationPermissionStatus.allowed;
      fakeNative.setWifi(connected: true, ssid: 'Dorm-Hall-A');
      await monitoringCubit.requestLocationPermission();

      expect(fakeNative.requestLocationPermissionCalls, 1);
      expect(monitoringCubit.state.detectedSsid, 'Dorm-Hall-A');

      await monitoringCubit.stopMonitoring();
    });

    testWidgets('UX-07: CurrentSessionCard displays Network name unavailable, explanation, and recovery actions', (tester) async {
      var allowTapped = false;
      var settingsTapped = false;

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CurrentSessionCard(
              status: MonitoringStatus.inactive,
              isBusy: false,
              isStarting: false,
              isStopping: false,
              wifiConnected: true,
              ssid: null,
              assignedNetworkName: null,
              isUnassigned: true,
              activeSession: null,
              elapsed: Duration.zero,
              locationPermission: const LocationPermissionStatus(
                granted: false,
                canReadSsid: false,
                status: 'denied',
              ),
              onRequestLocationPermission: () => allowTapped = true,
              onOpenLocationSettings: () => settingsTapped = true,
              onStart: () {},
              onStop: () {},
            ),
          ),
        ),
      ));

      expect(
        find.text('Wi-Fi: Connected — Network name unavailable'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Android location permission is required'),
        findsOneWidget,
      );
      expect(find.text('Allow Permission'), findsOneWidget);

      await tester.tap(find.text('Allow Permission'));
      expect(allowTapped, isTrue);
      expect(settingsTapped, isFalse);

      // Permanently denied state -> directs user to Open App Settings
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CurrentSessionCard(
              status: MonitoringStatus.inactive,
              isBusy: false,
              isStarting: false,
              isStopping: false,
              wifiConnected: true,
              ssid: null,
              assignedNetworkName: null,
              isUnassigned: true,
              activeSession: null,
              elapsed: Duration.zero,
              locationPermission: const LocationPermissionStatus(
                granted: false,
                canReadSsid: false,
                status: 'permanently_denied',
              ),
              onRequestLocationPermission: () => allowTapped = true,
              onOpenLocationSettings: () => settingsTapped = true,
              onStart: () {},
              onStop: () {},
            ),
          ),
        ),
      ));

      expect(find.text('Open App Settings'), findsOneWidget);
      await tester.tap(find.text('Open App Settings'));
      expect(settingsTapped, isTrue);
    });
  });
}
