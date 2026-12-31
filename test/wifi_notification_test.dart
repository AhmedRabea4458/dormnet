// Tests for the Wi-Fi classification notification flow.
//
// Verifies that:
//  - pendingDetection stays null for null-SSID connections (native handles it)
//  - in-app prompt fires when SSID is available
//  - network assignment, unassigned continuation, and period dedup work correctly

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/features/monitoring/data/datasources/monitoring_native_data_source.dart';
import 'package:dormnet_mini/features/monitoring/data/repositories/monitoring_repository_impl.dart';
import 'package:dormnet_mini/features/monitoring/presentation/cubit/monitoring_cubit.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_local_datasource.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_native_datasource.dart';
import 'package:dormnet_mini/features/networks/data/repositories/networks_repository.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_local_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_native_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';

import 'support/fake_monitoring_service.dart';

void main() {
  late AppDatabase db;
  late NetworksRepository networksRepo;
  late SessionsRepository sessionsRepo;
  late FakeMonitoringService fake;
  late MonitoringCubit cubit;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    fake = FakeMonitoringService();
    networksRepo = NetworksRepository(
      NetworksLocalDataSource(db),
      NetworksNativeDataSource(fake),
    );
    sessionsRepo = SessionsRepository(
      localDataSource: SessionsLocalDataSource(db),
      nativeDataSource: SessionsNativeDataSource(fake),
    );
    cubit = MonitoringCubit(
      repository: MonitoringRepositoryImpl(
        dataSource: MonitoringDataSourceImpl(wifiTrafficService: fake),
      ),
      sessionsRepository: sessionsRepo,
    );
    addTearDown(cubit.close);
  });

  tearDown(() async {
    await db.close();
  });

  // Helper: start monitoring with optional Wi-Fi pre-state
  Future<void> startMonitoring() async {
    await cubit.startMonitoring();
  }

  test('1 — no in-app prompt when SSID is null (native notification handles it)', () async {
    fake.setWifi(connected: true, ssid: null);
    await startMonitoring();
    await cubit.refresh();

    // No in-app add/choose dialog is emitted without a notification action.
    expect(cubit.state.pendingAddNetworkSsid, isNull);
    expect(cubit.state.pendingChooseNetwork, isFalse);
    expect(cubit.state.isMonitoring, isTrue);
  });

  test('2 — active session records available SSID', () async {
    fake.setWifi(connected: true, ssid: 'DormNet-5G');
    await startMonitoring();

    expect(cubit.state.activeSession, isNotNull);
    expect(cubit.state.activeSession!.ssid, 'DormNet-5G');
  });

  test('3 — selecting existing network assigns correct session', () async {
    final net = await networksRepo.addNetwork('DormNet');
    fake.setWifi(connected: true, ssid: 'DormNet');
    await startMonitoring();

    await cubit.assignNetwork(net.id);

    expect(fake.session?.networkId, net.id);
    expect(cubit.state.activeSession?.networkId, net.id);
  });

  test('4 — kept_unassigned notification action leaves period unassigned', () async {
    fake.setWifi(connected: true, ssid: 'SomeNetwork');
    await startMonitoring();

    fake.nextUiAction = {'type': 'kept_unassigned'};
    await cubit.refresh();

    expect(fake.session?.networkId, isNull);
    expect(cubit.state.activeSession?.networkId, isNull);
  });

  test('5 — repeated Wi-Fi state callbacks do not create duplicate periods', () async {
    fake.setWifi(connected: true, ssid: 'DormNet-5G');
    await startMonitoring();
    final uuidBefore = fake.session?.uuid;

    // Same connected+ssid reported twice — no identity change
    fake.setWifi(connected: true, ssid: 'DormNet-5G');
    await cubit.refresh();

    expect(fake.session?.uuid, uuidBefore,
        reason: 'No new period should be created for the same Wi-Fi state');
  });

  test('6 — disconnect then reconnect creates new session', () async {
    fake.setWifi(connected: true, ssid: 'DormNet-5G');
    await startMonitoring();
    final firstUuid = fake.session?.uuid;

    // Add traffic so the finalized segment is not dropped
    fake.addTraffic(download: 1000);

    // Disconnect
    fake.setWifi(connected: false);
    await cubit.refresh();

    // Reconnect
    fake.setWifi(connected: true, ssid: 'DormNet-5G');
    await cubit.refresh();

    final secondUuid = fake.session?.uuid;
    expect(secondUuid, isNotNull);
    expect(secondUuid, isNot(equals(firstUuid)),
        reason: 'New connection period must have new UUID');
  });

  test('7 — assignment with old session UUID does not classify new period', () async {
    final net = await networksRepo.addNetwork('DormNet');

    fake.setWifi(connected: true, ssid: 'DormNet-5G');
    await startMonitoring();
    final oldUuid = fake.session!.uuid;

    fake.addTraffic(download: 1000);

    // Disconnect + reconnect → new period
    fake.setWifi(connected: false);
    fake.setWifi(connected: true, ssid: 'DormNet-5G');
    await cubit.refresh();
    final newUuid = fake.session!.uuid;

    expect(newUuid, isNot(equals(oldUuid)));

    // Attempt to assign using old UUID (stale notification action)
    final assigned = await fake.assignSessionNetwork(
      sessionUuid: oldUuid,
      networkId: net.id,
    );

    expect(assigned, isFalse,
        reason: 'Old uuid cannot classify new period');
    expect(fake.session?.networkId, isNull,
        reason: 'New period must remain unassigned');
  });

  test('8 — consuming open_add_network action with null SSID uses empty string', () async {
    fake.setWifi(connected: true, ssid: 'DormNet-5G');
    await startMonitoring();

    fake.nextUiAction = {'type': 'open_add_network', 'ssid': null};
    await cubit.refresh();

    expect(cubit.state.pendingAddNetworkSsid, '');
  });

  test('9 — consuming open_add_network action with valid SSID passes it through', () async {
    fake.setWifi(connected: true, ssid: 'DormNet-5G');
    await startMonitoring();

    fake.nextUiAction = {'type': 'open_add_network', 'ssid': 'GuestWifi'};
    await cubit.refresh();

    expect(cubit.state.pendingAddNetworkSsid, 'GuestWifi');
  });
}
