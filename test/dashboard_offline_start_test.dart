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

/// The Dashboard must not offer Start while Wi-Fi is disconnected, and must
/// re-enable it as soon as the connection is back — without restarting the UI.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.dormnet/device');

  late AppDatabase db;
  late NetworksRepository networksRepo;
  late SessionsRepository sessionsRepo;

  var wifiConnected = false;
  var monitoring = false;

  setUp(() {
    wifiConnected = false;
    monitoring = false;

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
            case 'recoverStaleSession':
              return false;
            case 'getPendingSessions':
              return '[]';
            case 'getWifiState':
              return <String, dynamic>{
                'connected': wifiConnected,
                'ssid': wifiConnected ? 'Dorm' : null,
              };
            case 'getActiveSession':
              if (!monitoring) return null;
              return jsonEncode(<String, dynamic>{
                'uuid': 'uuid-offline-test',
                'startTimeMs': DateTime.now()
                    .subtract(const Duration(seconds: 5))
                    .millisecondsSinceEpoch,
                'accumulatedDownload': 0,
                'accumulatedUpload': 0,
                'networkId': null,
                'ssid': 'Dorm',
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

  /// Advances a bounded number of frames; the live 1-second ticker makes
  /// `pumpAndSettle` unusable once monitoring is running.
  Future<void> settle(WidgetTester tester, {int frames = 15}) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
  }

  testWidgets('Start stays disabled offline and re-enables on reconnect', (
    tester,
  ) async {
    await tester.pumpWidget(
      DormNetApp(
        networksRepository: networksRepo,
        sessionsRepository: sessionsRepo,
      ),
    );
    await settle(tester);

    // Offline: subtle hint, disabled Start, no session.
    expect(find.text('Connect to Wi-Fi to start monitoring'), findsOneWidget);

    await tester.tap(find.text('Start Monitoring'));
    await settle(tester);

    expect(monitoring, isFalse);
    expect(find.text('Connect to Wi-Fi to start monitoring'), findsOneWidget);

    // Reconnect: the idle Wi-Fi poll refreshes the button reactively.
    wifiConnected = true;
    await tester.pump(const Duration(seconds: 3));
    await settle(tester);

    expect(find.text('Connect to Wi-Fi to start monitoring'), findsNothing);

    await tester.tap(find.text('Start Monitoring'));
    await settle(tester);

    expect(monitoring, isTrue);
    expect(find.text('Start Monitoring'), findsNothing);
  });
}
