import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/services/wifi_traffic_service.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_local_datasource.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_native_datasource.dart';
import 'package:dormnet_mini/features/networks/data/repositories/networks_repository.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_local_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';

import 'support/fake_monitoring_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.dormnet/device');

  late AppDatabase db;
  late SessionsRepository sessionsRepo;
  late NetworksRepository networksRepo;
  final service = WifiTrafficService();

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    sessionsRepo = SessionsRepository(
      localDataSource: SessionsLocalDataSource(db),
    );
    networksRepo = NetworksRepository(
      NetworksLocalDataSource(db),
      NetworksNativeDataSource(FakeMonitoringService()),
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await db.close();
  });

  void stub(Future<Object?>? Function(MethodCall call) handler) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, handler);
  }

  Map<String, dynamic> entry(
    String uuid, {
    int download = 100,
    int upload = 50,
    int? networkId,
  }) {
    final start = DateTime.now().subtract(const Duration(minutes: 1));
    return {
      'uuid': uuid,
      'networkName': 'Wi-Fi',
      'startTimeMs': start.millisecondsSinceEpoch,
      'endTimeMs': DateTime.now().millisecondsSinceEpoch,
      'durationSeconds': 60,
      'downloadBytes': download,
      'uploadBytes': upload,
      'totalBytes': download + upload,
      'networkId': networkId,
    };
  }

  group('Pending session synchronization', () {
    test('repository importPendingEntries: malformed entries skipped, good ones imported',
        () async {
      final start = DateTime.now().subtract(const Duration(minutes: 1));
      final good = {
        'uuid': 'entry-good',
        'startTimeMs': start.millisecondsSinceEpoch,
        'endTimeMs': DateTime.now().millisecondsSinceEpoch,
        'durationSeconds': 60,
        'downloadBytes': 42,
        'uploadBytes': 8,
        'networkId': null,
      };
      final bad = Map<String, dynamic>.from(good)
        ..['uuid'] = 'entry-bad'
        ..remove('endTimeMs');

      final result = await sessionsRepo.importPendingEntries([good, bad]);

      expect(result.imported, 1);
      expect(result.processedUuids, ['entry-good']);
      expect(result.processedUuids, isNot(contains('entry-bad')));
    });

    test('repository importPendingEntries: duplicate UUID not counted twice',
        () async {
      final start = DateTime.now().subtract(const Duration(minutes: 1));
      final entry = {
        'uuid': 'dup-entry',
        'startTimeMs': start.millisecondsSinceEpoch,
        'endTimeMs': DateTime.now().millisecondsSinceEpoch,
        'durationSeconds': 60,
        'downloadBytes': 10,
        'uploadBytes': 5,
        'networkId': null,
      };

      final first = await sessionsRepo.importPendingEntries([entry]);
      expect(first.imported, 1);

      final second = await sessionsRepo.importPendingEntries([entry]);
      expect(second.imported, 0);
      // UUID is still processed (safe to remove from queue)
      expect(second.processedUuids, ['dup-entry']);

      expect((await sessionsRepo.getAllSessions()).length, 1);
    });

    test('imports entries, keeps malformed ones, removes only processed uuids',
        () async {
      final malformed = entry('malformed');
      malformed.remove('endTimeMs');

      List<dynamic>? removedUuids;

      stub((call) async {
        switch (call.method) {
          case 'getPendingSessions':
            return jsonEncode([
              entry('a', download: 10, upload: 5),
              entry('b', download: 20, upload: 10, networkId: 9999),
              malformed,
            ]);
          case 'removePendingSessions':
            removedUuids =
                (call.arguments as Map)['uuids'] as List<dynamic>;
            return removedUuids!.length;
        }
        return null;
      });

      final imported = await sessionsRepo.syncPendingSessions();

      expect(imported, 2);
      expect(removedUuids, isNotNull);
      expect(removedUuids, containsAll(['a', 'b']));
      expect(removedUuids, isNot(contains('malformed')));

      final sessions = await sessionsRepo.getAllSessions();
      expect(sessions.length, 2);
      expect(sessions.map((s) => s.sourceUuid), containsAll(['a', 'b']));

      // Missing/deleted network falls back to Unassigned (traffic preserved).
      expect(sessions.firstWhere((s) => s.sourceUuid == 'b').networkId, isNull);
    });

    test('re-syncing the same queue does not duplicate imports', () async {
      stub((call) async {
        switch (call.method) {
          case 'getPendingSessions':
            return jsonEncode([entry('dup')]);
          case 'removePendingSessions':
            return 1;
        }
        return null;
      });

      final first = await sessionsRepo.syncPendingSessions();
      expect(first, 1);

      // Simulate the native queue not being cleared (e.g. removal failed).
      final second = await sessionsRepo.syncPendingSessions();
      expect(second, 0);

      final sessions = await sessionsRepo.getAllSessions();
      expect(sessions.length, 1);
      expect(sessions.single.sourceUuid, 'dup');
    });

    test('repository import is idempotent by sourceUuid', () async {
      final start = DateTime.now().subtract(const Duration(minutes: 2));

      final first = await sessionsRepo.importPendingSession(
        sourceUuid: 'fixed-uuid',
        networkId: null,
        startTime: start,
        endTime: DateTime.now(),
        durationSeconds: 120,
        downloadBytes: 1000,
        uploadBytes: 500,
      );
      expect(first, isNotNull);

      final duplicate = await sessionsRepo.importPendingSession(
        sourceUuid: 'fixed-uuid',
        networkId: null,
        startTime: start,
        endTime: DateTime.now(),
        durationSeconds: 120,
        downloadBytes: 1000,
        uploadBytes: 500,
      );
      expect(duplicate, isNull);

      expect((await sessionsRepo.getAllSessions()).length, 1);
    });

    test('deleted network reference degrades to Unassigned', () async {
      final session = await sessionsRepo.importPendingSession(
        sourceUuid: 'stale-network',
        networkId: 123456,
        startTime: DateTime.now().subtract(const Duration(minutes: 1)),
        endTime: DateTime.now(),
        durationSeconds: 60,
        downloadBytes: 10,
        uploadBytes: 5,
      );

      expect(session, isNotNull);
      expect(session!.networkId, isNull);
    });

    test('imported session keeps the confirmed network', () async {
      final net = await networksRepo.addNetwork('Dorm WiFi');

      await sessionsRepo.importPendingSession(
        sourceUuid: 'assigned-uuid',
        networkId: net.id,
        startTime: DateTime.now().subtract(const Duration(minutes: 1)),
        endTime: DateTime.now(),
        durationSeconds: 60,
        downloadBytes: 10,
        uploadBytes: 5,
      );

      final sessions = await sessionsRepo.getAllSessions();
      expect(sessions.single.networkId, net.id);
    });
  });

  group('Active checkpoint channel', () {
    test('parses the native checkpoint', () async {
      final started = DateTime.now().subtract(const Duration(minutes: 3));
      stub((call) async {
        if (call.method == 'getActiveSession') {
          return jsonEncode({
            'uuid': 'u-1',
            'startTimeMs': started.millisecondsSinceEpoch,
            'accumulatedDownload': 1234,
            'accumulatedUpload': 567,
            'networkId': 7,
            'ssid': 'DormNet',
          });
        }
        return null;
      });

      final session = await service.getActiveSession();

      expect(session, isNotNull);
      expect(session!.uuid, 'u-1');
      expect(session.accumulatedDownload, 1234);
      expect(session.accumulatedUpload, 567);
      expect(session.totalBytes, 1801);
      expect(session.networkId, 7);
      expect(session.ssid, 'DormNet');
    });

    test('checkpoint with no assignment parses as Unassigned', () async {
      stub((call) async {
        if (call.method == 'getActiveSession') {
          return jsonEncode({
            'uuid': 'u-2',
            'startTimeMs': DateTime.now().millisecondsSinceEpoch,
            'accumulatedDownload': 0,
            'accumulatedUpload': 0,
            'networkId': null,
            'ssid': null,
          });
        }
        return null;
      });

      final session = await service.getActiveSession();
      expect(session, isNotNull);
      expect(session!.networkId, isNull);
      expect(session.totalBytes, 0);
    });

    test('malformed checkpoint returns null', () async {
      stub((call) async => 'not-json');
      expect(await service.getActiveSession(), isNull);

      stub((call) async => jsonEncode({'uuid': ''}));
      expect(await service.getActiveSession(), isNull);
    });

    test('assignSessionNetwork forwards uuid and networkId', () async {
      MethodCall? captured;
      stub((call) async {
        if (call.method == 'assignSessionNetwork') {
          captured = call;
          return true;
        }
        return null;
      });

      final ok = await service.assignSessionNetwork(
        sessionUuid: 'uuid-9',
        networkId: 42,
      );

      expect(ok, isTrue);
      final args = captured!.arguments as Map;
      expect(args['sessionUuid'], 'uuid-9');
      expect(args['networkId'], 42);
    });
  });
}
