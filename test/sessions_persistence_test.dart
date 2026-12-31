import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';
import 'package:dormnet_mini/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:dormnet_mini/features/monitoring/data/datasources/monitoring_native_data_source.dart';
import 'package:dormnet_mini/features/monitoring/data/repositories/monitoring_repository_impl.dart';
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
  late AnalyticsRepositoryImpl analyticsRepo;
  late FakeMonitoringService fakeNative;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    fakeNative = FakeMonitoringService();
    networksRepo = NetworksRepository(
      NetworksLocalDataSource(db),
      NetworksNativeDataSource(fakeNative),
    );
    sessionsRepo = SessionsRepository(
      localDataSource: SessionsLocalDataSource(db),
    );
    analyticsRepo = AnalyticsRepositoryImpl(
      dataSource: AnalyticsLocalDataSource(db),
    );
  });

  tearDown(() async {
    await db.close();
  });

  MonitoringCubit buildCubit(FakeMonitoringService fake) {
    final fakeSessionsRepo = SessionsRepository(
      localDataSource: SessionsLocalDataSource(db),
      nativeDataSource: SessionsNativeDataSource(fake),
    );
    final cubit = MonitoringCubit(
      repository: MonitoringRepositoryImpl(
        dataSource: MonitoringDataSourceImpl(wifiTrafficService: fake),
      ),
      sessionsRepository: fakeSessionsRepo,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  group('SessionsRepository Tests', () {
    test(
      '1. Saving a completed session and 4. Retrieving a session by ID',
      () async {
        final net = await networksRepo.addNetwork('Dorm WiFi');
        final start = DateTime.now().subtract(const Duration(minutes: 5));
        final end = DateTime.now();

        final session = await sessionsRepo.saveSession(
          networkId: net.id,
          startTime: start,
          endTime: end,
          durationSeconds: 300,
          downloadBytes: 1048576, // 1 MB
          uploadBytes: 524288, // 0.5 MB
          totalBytes: 1572864,
        );

        expect(session.id, isPositive);
        expect(session.networkId, net.id);
        expect(session.durationSeconds, 300);
        expect(session.downloadBytes, 1048576);
        expect(session.uploadBytes, 524288);
        expect(session.totalBytes, 1572864);

        // Verify retrieval by ID
        final retrieved = await sessionsRepo.getSessionById(session.id);
        expect(retrieved, isNotNull);
        expect(retrieved!.id, session.id);
        expect(retrieved.networkId, net.id);
        expect(retrieved.totalBytes, 1572864);
      },
    );

    test('2. Retrieving sessions in newest-first order', () async {
      final net = await networksRepo.addNetwork('Campus WiFi');
      final now = DateTime.now();

      final t1 = now.subtract(const Duration(hours: 3));
      final t2 = now.subtract(const Duration(hours: 2));
      final t3 = now.subtract(const Duration(hours: 1));

      await sessionsRepo.saveSession(
        networkId: net.id,
        startTime: t1,
        endTime: t1.add(const Duration(minutes: 10)),
        durationSeconds: 600,
        downloadBytes: 100,
        uploadBytes: 50,
      );

      await sessionsRepo.saveSession(
        networkId: net.id,
        startTime: t3,
        endTime: t3.add(const Duration(minutes: 10)),
        durationSeconds: 600,
        downloadBytes: 300,
        uploadBytes: 150,
      );

      await sessionsRepo.saveSession(
        networkId: net.id,
        startTime: t2,
        endTime: t2.add(const Duration(minutes: 10)),
        durationSeconds: 600,
        downloadBytes: 200,
        uploadBytes: 100,
      );

      final all = await sessionsRepo.getAllSessions();
      expect(all.length, 3);
      // Newest first: t3, then t2, then t1
      expect(all[0].downloadBytes, 300);
      expect(all[1].downloadBytes, 200);
      expect(all[2].downloadBytes, 100);
    });

    test('3. Retrieving sessions by network ID', () async {
      final netA = await networksRepo.addNetwork('Net A');
      final netB = await networksRepo.addNetwork('Net B');
      final now = DateTime.now();

      await sessionsRepo.saveSession(
        networkId: netA.id,
        startTime: now.subtract(const Duration(minutes: 20)),
        endTime: now.subtract(const Duration(minutes: 10)),
        durationSeconds: 600,
        downloadBytes: 1000,
        uploadBytes: 500,
      );

      await sessionsRepo.saveSession(
        networkId: netB.id,
        startTime: now.subtract(const Duration(minutes: 10)),
        endTime: now,
        durationSeconds: 600,
        downloadBytes: 2000,
        uploadBytes: 1000,
      );

      final sessionsA = await sessionsRepo.getSessionsByNetwork(netA.id);
      expect(sessionsA.length, 1);
      expect(sessionsA.first.networkId, netA.id);
      expect(sessionsA.first.downloadBytes, 1000);

      final sessionsB = await sessionsRepo.getSessionsByNetwork(netB.id);
      expect(sessionsB.length, 1);
      expect(sessionsB.first.networkId, netB.id);
      expect(sessionsB.first.downloadBytes, 2000);
    });
  });

  group('MonitoringCubit Persistence Integration Tests', () {
    test(
      '5. Session is persisted with the network confirmed at Start',
      () async {
        final net1 = await networksRepo.addNetwork('Start Network');
        final fake = FakeMonitoringService()
          ..setWifi(connected: true, ssid: 'Start Network');

        final cubit = buildCubit(fake);

        await cubit.startMonitoring(networkId: net1.id);
        expect(cubit.state.isMonitoring, isTrue);
        expect(cubit.state.activeSession?.networkId, net1.id);

        // Simulate traffic accumulated by the native sampler.
        fake.addTraffic(download: 4000, upload: 2000);

        await cubit.stopMonitoring();
        expect(cubit.state.isMonitoring, isFalse);

        final sessions = await sessionsRepo.getAllSessions();
        expect(sessions.length, 1);
        expect(sessions.first.networkId, net1.id);
        expect(sessions.first.downloadBytes, 4000);
        expect(sessions.first.uploadBytes, 2000);
        expect(sessions.first.totalBytes, 6000);
      },
    );

    test('6. Repeated Stop does not create duplicate records', () async {
      final net = await networksRepo.addNetwork('Duplicate Test');
      final fake = FakeMonitoringService()
        ..setWifi(connected: true, ssid: 'Duplicate Test');
      final cubit = buildCubit(fake);

      await cubit.startMonitoring(networkId: net.id);
      expect(cubit.state.isMonitoring, isTrue);

      // Call stopMonitoring multiple times concurrently/repeatedly.
      await Future.wait([
        cubit.stopMonitoring(),
        cubit.stopMonitoring(),
        cubit.stopMonitoring(),
      ]);

      // Extra sequential call after idle.
      await cubit.stopMonitoring();

      final sessions = await sessionsRepo.getAllSessions();
      expect(sessions.length, 1);
      expect(fake.pending, isEmpty);
    });

    test('7. Failed Start does not create a session', () async {
      final fake = FakeMonitoringService()
        ..failStart = true
        ..setWifi(connected: true, ssid: 'DormNet');

      final cubit = buildCubit(fake);

      await cubit.startMonitoring(networkId: 999);
      expect(cubit.state.isMonitoring, isFalse);
      expect(cubit.state.status, MonitoringStatus.error);

      // Calling stop on a failed session must be a no-op.
      await cubit.stopMonitoring();

      final sessions = await sessionsRepo.getAllSessions();
      expect(sessions, isEmpty);
    });
  });

  // Database migration tests live in `test/database_migration_test.dart`: they
  // build real v1/v2 database files and exercise the actual `onUpgrade` path.

  group('Filter helper coverage', () {
    late DateTime t1, t2, t3;
    late int netAId, netBId;

    setUp(() async {
      final now = DateTime.now();
      t1 = now.subtract(const Duration(days: 3));
      t2 = now.subtract(const Duration(days: 2));
      t3 = now.subtract(const Duration(days: 1));

      final netA = await networksRepo.addNetwork('Net A');
      final netB = await networksRepo.addNetwork('Net B');
      netAId = netA.id;
      netBId = netB.id;

      Future<void> save(DateTime start, int? netId, int dl) =>
          sessionsRepo.saveSession(
            networkId: netId,
            startTime: start,
            endTime: start.add(const Duration(minutes: 5)),
            durationSeconds: 300,
            downloadBytes: dl,
            uploadBytes: 0,
          );

      // t1=netA(100), t2=netB(200), t3=unassigned(300)
      await save(t1, netAId, 100);
      await save(t2, netBId, 200);
      await save(t3, null, 300);
    });

    test('date filter: startDate excludes older sessions', () async {
      final overview = await analyticsRepo.getUsageOverview(startDate: t2);
      // t2 and t3 qualify (200 + 300 = 500 download, 0 upload → total 500)
      expect(overview.downloadBytes, 500);
    });

    test('date filter: endDate excludes newer sessions', () async {
      final overview = await analyticsRepo.getUsageOverview(endDate: t2);
      // t1 and t2 qualify (100 + 200 = 300)
      expect(overview.downloadBytes, 300);
    });

    test('date filter: startDate + endDate window', () async {
      final overview = await analyticsRepo.getUsageOverview(
        startDate: t2,
        endDate: t2,
      );
      expect(overview.downloadBytes, 200);
    });

    test('network filter: specific networkId', () async {
      final daily = await analyticsRepo.getDailyUsage(networkId: netAId);
      expect(daily.length, 1);
      expect(daily.first.totalBytes, 100);
    });

    test('network filter: unassignedOnly', () async {
      final daily = await analyticsRepo.getDailyUsage(unassignedOnly: true);
      expect(daily.length, 1);
      expect(daily.first.totalBytes, 300);
    });

    test(
      'join filter: networkId + date range via getSessionsWithNetworks',
      () async {
        final rows = await sessionsRepo.getSessionsWithNetworks(
          networkId: netBId,
          startDate: t1,
          endDate: t3,
        );
        expect(rows.length, 1);
        expect(rows.first.session.downloadBytes, 200);
        expect(rows.first.network?.id, netBId);
      },
    );

    test('join filter: unassignedOnly via getSessionsWithNetworks', () async {
      final rows = await sessionsRepo.getSessionsWithNetworks(
        unassignedOnly: true,
      );
      expect(rows.length, 1);
      expect(rows.first.session.downloadBytes, 300);
      expect(rows.first.network, isNull);
    });

    test(
      'getUsageAnalysis: network + date filter matches getDailyUsage',
      () async {
        final analysis = await analyticsRepo.getUsageAnalysis(
          networkId: netAId,
          startDate: t1,
          endDate: t3,
        );
        expect(analysis.sessionCount, 1);
        expect(analysis.downloadBytes, 100);
        expect(analysis.dailyUsage.length, 1);
      },
    );
  });
}
