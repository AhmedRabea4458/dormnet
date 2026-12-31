import 'dart:convert';

import 'package:drift/native.dart';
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

/// Widget-level check that changing the network while monitoring is running is
/// an explicit, confirmed action — it splits the running session, so it must
/// never happen from a single stray tap.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.dormnet/device');

  late AppDatabase db;
  late NetworksRepository networksRepo;
  late SessionsRepository sessionsRepo;

  var monitoring = false;
  int? assignedNetworkId;

  setUp(() {
    monitoring = false;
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
          assignedNetworkId =
              (call.arguments as Map)['networkId'] as int?;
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
            'uuid': 'uuid-widget',
            'startTimeMs':
                DateTime.now().subtract(const Duration(seconds: 5))
                    .millisecondsSinceEpoch,
            'accumulatedDownload': 10,
            'accumulatedUpload': 5,
            'networkId': assignedNetworkId,
            'ssid': null,
          });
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

  /// Advances a bounded number of frames without `pumpAndSettle` (the live
  /// session ticks once per second, so settling would never return).
  Future<void> settle(WidgetTester tester, {int frames = 10}) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  testWidgets('changing the network during monitoring asks for confirmation',
      (tester) async {
    final home = await networksRepo.addNetwork('Home');
    await networksRepo.addNetwork('Dorm');

    await tester.pumpWidget(
      DormNetApp(
        networksRepository: networksRepo,
        sessionsRepository: sessionsRepo,
      ),
    );
    await settle(tester);

    await tester.tap(find.text('Start Monitoring'));
    await settle(tester);

    // Running, unassigned, picker available.
    expect(find.text('Start Monitoring'), findsNothing);
    expect(find.textContaining('Monitoring continues in the background'), findsOneWidget);
    expect(find.text('Unassigned'), findsOneWidget);

    // Pick "Home" from the dropdown.
    await tester.ensureVisible(find.text('Unassigned'));
    await settle(tester);
    await tester.tap(find.text('Unassigned'));
    await settle(tester);
    await tester.tap(find.text('Home').last);
    await settle(tester);

    // Nothing is applied before the user confirms.
    expect(find.text('Change session network?'), findsOneWidget);
    expect(assignedNetworkId, isNull);

    // Cancelling keeps the current classification.
    await tester.tap(find.text('Cancel'));
    await settle(tester);

    expect(find.text('Change session network?'), findsNothing);
    expect(assignedNetworkId, isNull);
    expect(monitoring, isTrue);

    // Choosing again and confirming applies it.
    await tester.tap(find.text('Unassigned'));
    await settle(tester);
    await tester.tap(find.text('Home').last);
    await settle(tester);
    await tester.tap(find.text('Change'));
    await settle(tester);

    expect(assignedNetworkId, home.id);
    expect(find.text('Home'), findsOneWidget);
  });
}
