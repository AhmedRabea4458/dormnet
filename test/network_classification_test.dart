import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/services/wifi_traffic_service.dart';
import 'package:dormnet_mini/features/monitoring/data/datasources/monitoring_native_data_source.dart';
import 'package:dormnet_mini/features/monitoring/data/repositories/monitoring_repository_impl.dart';
import 'package:dormnet_mini/features/monitoring/domain/entities/active_session_state.dart';
import 'package:dormnet_mini/features/monitoring/presentation/cubit/monitoring_cubit.dart';
import 'package:dormnet_mini/features/monitoring/presentation/cubit/monitoring_state.dart';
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

  group('Network classification', () {
    test('matching saved SSID requires explicit confirmation', () async {
      final campus = await networksRepo.addNetwork('Campus WiFi');
      fake.setWifi(connected: true, ssid: 'Campus WiFi');

      await cubit.startMonitoring();

      expect(cubit.state.isMonitoring, isTrue);
      // Nothing is assigned automatically.
      expect(cubit.state.activeSession?.networkId, isNull);
      expect(cubit.state.activeSession?.ssid, 'Campus WiFi');

      // No session row exists yet, and no assignment was written.
      expect(await sessionsRepo.getAllSessions(), isEmpty);

      await cubit.assignNetwork(campus.id);

      expect(cubit.state.activeSession?.networkId, campus.id);

      fake.addTraffic(download: 1200, upload: 300);
      await cubit.stopMonitoring();

      final sessions = await sessionsRepo.getAllSessions();
      expect(sessions.length, 1);
      expect(sessions.single.networkId, campus.id);
      expect(sessions.single.downloadBytes, 1200);
      expect(sessions.single.uploadBytes, 300);
    });

    test('new SSID requires user input then confirmation', () async {
      fake.setWifi(connected: true, ssid: 'GuestNet');

      await cubit.startMonitoring();

      expect(cubit.state.activeSession?.ssid, 'GuestNet');
      expect(cubit.state.activeSession?.networkId, isNull);

      final created = await networksRepo.addNetwork('My Guest Net');
      await cubit.assignNetwork(created.id);

      expect(created.name, 'My Guest Net');
      expect(cubit.state.activeSession?.networkId, created.id);

      final saved = await networksRepo.getAllNetworks();
      expect(saved.map((n) => n.name), contains('My Guest Net'));
    });

    test('unavailable SSID stays Unassigned and never prompts', () async {
      fake.setWifi(connected: true, ssid: null);

      await cubit.startMonitoring();

      expect(cubit.state.isMonitoring, isTrue);
      expect(cubit.state.pendingAddNetworkSsid, isNull);
      expect(cubit.state.pendingChooseNetwork, isFalse);
      expect(cubit.state.activeSession?.networkId, isNull);

      fake.addTraffic(download: 400, upload: 100);
      await cubit.stopMonitoring();

      final sessions = await sessionsRepo.getAllSessions();
      expect(sessions.length, 1);
      expect(sessions.single.networkId, isNull);
      expect(sessions.single.totalBytes, 500);
    });

    test('manual network selection assigns the session', () async {
      final dorm = await networksRepo.addNetwork('Dorm WiFi');
      fake.setWifi(connected: true, ssid: null);

      await cubit.startMonitoring();
      expect(cubit.state.activeSession?.networkId, isNull);

      await cubit.assignNetwork(dorm.id);

      expect(cubit.state.activeSession?.networkId, dorm.id);
    });

    test('dismissing the prompt keeps monitoring Unassigned', () async {
      await networksRepo.addNetwork('Campus WiFi');
      fake.setWifi(connected: true, ssid: 'Campus WiFi');

      await cubit.startMonitoring();
      fake.nextUiAction = {'type': 'kept_unassigned'};
      await cubit.refresh();

      expect(cubit.state.isMonitoring, isTrue);
      expect(cubit.state.activeSession?.networkId, isNull);
      expect(fake.running, isTrue);
    });
  });

  group('Network changes during monitoring', () {
    test('disconnect and reconnect keeps monitoring and starts unassigned segment',
        () async {
      final dorm = await networksRepo.addNetwork('DormNet');
      fake.setWifi(connected: true, ssid: 'DormNet');

      await cubit.startMonitoring();
      await cubit.assignNetwork(dorm.id);
      fake.addTraffic(download: 1000, upload: 200);

      // Disconnect: native closes the classified segment.
      fake.setWifi(connected: false);
      await cubit.refresh();

      expect(cubit.state.isMonitoring, isTrue);
      expect(fake.running, isTrue);
      expect(cubit.state.activeSession?.networkId, isNull);

      // The closed classified segment reached Drift exactly once.
      var sessions = await sessionsRepo.getAllSessions();
      expect(sessions.length, 1);
      expect(sessions.single.networkId, dorm.id);
      expect(sessions.single.downloadBytes, 1000);

      // Traffic while offline stays Unassigned.
      fake.addTraffic(download: 300);

      // Reconnect to the same SSID: new classification period.
      fake.setWifi(connected: true, ssid: 'DormNet');
      await cubit.refresh();

      expect(cubit.state.activeSession?.ssid, 'DormNet');
      expect(cubit.state.activeSession?.networkId, isNull);

      // Confirming now must not retroactively classify the offline bytes.
      await cubit.assignNetwork(dorm.id);
      fake.addTraffic(download: 50);
      await cubit.stopMonitoring();

      sessions = await sessionsRepo.getAllSessions();
      // Segment 1 (DormNet, 1000), segment 2 (unassigned offline, 300),
      // segment 3 (DormNet after confirmation, 50).
      expect(sessions.length, 3);
      expect(sessions.where((s) => s.networkId == null).length, 1);
      expect(
        sessions.where((s) => s.networkId == null).single.downloadBytes,
        300,
      );
      expect(
        sessions.map((s) => s.downloadBytes),
        containsAll([1000, 300, 50]),
      );
    });

    test(
      'network A -> B closes A and starts a new classification period',
      () async {
        final netA = await networksRepo.addNetwork('Net A');
        final netB = await networksRepo.addNetwork('Net B');
        fake.setWifi(connected: true, ssid: 'Net A');

        await cubit.startMonitoring();
        await cubit.assignNetwork(netA.id);
        fake.addTraffic(download: 900, upload: 100);

        // Direct A -> B transition; native closes the classified segment.
        fake.setWifi(connected: true, ssid: 'Net B');
        await cubit.refresh();

        expect(cubit.state.isMonitoring, isTrue);
        expect(cubit.state.activeSession?.networkId, isNull);
        expect(cubit.state.activeSession?.ssid, 'Net B');

        final sessions = await sessionsRepo.getAllSessions();
        expect(sessions.length, 1);
        expect(sessions.single.networkId, netA.id);
        expect(sessions.single.downloadBytes, 900);

        // Confirming B only classifies the new segment.
        await cubit.assignNetwork(netB.id);
        fake.addTraffic(download: 123);
        await cubit.stopMonitoring();

        final all = await sessionsRepo.getAllSessions();
        expect(all.length, 2);
        expect(all.map((s) => s.downloadBytes), containsAll([900, 123]));
      },
    );

    test(
      'a classified switch with no traffic never creates empty sessions',
      () async {
        final netA = await networksRepo.addNetwork('Net A');
        fake.setWifi(connected: true, ssid: 'Net A');

        await cubit.startMonitoring();
        await cubit.assignNetwork(netA.id);
        // No traffic yet -> native just drops the assignment.
        fake.setWifi(connected: true, ssid: 'Net B');
        await cubit.refresh();

        expect(cubit.state.activeSession?.networkId, isNull);
        expect(await sessionsRepo.getAllSessions(), isEmpty);
      },
    );
  });

  group('Active session recovery', () {
    test('restores running session from the native checkpoint', () async {
      final dorm = await networksRepo.addNetwork('DormNet');
      final started = DateTime.now().subtract(const Duration(minutes: 5));

      fake.running = true;
      fake.wifi = const WifiStateSnapshot(connected: true, ssid: 'DormNet');
      fake.session = ActiveSessionState(
        uuid: 'checkpoint-uuid',
        startTime: started,
        accumulatedDownload: 5000,
        accumulatedUpload: 2500,
        networkId: dorm.id,
        ssid: 'DormNet',
      );

      await cubit.initialize();

      expect(cubit.state.isMonitoring, isTrue);
      expect(cubit.state.activeSession!.uuid, 'checkpoint-uuid');
      expect(cubit.state.activeSession!.accumulatedDownload, 5000);
      expect(cubit.state.activeSession!.accumulatedUpload, 2500);
      expect(cubit.state.activeSession!.totalBytes, 7500);
      expect(cubit.state.elapsed.inMinutes, greaterThanOrEqualTo(4));
      expect(cubit.state.activeSession!.networkId, dorm.id);

      // Repeated restore does not create duplicate sessions.
      await cubit.initialize();
      await cubit.refresh();
      expect(await sessionsRepo.getAllSessions(), isEmpty);
      expect(cubit.state.isMonitoring, isTrue);
    });

    test('stops showing active state when the service is gone', () async {
      fake.setWifi(connected: true, ssid: 'DormNet');
      fake.running = true;
      await cubit.startMonitoring();
      expect(cubit.state.isMonitoring, isTrue);

      // Process/service disappeared without Flutter's stop call.
      fake.running = false;
      fake.session = null;
      await cubit.refresh();

      expect(cubit.state.isMonitoring, isFalse);
      expect(cubit.state.status, MonitoringStatus.inactive);
      expect(cubit.state.activeSession, isNull);
    });

    test('open session without SSID restores as Unassigned', () async {
      fake.running = true;
      fake.wifi = const WifiStateSnapshot(connected: true, ssid: null);
      fake.session = ActiveSessionState(
        uuid: 'uuid-nossid',
        startTime: DateTime.now().subtract(const Duration(minutes: 2)),
        accumulatedDownload: 100,
        accumulatedUpload: 50,
      );

      await cubit.initialize();

      expect(cubit.state.isMonitoring, isTrue);
      expect(cubit.state.activeSession?.networkId, isNull);
    });
  });

  group('Assignment safety', () {
    test(
      'confirmation always ends the previous segment, even with no traffic',
      () async {
        final dorm = await networksRepo.addNetwork('DormNet');
        fake.setWifi(connected: true, ssid: 'DormNet');

        await cubit.startMonitoring();
        final before = cubit.state.activeSession!.uuid;

        await cubit.assignNetwork(dorm.id);

        // The confirmation starts a new segment so nothing measured before the
        // decision can be classified retroactively.
        expect(fake.splitCalls, 1);
        expect(cubit.state.activeSession!.uuid, isNot(before));
        expect(cubit.state.activeSession?.networkId, dorm.id);

        // The empty previous segment is dropped instead of becoming a row.
        expect(await sessionsRepo.getAllSessions(), isEmpty);
        expect(fake.pending, isEmpty);
      },
    );

    test(
      'pre-confirmation traffic stays Unassigned and is never re-attributed',
      () async {
        final dorm = await networksRepo.addNetwork('DormNet');
        fake.setWifi(connected: true, ssid: 'DormNet');

        await cubit.startMonitoring();
        fake.addTraffic(download: 700, upload: 300);

        await cubit.assignNetwork(dorm.id);
        fake.addTraffic(download: 40);
        await cubit.stopMonitoring();

        final sessions = await sessionsRepo.getAllSessions();
        expect(sessions.length, 2);

        final unassigned = sessions.firstWhere((s) => s.networkId == null);
        final assigned = sessions.firstWhere((s) => s.networkId == dorm.id);

        expect(unassigned.downloadBytes, 700);
        expect(unassigned.uploadBytes, 300);
        expect(assigned.downloadBytes, 40);
        expect(assigned.uploadBytes, 0);
      },
    );

    test(
      'a confirmation the native service drops is not reported as assigned',
      () async {
        final dorm = await networksRepo.addNetwork('DormNet');
        fake.setWifi(connected: true, ssid: 'DormNet');
        await cubit.startMonitoring();

        fake.dropNextAssignment = true;
        final ok = await cubit.assignNetwork(dorm.id);

        // The UI follows the authoritative checkpoint, not the request.
        expect(ok, isFalse);
        expect(cubit.state.activeSession?.networkId, isNull);
        expect(cubit.state.isMonitoring, isTrue);
      },
    );

    test('lifecycle refresh does not duplicate the UI timer', () async {
      fake.setWifi(connected: true, ssid: 'DormNet');
      await cubit.startMonitoring();
      expect(cubit.hasTicker, isTrue);

      await cubit.initialize();
      await cubit.refresh();
      await cubit.refresh();

      expect(cubit.hasTicker, isTrue);

      await cubit.stopMonitoring();
      expect(cubit.hasTicker, isFalse);
    });

    test('overlapping network changes cannot both split the session', () async {
      final dorm = await networksRepo.addNetwork('DormNet');
      final library = await networksRepo.addNetwork('Library');
      fake.setWifi(connected: true, ssid: null);

      await cubit.startMonitoring();
      expect(cubit.state.activeSession?.networkId, isNull);

      // Two picks in the same tick (a fast double tap on the picker).
      final first = cubit.assignNetwork(dorm.id);
      expect(cubit.state.isAssigning, isTrue);
      final second = cubit.assignNetwork(library.id);
      await Future.wait([first, second]);

      // Only the first decision is applied, and it splits exactly once.
      expect(fake.splitCalls, 1);
      expect(cubit.state.activeSession?.networkId, dorm.id);
      expect(cubit.state.isAssigning, isFalse);
      expect(fake.pending, isEmpty);
    });

    test(
      'network change while idle does not touch a running session',
      () async {
        final dorm = await networksRepo.addNetwork('DormNet');
        fake.setWifi(connected: true, ssid: null);
        await cubit.startMonitoring();

        await cubit.stopMonitoring();
        await cubit.assignNetwork(dorm.id);

        // Idle: there is no segment to classify, so nothing changes.
        expect(cubit.state.isMonitoring, isFalse);
        expect(fake.splitCalls, 0);
      },
    );
  });

  group('Offline start guard', () {
    test(
      'does not start or raise an error while Wi-Fi is disconnected',
      () async {
        fake.setWifi(connected: false);

        await cubit.startMonitoring();

        // No native start, no false error: offline is a normal condition.
        expect(fake.startCalls, 0);
        expect(fake.running, isFalse);
        expect(cubit.state.isMonitoring, isFalse);
        expect(cubit.state.status, MonitoringStatus.initial);
        expect(cubit.state.errorMessage, isNull);
      },
    );
  });
}
