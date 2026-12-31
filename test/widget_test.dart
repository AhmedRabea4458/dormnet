import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/app/service_locator.dart';
import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/services/wifi_traffic_service.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.dormnet/device');

  late AppDatabase db;
  late NetworksRepository networksRepo;
  late SessionsRepository sessionsRepo;

  setUp(() {
    // The Dashboard mirrors the native Foreground Service. Widget tests have
    // no Android runtime, so stub the device channel with an idle service.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'isMonitoringServiceRunning':
          return false;
        case 'recoverStaleSession':
          return false;
        case 'getPendingSessions':
          return '[]';
        case 'getWifiState':
          return <String, dynamic>{'connected': false, 'ssid': null};
        case 'getActiveSession':
          return null;
      }
      return null;
    });

    db = AppDatabase(NativeDatabase.memory());
    final wifiService = WifiTrafficService();
    final sessionsLocal = SessionsLocalDataSource(db);
    final analyticsRepo = AnalyticsRepositoryImpl(
      dataSource: AnalyticsLocalDataSource(db),
    );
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

    getIt.registerSingleton<SessionsRepository>(sessionsRepo);
    getIt.registerSingleton<NetworksRepository>(networksRepo);
    getIt.registerSingleton<ReassignmentRepository>(reassignmentRepo);
    getIt.registerSingleton<AnalyticsRepository>(analyticsRepo);
    getIt.registerSingleton<MonitoringRepository>(monitoringRepo);
    getIt.registerFactory<MonitoringCubit>(
      () => MonitoringCubit(
        repository: monitoringRepo,
        sessionsRepository: sessionsRepo,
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
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await getIt.reset();
    await db.close();
  });

  testWidgets('DormNet app smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      DormNetApp(
        networksRepository: networksRepo,
        sessionsRepository: sessionsRepo,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('NetScope'), findsOneWidget);
    expect(find.text('No saved networks. Sessions will start as Unassigned.'),
        findsOneWidget);
  });

  testWidgets('Open Add Network dialog and cancel', (WidgetTester tester) async {
    await tester.pumpWidget(
      DormNetApp(
        networksRepository: networksRepo,
        sessionsRepository: sessionsRepo,
      ),
    );
    await tester.pumpAndSettle();

    // Tap "Add Network"
    await tester.tap(find.text('Add Network'));
    await tester.pumpAndSettle();

    expect(find.text('Add Wi-Fi Network'), findsOneWidget);

    // Tap Cancel
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Add Wi-Fi Network'), findsNothing);
  });

  testWidgets('Add Network dialog validation, duplicate, and successful save',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      DormNetApp(
        networksRepository: networksRepo,
        sessionsRepository: sessionsRepo,
      ),
    );
    await tester.pumpAndSettle();

    // Open dialog
    await tester.tap(find.text('Add Network'));
    await tester.pumpAndSettle();

    // 1. Try to save empty
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Network name cannot be empty.'), findsOneWidget);

    // 2. Enter valid name and save
    await tester.enterText(find.byType(TextField), 'Dorm WiFi');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    // Dialog should be closed, and network selected
    expect(find.text('Add Wi-Fi Network'), findsNothing);
    expect(find.text('Dorm WiFi'), findsWidgets);
    expect(find.text('Network "Dorm WiFi" saved.'), findsOneWidget);

    // 3. Dismiss snackbar then open dialog again via "Add Network" button
    ScaffoldMessenger.of(tester.element(find.text('NetScope')))
        .clearSnackBars();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Network'));
    await tester.pumpAndSettle();

    // 4. Try duplicate with extra whitespace and different casing
    await tester.enterText(find.byType(TextField), '  dorm wifi  ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('A network named "dorm wifi" already exists.'),
        findsOneWidget);

    // 5. Cancel out
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Add Wi-Fi Network'), findsNothing);
  });
}
