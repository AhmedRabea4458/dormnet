import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/app/service_locator.dart';
import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/services/wifi_traffic_service.dart';
import 'package:dormnet_mini/core/theme/netscope_design_system.dart';
import 'package:dormnet_mini/features/alerts/data/datasources/alert_delivery_local_datasource.dart';
import 'package:dormnet_mini/features/alerts/data/datasources/alert_settings_local_datasource.dart';
import 'package:dormnet_mini/features/alerts/data/repositories/alert_settings_repository.dart';
import 'package:dormnet_mini/features/alerts/data/services/daily_usage_alert_notifier.dart';
import 'package:dormnet_mini/features/alerts/domain/entities/daily_usage_alert_settings.dart';
import 'package:dormnet_mini/features/alerts/domain/usecases/calculate_daily_usage.dart';
import 'package:dormnet_mini/features/alerts/domain/usecases/daily_usage_alert_engine.dart';
import 'package:dormnet_mini/features/alerts/presentation/cubit/daily_alerts_cubit.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';
import 'package:dormnet_mini/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:dormnet_mini/features/analytics/domain/repositories/analytics_repository.dart';
import 'package:dormnet_mini/features/analytics/presentation/cubit/usage_analysis_cubit.dart';
import 'package:dormnet_mini/features/analytics/presentation/cubit/usage_overview_cubit.dart';
import 'package:dormnet_mini/features/monitoring/data/datasources/monitoring_native_data_source.dart';
import 'package:dormnet_mini/features/monitoring/data/repositories/monitoring_repository_impl.dart';
import 'package:dormnet_mini/features/monitoring/domain/repositories/monitoring_repository.dart';
import 'package:dormnet_mini/features/monitoring/presentation/cubit/monitoring_cubit.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_local_datasource.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_native_datasource.dart';
import 'package:dormnet_mini/features/networks/data/repositories/networks_repository.dart';
import 'package:dormnet_mini/features/networks/presentation/cubit/networks_cubit.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_local_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/reassignment_repository.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';
import 'package:dormnet_mini/features/sessions/presentation/cubit/sessions_cubit.dart';
import 'package:dormnet_mini/main.dart';

class _StubAlertNotifier implements DailyUsageAlertNotifier {
  @override
  Future<AlertNotificationPermissionStatus> checkPermissionStatus() async =>
      AlertNotificationPermissionStatus.granted;

  @override
  Future<AlertNotificationPermissionStatus> requestPermission() async =>
      AlertNotificationPermissionStatus.granted;

  @override
  Future<bool> openNotificationSettings({bool openChannel = false}) async => true;

  @override
  Future<AlertDeliveryResult> showAlert({
    required int notificationId,
    required String title,
    required String body,
  }) async =>
      AlertDeliveryResult.deliveredOk;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.dormnet/device');

  late AppDatabase db;
  late NetworksRepository networksRepo;
  late SessionsRepository sessionsRepo;
  late ThemeModeController themeController;
  late InMemoryThemeModeStorage themeStorage;

  var monitoring = true;
  int? assignedNetworkId;

  setUp(() async {
    monitoring = true;
    assignedNetworkId = null;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'isMonitoringServiceRunning':
          return monitoring;
        case 'startMonitoringService':
          monitoring = true;
          return true;
        case 'stopMonitoringService':
          monitoring = false;
          return true;
        case 'splitActiveSession':
          return true;
        case 'assignSessionNetwork':
          assignedNetworkId = (call.arguments as Map)['networkId'] as int?;
          return true;
        case 'recoverStaleSession':
          return false;
        case 'getPendingSessions':
          return '[]';
        case 'getWifiState':
          return <String, dynamic>{'connected': true, 'ssid': null};
        case 'getActiveSession':
          if (!monitoring) return null;
          return jsonEncode(<String, dynamic>{
            'uuid': 'uuid-stitch',
            'startTimeMs': DateTime.now()
                .subtract(
                  const Duration(hours: 1, minutes: 24, seconds: 18),
                )
                .millisecondsSinceEpoch,
            'accumulatedDownload': 1267015352, // ~1.18 GB
            'accumulatedUpload': 257739980, // ~245.80 MB
            'networkId': assignedNetworkId,
            'ssid': null,
          });
      }
      return null;
    });

    db = AppDatabase(NativeDatabase.memory());
    final wifiService = WifiTrafficService();
    final sessionsLocal = SessionsLocalDataSource(db);
    final analyticsLocal = AnalyticsLocalDataSource(db);
    final analyticsRepo = AnalyticsRepositoryImpl(dataSource: analyticsLocal);
    final monitoringRepo = MonitoringRepositoryImpl(
      dataSource: MonitoringDataSourceImpl(wifiTrafficService: wifiService),
    );
    final reassignmentRepo = ReassignmentRepository(
      localDataSource: sessionsLocal,
    );
    networksRepo = NetworksRepository(
      NetworksLocalDataSource(db),
      NetworksNativeDataSource(wifiService),
    );
    sessionsRepo = SessionsRepository(localDataSource: sessionsLocal);

    final alertSettingsRepo = AlertSettingsRepository(
      localDataSource: AlertSettingsLocalDataSource(db),
    );
    final alertCalculator = DailyUsageCalculator(
      analyticsLocalDataSource: analyticsLocal,
      settingsRepository: alertSettingsRepo,
    );
    final alertNotifier = _StubAlertNotifier();
    final alertEngine = DailyUsageAlertEngine(
      settingsRepository: alertSettingsRepo,
      calculator: alertCalculator,
      deliveryStore: AlertDeliveryLocalDataSource(db),
      notifier: alertNotifier,
    );

    themeStorage = InMemoryThemeModeStorage(ThemeMode.light);
    themeController = ThemeModeController(
      storage: themeStorage,
      initialThemeMode: ThemeMode.light,
    );

    getIt.registerSingleton<ThemeModeStorage>(themeStorage);
    getIt.registerSingleton<ThemeModeController>(themeController);
    getIt.registerSingleton<SessionsRepository>(sessionsRepo);
    getIt.registerSingleton<NetworksRepository>(networksRepo);
    getIt.registerSingleton<ReassignmentRepository>(reassignmentRepo);
    getIt.registerSingleton<AnalyticsRepository>(analyticsRepo);
    getIt.registerSingleton<MonitoringRepository>(monitoringRepo);
    getIt.registerFactory<MonitoringCubit>(
      () => MonitoringCubit(
        repository: monitoringRepo,
        sessionsRepository: sessionsRepo,
        alertEngine: alertEngine,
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
        calculator: alertCalculator,
        notifier: alertNotifier,
      ),
    );

    // Seed saved network "stito", daily limit 5 GB, and completed sessions.
    final stito = await networksRepo.addNetwork('stito');
    assignedNetworkId = stito.id;

    await alertSettingsRepo.saveSettings(
      const DailyUsageAlertSettings(
        enabled: true,
        dailyLimitBytes: 5 * 1024 * 1024 * 1024,
        thresholds: [50, 80, 100],
      ),
    );

    final now = DateTime.now();
    await db.into(db.sessions).insert(
          SessionsCompanion.insert(
            networkId: Value(stito.id),
            startTime: now.subtract(const Duration(hours: 3)),
            endTime: now.subtract(const Duration(hours: 2)),
            durationSeconds: 3600,
            downloadBytes: 2662879723,
            uploadBytes: 699084083,
            totalBytes: 3361963806,
            recordType: const Value('measured'),
          ),
        );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await getIt.reset();
    await db.close();
  });

  Future<void> settle(WidgetTester tester, {int frames = 12}) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  testWidgets(
      'Dashboard renders Stitch visual hierarchy in Light & Dark modes and switches theme via header',
      (tester) async {
    await tester.pumpWidget(
      DormNetApp(
        networksRepository: networksRepo,
        sessionsRepository: sessionsRepo,
        themeController: themeController,
      ),
    );
    await settle(tester);

    // 1. Header identity & actions
    expect(find.text('NetScope'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    expect(find.byIcon(Icons.contrast_rounded), findsOneWidget);

    // 2. Current Session + Session Network Label hierarchy
    expect(find.text('Monitoring'), findsOneWidget);
    expect(find.text('Background active'), findsOneWidget);
    expect(
      find.text('Wi-Fi: Connected — Network name unavailable'),
      findsOneWidget,
    );
    expect(find.text('Total Traffic'), findsOneWidget);
    expect(find.text('1.42 GB'), findsOneWidget);
    expect(find.text('1.18 GB'), findsOneWidget);
    expect(find.text('245.80 MB'), findsOneWidget);
    expect(find.text('Session Network Label'), findsOneWidget);
    expect(find.text('Add Network'), findsOneWidget);
    expect(find.text('stito'), findsWidgets);
    expect(
      find.text(
        'Traffic is measured for the entire Wi-Fi interface — saved '
        'networks organize sessions only.',
      ),
      findsOneWidget,
    );
    expect(find.text('Stop Monitoring'), findsOneWidget);

    // 3. Daily Usage Alert & Usage Overview ordering (Alert above Overview)
    expect(find.text('Daily Usage Alert'), findsOneWidget);
    expect(find.text('Configure'), findsOneWidget);
    expect(find.text('Usage Overview'), findsOneWidget);
    expect(
      find.text('Recorded usage (includes manual entries) • excludes live'),
      findsOneWidget,
    );
    expect(find.text('7D'), findsOneWidget);
    expect(find.text('30D'), findsOneWidget);

    final alertDy = tester.getTopLeft(find.text('Daily Usage Alert')).dy;
    final overviewDy = tester.getTopLeft(find.text('Usage Overview')).dy;
    expect(alertDy, lessThan(overviewDy));

    // Verify Light theme surface active initially
    BuildContext scaffoldCtx = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(scaffoldCtx).brightness, Brightness.light);
    expect(
      Theme.of(scaffoldCtx).colorScheme.surface,
      const Color(0xFFF5F7FC),
    );

    // 4. Switch to Dark theme via header contrast menu button
    await tester.tap(find.byIcon(Icons.contrast_rounded));
    await settle(tester);
    await tester.tap(find.text('Dark'));
    await settle(tester);

    expect(themeStorage.current, ThemeMode.dark);
    scaffoldCtx = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(scaffoldCtx).brightness, Brightness.dark);
    expect(
      Theme.of(scaffoldCtx).colorScheme.surface,
      const Color(0xFF0B111E),
    );

    // 5. Switch Usage Overview period to 7D
    await tester.ensureVisible(find.text('7D'));
    await settle(tester);
    await tester.tap(find.text('7D'));
    await settle(tester);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('Download'), findsWidgets);
    expect(find.text('Upload'), findsWidgets);
  });

  testWidgets(
      'Dashboard handles narrow 320px viewport, 1.35x text scaling, and RTL without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 720),
          textScaler: TextScaler.linear(1.35),
        ),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: DormNetApp(
            networksRepository: networksRepo,
            sessionsRepository: sessionsRepo,
            themeController: themeController,
          ),
        ),
      ),
    );
    await settle(tester);

    // No RenderFlex overflow exception occurred during pump/settle
    expect(tester.takeException(), isNull);
    expect(find.text('Stop Monitoring'), findsOneWidget);
    expect(
      tester.getSize(find.widgetWithText(OutlinedButton, 'Stop Monitoring')).height,
      greaterThanOrEqualTo(48.0),
    );
  });
}
