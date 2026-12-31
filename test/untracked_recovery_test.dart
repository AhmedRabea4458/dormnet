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
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late SessionsRepository sessionsRepo;
  late NetworksRepository networksRepo;
  late FakeMonitoringService fake;

  // Fixed daytime timestamp well before Africa/Cairo midnight:
  // 2026-11-20 12:00:00 UTC (14:00 Cairo).
  final baseUtc = DateTime.utc(2026, 11, 20, 12, 0, 0);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    fake = FakeMonitoringService(initialTime: baseUtc);
    final localDataSource = SessionsLocalDataSource(db);
    sessionsRepo = SessionsRepository(
      localDataSource: localDataSource,
      nativeDataSource: SessionsNativeDataSource(fake),
    );
    networksRepo = NetworksRepository(
      NetworksLocalDataSource(db),
      NetworksNativeDataSource(fake),
    );
  });

  tearDown(() async {
    await db.close();
  });

  MonitoringCubit buildCubit() {
    final cubit = MonitoringCubit(
      repository: MonitoringRepositoryImpl(
        dataSource: MonitoringDataSourceImpl(wifiTrafficService: fake),
      ),
      sessionsRepository: sessionsRepo,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  group('NFR-07: Untracked Usage Detection & Recovery Import', () {
    test('Interrupted session and recovered usage entry import into Drift as two distinct records', () async {
      final baseStart = DateTime.now().subtract(const Duration(minutes: 10));
      final checkpointTime = baseStart.add(const Duration(minutes: 5));
      final recoveryTime = DateTime.now();

      final interruptedEntry = {
        'uuid': 'session-interrupted-1',
        'networkName': 'Dorm WiFi',
        'startTimeMs': baseStart.millisecondsSinceEpoch,
        'endTimeMs': checkpointTime.millisecondsSinceEpoch,
        'durationSeconds': 300,
        'downloadBytes': 10000,
        'uploadBytes': 5000,
        'totalBytes': 15000,
        'networkId': null,
        'periodId': 'period-1',
      };

      final recoveredEntry = {
        'uuid': 'session-interrupted-1_recovered',
        'networkName': 'Unassigned (Recovered)',
        'startTimeMs': checkpointTime.millisecondsSinceEpoch,
        'endTimeMs': recoveryTime.millisecondsSinceEpoch,
        'durationSeconds': 300,
        'downloadBytes': 25000,
        'uploadBytes': 12000,
        'totalBytes': 37000,
        'networkId': null, // Strictly Unassigned
        'periodId': 'period-1',
      };

      final result = await sessionsRepo.importPendingEntries([
        interruptedEntry,
        recoveredEntry,
      ]);

      expect(result.imported, 2);
      expect(result.processedUuids, containsAll([
        'session-interrupted-1',
        'session-interrupted-1_recovered',
      ]));

      // Verify sessions fetched from repository
      final all = await sessionsRepo.getSessionsWithNetworks();
      expect(all.length, 2);

      final recovered = all.firstWhere((s) => s.session.sourceUuid == 'session-interrupted-1_recovered');
      expect(recovered.networkName, 'Unassigned (Recovered)');
      expect(recovered.session.downloadBytes, 25000);
      expect(recovered.session.uploadBytes, 12000);
      expect(recovered.session.networkId, isNull);
      expect(recovered.session.connectionPeriodId, isNull);

      final original = all.firstWhere((s) => s.session.sourceUuid == 'session-interrupted-1');
      expect(original.session.downloadBytes, 10000);
      expect(original.session.uploadBytes, 5000);
    });

    test('Repeated recovery attempts are idempotent and do not duplicate records', () async {
      final now = DateTime.now();
      final recoveredEntry = {
        'uuid': 'session-repeat_recovered',
        'networkName': 'Unassigned (Recovered)',
        'startTimeMs': now.subtract(const Duration(minutes: 5)).millisecondsSinceEpoch,
        'endTimeMs': now.millisecondsSinceEpoch,
        'durationSeconds': 300,
        'downloadBytes': 500,
        'uploadBytes': 200,
        'totalBytes': 700,
        'networkId': null,
      };

      final firstImport = await sessionsRepo.importPendingEntries([recoveredEntry]);
      expect(firstImport.imported, 1);

      // Re-importing same entry
      final secondImport = await sessionsRepo.importPendingEntries([recoveredEntry]);
      expect(secondImport.imported, 0); // Not re-inserted
      expect(secondImport.processedUuids, contains('session-repeat_recovered'));

      final all = await sessionsRepo.getSessionsWithNetworks();
      final count = all.where((s) => s.session.sourceUuid == 'session-repeat_recovered').length;
      expect(count, 1);
    });
  });

  group('REL-01: Safe START_STICKY restart & non-attribution (F-02 / G-01)', () {
    test(
      'START_STICKY restart on same SSID finalizes confirmed session, isolates gap as Unassigned, and starts fresh unassigned segment',
      () async {
        final dorm = await networksRepo.addNetwork('DormNet');
        fake.setWifi(connected: true, ssid: 'DormNet');

        final cubit = buildCubit();
        await cubit.startMonitoring(networkId: dorm.id);
        final preCrashUuid = cubit.state.activeSession!.uuid;
        final preCrashPeriod = cubit.state.activeSession!.connectionPeriodId;

        // Confirmed traffic before crash: 10,000 down / 5,000 up on DormNet.
        fake.addTraffic(
          download: 10000,
          upload: 5000,
          sampleElapsed: const Duration(minutes: 2),
        );

        // Process killed unexpectedly; 25,000 down / 12,000 up consumed while dead.
        // SSID still reads "DormNet" at restart, which is NOT proof of continuity.
        fake.simulateProcessDeath();
        fake.simulateUnmonitoredGap(
          monotonicElapsed: const Duration(minutes: 3),
          gapDownloadBytes: 25000,
          gapUploadBytes: 12000,
        );

        // Android restarts service via START_STICKY (null intent).
        await fake.simulateStickyRestart();

        // App reattaches / refreshes state.
        await cubit.refresh();

        final postRestartSession = cubit.state.activeSession;
        expect(postRestartSession, isNotNull);
        expect(postRestartSession!.uuid, isNot(equals(preCrashUuid)));
        expect(
          postRestartSession.connectionPeriodId,
          isNot(equals(preCrashPeriod)),
        );
        expect(
          postRestartSession.networkId,
          isNull,
          reason: 'Post-restart segment must never inherit old network assignment',
        );
        expect(postRestartSession.accumulatedDownload, 0);
        expect(postRestartSession.accumulatedUpload, 0);

        // Stale assignment targeting pre-crash UUID must be rejected.
        final staleApplied = await fake.assignSessionNetwork(
          sessionUuid: preCrashUuid,
          networkId: dorm.id,
        );
        expect(staleApplied, isFalse);
        expect((await fake.getActiveSession())!.networkId, isNull);

        // Post-restart traffic must not double-count the gap bytes.
        fake.addTraffic(
          download: 4000,
          upload: 1000,
          sampleElapsed: const Duration(seconds: 30),
        );
        await cubit.stopMonitoring();

        final all = await sessionsRepo.getAllSessions();
        expect(all.length, 3);

        final confirmed =
            all.singleWhere((s) => s.sourceUuid == preCrashUuid);
        expect(confirmed.networkId, dorm.id);
        expect(confirmed.recordType, 'measured');
        expect(confirmed.downloadBytes, 10000);
        expect(confirmed.uploadBytes, 5000);

        final recovered = all.singleWhere(
          (s) => s.sourceUuid == '${preCrashUuid}_recovered',
        );
        expect(recovered.networkId, isNull);
        expect(recovered.connectionPeriodId, isNull);
        expect(recovered.recordType, 'recovered');
        expect(recovered.downloadBytes, 25000);
        expect(recovered.uploadBytes, 12000);

        final postRestart = all.singleWhere(
          (s) => s.sourceUuid == postRestartSession.uuid,
        );
        expect(postRestart.networkId, isNull);
        expect(postRestart.recordType, 'measured');
        expect(postRestart.downloadBytes, 4000);
        expect(postRestart.uploadBytes, 1000);
      },
    );

    test(
      'START_STICKY restart while Wi-Fi is disconnected finalizes checkpoint and does not open an offline session',
      () async {
        final dorm = await networksRepo.addNetwork('DormNet');
        fake.setWifi(connected: true, ssid: 'DormNet');

        final cubit = buildCubit();
        await cubit.startMonitoring(networkId: dorm.id);
        final preCrashUuid = cubit.state.activeSession!.uuid;
        fake.addTraffic(download: 8000, upload: 2000);

        fake.simulateProcessDeath();
        fake.setWifi(connected: false, nativeAutoSplit: false);
        fake.simulateUnmonitoredGap(
          monotonicElapsed: const Duration(minutes: 1),
          gapDownloadBytes: 3000,
          gapUploadBytes: 500,
        );

        await fake.simulateStickyRestart();
        expect(fake.running, isTrue);
        expect(await fake.getActiveSession(), isNull);

        final imported = await sessionsRepo.syncPendingSessions();
        expect(imported, 2);

        final all = await sessionsRepo.getAllSessions();
        final confirmed =
            all.singleWhere((s) => s.sourceUuid == preCrashUuid);
        final recovered = all.singleWhere(
          (s) => s.sourceUuid == '${preCrashUuid}_recovered',
        );
        expect(confirmed.networkId, dorm.id);
        expect(confirmed.downloadBytes, 8000);
        expect(recovered.networkId, isNull);
        expect(recovered.downloadBytes, 3000);
      },
    );
  });

  group('REL-01: Boot, clock, counter, and reporting-day continuity (F-03)', () {
    test(
      'Different boot preserves confirmed session and never fabricates recovered bytes even if post-boot counters exceed baseline',
      () async {
        final dorm = await networksRepo.addNetwork('DormNet');
        fake.setWifi(connected: true, ssid: 'DormNet');

        final cubit = buildCubit();
        await cubit.startMonitoring(networkId: dorm.id);
        final uuid = cubit.state.activeSession!.uuid;

        fake.addTraffic(download: 5000, upload: 2000);
        final preRebootBaselineRx = fake.wlanRxBytes;
        final preRebootBaselineTx = fake.wlanTxBytes;

        fake.simulateProcessDeath();
        // Device reboots and then consumes even more bytes than pre-reboot baseline.
        fake.simulateDeviceReboot(
          wallDowntime: const Duration(minutes: 5),
          postBootRxBytes: preRebootBaselineRx + 90000,
          postBootTxBytes: preRebootBaselineTx + 40000,
        );

        await cubit.initialize();

        final all = await sessionsRepo.getAllSessions();
        expect(all.length, 1);
        expect(all.single.sourceUuid, uuid);
        expect(all.single.networkId, dorm.id);
        expect(all.single.downloadBytes, 5000);
        expect(all.single.uploadBytes, 2000);
        expect(all.where((s) => s.recordType == 'recovered'), isEmpty);
      },
    );

    test(
      'Missing boot/monotonic proof or missing lastCheckpointMs finalizes confirmed portion without fabricating duration or gap bytes',
      () async {
        final dorm = await networksRepo.addNetwork('DormNet');
        fake.setWifi(connected: true, ssid: 'DormNet');
        await fake.startMonitoringService();
        final uuid = fake.session!.uuid;
        await fake.assignSessionNetwork(sessionUuid: uuid, networkId: dorm.id);
        fake.addTraffic(download: 6000, upload: 1500);

        final startMs = fake.storedCheckpoint!['startTimeMs'] as int;
        // Strip monotonic boot proof and lastCheckpointMs (legacy/incomplete checkpoint).
        fake.storedCheckpoint!
          ..remove('bootCount')
          ..remove('checkpointElapsedRealtimeMs')
          ..remove('lastCheckpointMs');

        fake.simulateProcessDeath();
        fake.simulateUnmonitoredGap(
          monotonicElapsed: const Duration(minutes: 10),
          gapDownloadBytes: 50000,
          gapUploadBytes: 10000,
        );

        expect(await fake.recoverStaleSession(), isTrue);
        await sessionsRepo.syncPendingSessions();

        final all = await sessionsRepo.getAllSessions();
        expect(all.length, 1);
        expect(all.single.sourceUuid, uuid);
        expect(all.single.networkId, dorm.id);
        expect(all.single.downloadBytes, 6000);
        expect(all.single.durationSeconds, 0);
        expect(all.single.endTime.millisecondsSinceEpoch, startMs);
      },
    );

    test(
      'Large wall-clock jump during outage rejects unverified gap recovery while preserving confirmed portion',
      () async {
        fake.setWifi(connected: true, ssid: 'DormNet');
        await fake.startMonitoringService();
        final uuid = fake.session!.uuid;
        fake.addTraffic(download: 3000, upload: 1000);

        fake.simulateProcessDeath();
        // Monotonic clock advances 1 minute, but wall clock jumps 20 minutes.
        fake.simulateUnmonitoredGap(
          monotonicElapsed: const Duration(minutes: 1),
          wallClockElapsed: const Duration(minutes: 20),
          gapDownloadBytes: 15000,
          gapUploadBytes: 5000,
        );

        expect(await fake.recoverStaleSession(), isTrue);
        await sessionsRepo.syncPendingSessions();

        final all = await sessionsRepo.getAllSessions();
        expect(all.length, 1);
        expect(all.single.sourceUuid, uuid);
        expect(all.where((s) => s.recordType == 'recovered'), isEmpty);
      },
    );

    test(
      'Cross-midnight (Africa/Cairo) unmonitored gap does not fabricate a multi-day recovered record',
      () async {
        // 2026-11-20 21:55 UTC == 23:55 Africa/Cairo (5 minutes before Cairo midnight).
        fake.setNow(DateTime.utc(2026, 11, 20, 21, 55, 0));
        fake.setWifi(connected: true, ssid: 'DormNet');
        await fake.startMonitoringService();
        final uuid = fake.session!.uuid;
        fake.addTraffic(
          download: 4200,
          upload: 800,
          sampleElapsed: const Duration(minutes: 1),
        );

        fake.simulateProcessDeath();
        // Outage crosses Cairo midnight (23:56 -> 00:16 Cairo).
        fake.simulateUnmonitoredGap(
          monotonicElapsed: const Duration(minutes: 20),
          gapDownloadBytes: 30000,
          gapUploadBytes: 10000,
        );

        expect(await fake.recoverStaleSession(), isTrue);
        await sessionsRepo.syncPendingSessions();

        final all = await sessionsRepo.getAllSessions();
        expect(all.length, 1);
        expect(all.single.sourceUuid, uuid);
        expect(all.single.downloadBytes, 4200);
        expect(all.where((s) => s.recordType == 'recovered'), isEmpty);
      },
    );

    test(
      'Counter reset (negative delta) during outage preserves confirmed portion and skips recovered record',
      () async {
        fake.setWifi(connected: true, ssid: 'DormNet');
        await fake.startMonitoringService();
        final uuid = fake.session!.uuid;
        fake.addTraffic(download: 12000, upload: 4000);

        fake.simulateProcessDeath();
        // Interface counter reset below baseline without a full reboot.
        fake.elapsedRealtimeMs += 30000;
        fake.setNow(fake.now.add(const Duration(seconds: 30)));
        fake.wlanRxBytes = 200;
        fake.wlanTxBytes = 100;

        expect(await fake.recoverStaleSession(), isTrue);
        await sessionsRepo.syncPendingSessions();

        final all = await sessionsRepo.getAllSessions();
        expect(all.length, 1);
        expect(all.single.sourceUuid, uuid);
        expect(all.single.downloadBytes, 12000);
      },
    );
  });

  group('REL-01: Assignment consistency, persistence ordering & separation (F-10)', () {
    test(
      'Recovery preserves confirmed networkId from checkpoint even if active-assignment slot was cleared',
      () async {
        final dorm = await networksRepo.addNetwork('DormNet');
        fake.setWifi(connected: true, ssid: 'DormNet');
        await fake.startMonitoringService();
        final uuid = fake.session!.uuid;
        await fake.assignSessionNetwork(sessionUuid: uuid, networkId: dorm.id);
        fake.addTraffic(download: 7000, upload: 3000);

        // Simulate active_session_assignment key missing while checkpoint retained networkId.
        fake.storedActiveAssignment = null;
        fake.simulateProcessDeath();

        expect(await fake.recoverStaleSession(), isTrue);
        await sessionsRepo.syncPendingSessions();

        final saved = (await sessionsRepo.getAllSessions()).single;
        expect(saved.sourceUuid, uuid);
        expect(saved.networkId, dorm.id);
      },
    );

    test(
      'Failed queue commit leaves checkpoint intact so confirmed session is recovered on retry without loss',
      () async {
        final dorm = await networksRepo.addNetwork('DormNet');
        fake.setWifi(connected: true, ssid: 'DormNet');
        await fake.startMonitoringService();
        final uuid = fake.session!.uuid;
        await fake.assignSessionNetwork(sessionUuid: uuid, networkId: dorm.id);
        fake.addTraffic(download: 9000, upload: 1000);

        fake.simulateProcessDeath();
        fake.simulateUnmonitoredGap(
          monotonicElapsed: const Duration(minutes: 1),
          gapDownloadBytes: 2000,
          gapUploadBytes: 500,
        );

        // First recovery commit fails: checkpoint must NOT be wiped.
        fake.failNextQueueCommit = true;
        expect(await fake.recoverStaleSession(), isFalse);
        expect(fake.storedCheckpoint, isNotNull);
        expect(fake.pending, isEmpty);

        // Retry succeeds and repeated recovery afterwards is a no-op.
        expect(await fake.recoverStaleSession(), isTrue);
        expect(fake.storedCheckpoint, isNull);
        expect(await fake.recoverStaleSession(), isFalse);

        await sessionsRepo.syncPendingSessions();
        final all = await sessionsRepo.getAllSessions();
        expect(all.length, 2);
        expect(
          all.singleWhere((s) => s.sourceUuid == uuid).networkId,
          dorm.id,
        );
        expect(
          all.singleWhere((s) => s.sourceUuid == '${uuid}_recovered').networkId,
          isNull,
        );
      },
    );

    test(
      'Repository forces recovered entries to Unassigned/no-period and keeps manual records separate',
      () async {
        final dorm = await networksRepo.addNetwork('DormNet');

        final manual = await sessionsRepo.createManualEntry(
          date: DateTime(2026, 11, 20),
          downloadBytes: 5000,
          uploadBytes: 1000,
          networkId: dorm.id,
          notes: 'Manual entry',
        );

        // Even if a corrupted queue entry carries networkId or periodId on *_recovered,
        // SessionsRepository strips both to null.
        final forgedRecovered = {
          'uuid': 'forged_recovered',
          'networkName': 'DormNet',
          'startTimeMs': baseUtc.millisecondsSinceEpoch,
          'endTimeMs':
              baseUtc.add(const Duration(minutes: 2)).millisecondsSinceEpoch,
          'durationSeconds': 120,
          'downloadBytes': 4000,
          'uploadBytes': 1000,
          'totalBytes': 5000,
          'networkId': dorm.id,
          'periodId': 'period-forged',
        };

        // Negative / inverted malformed entries are rejected.
        final negativeEntry = {
          'uuid': 'negative-entry',
          'startTimeMs': baseUtc.millisecondsSinceEpoch,
          'endTimeMs':
              baseUtc.add(const Duration(minutes: 1)).millisecondsSinceEpoch,
          'durationSeconds': 60,
          'downloadBytes': -100,
          'uploadBytes': 50,
          'networkId': null,
        };

        final result = await sessionsRepo.importPendingEntries([
          forgedRecovered,
          negativeEntry,
        ]);
        expect(result.imported, 1);
        expect(result.processedUuids, ['forged_recovered']);

        final all = await sessionsRepo.getAllSessions();
        expect(all.length, 2);

        final rec =
            all.singleWhere((s) => s.sourceUuid == 'forged_recovered');
        expect(rec.recordType, 'recovered');
        expect(rec.networkId, isNull);
        expect(rec.connectionPeriodId, isNull);

        final man = all.singleWhere((s) => s.id == manual.id);
        expect(man.recordType, 'manual');
        expect(man.networkId, dorm.id);

        // Manual entry operations reject recovered records.
        await expectLater(
          sessionsRepo.deleteManualEntry(rec.id),
          throwsA(isA<SessionValidationException>()),
        );
      },
    );
  });
}
