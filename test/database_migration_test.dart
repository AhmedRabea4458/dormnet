import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/services/wifi_traffic_service.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_local_datasource.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_native_datasource.dart';
import 'package:dormnet_mini/features/networks/data/repositories/networks_repository.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_local_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';

/// Hand-written historical schemas.
///
/// These must stay frozen: they describe what real installs already have on
/// disk, so they are the input of the migration under test.
const String v1NetworksTable = '''
CREATE TABLE "networks" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "name" TEXT NOT NULL UNIQUE COLLATE NOCASE,
  "created_at" INTEGER NOT NULL DEFAULT (strftime('%s'))
);''';

const String v2SessionsTable = '''
CREATE TABLE "sessions" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "network_id" INTEGER NULL REFERENCES networks (id) ON DELETE SET NULL,
  "start_time" INTEGER NOT NULL,
  "end_time" INTEGER NOT NULL,
  "duration_seconds" INTEGER NOT NULL,
  "download_bytes" INTEGER NOT NULL,
  "upload_bytes" INTEGER NOT NULL,
  "total_bytes" INTEGER NOT NULL
);''';

const String v3SessionsTable = '''
CREATE TABLE "sessions" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "network_id" INTEGER NULL REFERENCES networks (id) ON DELETE SET NULL,
  "start_time" INTEGER NOT NULL,
  "end_time" INTEGER NOT NULL,
  "duration_seconds" INTEGER NOT NULL,
  "download_bytes" INTEGER NOT NULL,
  "upload_bytes" INTEGER NOT NULL,
  "total_bytes" INTEGER NOT NULL,
  "source_uuid" TEXT NULL UNIQUE
);''';

const String v4SessionsTable = '''
CREATE TABLE "sessions" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "network_id" INTEGER NULL REFERENCES networks (id) ON DELETE SET NULL,
  "start_time" INTEGER NOT NULL,
  "end_time" INTEGER NOT NULL,
  "duration_seconds" INTEGER NOT NULL,
  "download_bytes" INTEGER NOT NULL,
  "upload_bytes" INTEGER NOT NULL,
  "total_bytes" INTEGER NOT NULL,
  "source_uuid" TEXT NULL UNIQUE,
  "connection_period_id" TEXT NULL
);''';

const String v5SessionsTable = '''
CREATE TABLE "sessions" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "network_id" INTEGER NULL REFERENCES networks (id) ON DELETE SET NULL,
  "start_time" INTEGER NOT NULL,
  "end_time" INTEGER NOT NULL,
  "duration_seconds" INTEGER NOT NULL,
  "download_bytes" INTEGER NOT NULL,
  "upload_bytes" INTEGER NOT NULL,
  "total_bytes" INTEGER NOT NULL,
  "source_uuid" TEXT NULL UNIQUE,
  "connection_period_id" TEXT NULL,
  "record_type" TEXT NOT NULL DEFAULT 'measured',
  "notes" TEXT NULL,
  "has_exact_timestamps" INTEGER NOT NULL DEFAULT 1
);''';

const String v6DailyAlertSettingsTable = '''
CREATE TABLE "daily_alert_settings" (
  "id" INTEGER NOT NULL PRIMARY KEY,
  "alerts_enabled" INTEGER NOT NULL DEFAULT 0 CHECK ("alerts_enabled" IN (0, 1)),
  "daily_limit_bytes" INTEGER NULL,
  "thresholds_json" TEXT NOT NULL DEFAULT '[50,80,100]'
);''';

const String v4ReassignmentOpsTable = '''
CREATE TABLE "reassignment_ops" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "created_at" INTEGER NOT NULL DEFAULT (strftime('%s')),
  "target_network_id" INTEGER NULL REFERENCES networks (id) ON DELETE SET NULL,
  "undone_at" INTEGER NULL
);''';

const String v4ReassignmentItemsTable = '''
CREATE TABLE "reassignment_items" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "operation_id" INTEGER NOT NULL REFERENCES reassignment_ops (id) ON DELETE CASCADE,
  "session_id" INTEGER NOT NULL REFERENCES sessions (id) ON DELETE CASCADE,
  "previous_network_id" INTEGER NULL,
  "new_network_id" INTEGER NULL
);''';

void main() {
  late Directory tempDir;

  setUpAll(() {
    // Several AppDatabase instances point at different files in this suite.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('dormnet_migration_');
  });

  tearDown(() {
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  /// Builds a database file with [statements] applied and `user_version` set to
  /// [version], then opens [AppDatabase] on it so the real migration runs.
  AppDatabase openExisting(int version, List<String> statements) {
    final file = File('${tempDir.path}/dormnet_mini.sqlite');
    return AppDatabase(
      NativeDatabase(
        file,
        setup: (raw) {
          for (final statement in statements) {
            raw.execute(statement);
          }
          raw.execute('PRAGMA user_version = $version;');
        },
      ),
    );
  }

  Future<int> userVersion(AppDatabase db) async {
    final row =
        await db.customSelect('PRAGMA user_version;').getSingle();
    return row.read<int>('user_version');
  }

  Future<List<String>> sessionColumns(AppDatabase db) async {
    final rows = await db.customSelect('PRAGMA table_info(sessions);').get();
    return rows.map((row) => row.read<String>('name')).toList();
  }

  Future<Set<String>> tableNames(AppDatabase db) async {
    final rows = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table';")
        .get();
    return rows.map((row) => row.read<String>('name')).toSet();
  }

  group('Database migration v2 -> v3', () {
    test('recreates the sessions table and keeps every existing row', () async {
      final db = openExisting(2, [
        v1NetworksTable,
        v2SessionsTable,
        "INSERT INTO networks (id, name, created_at) VALUES (1, 'DormNet', 1700000000);",
        "INSERT INTO networks (id, name, created_at) VALUES (2, 'Cafe', 1700000001);",
        '''
INSERT INTO sessions
  (id, network_id, start_time, end_time, duration_seconds, download_bytes, upload_bytes, total_bytes)
VALUES
  (10, 1, 1700000000, 1700000060, 60, 1000, 500, 1500),
  (11, NULL, 1700000100, 1700000160, 60, 2000, 100, 2100),
  (12, 2, 1700000200, 1700000260, 60, 3000, 300, 3300);''',
      ]);
      addTearDown(db.close);

      final sessionsRepo = SessionsRepository(
        localDataSource: SessionsLocalDataSource(db),
      );
      final networksRepo = NetworksRepository(
        NetworksLocalDataSource(db),
        NetworksNativeDataSource(WifiTrafficService()),
      );

      // The migration must actually have run and completed.
      expect(await userVersion(db), 7);
      expect(await sessionColumns(db), contains('source_uuid'));
      expect(await sessionColumns(db), contains('connection_period_id'));
      expect(await sessionColumns(db), contains('record_type'));

      // No leftovers from drift's table-recreation procedure.
      final leftovers = await db
          .customSelect(
            "SELECT name FROM sqlite_master WHERE name LIKE 'tmp_%';",
          )
          .get();
      expect(leftovers, isEmpty);

      // Networks survived untouched.
      final networks = await networksRepo.getAllNetworks();
      expect(networks.map((n) => n.name), unorderedEquals(['DormNet', 'Cafe']));

      // Sessions survived, with all columns intact.
      final sessions = await sessionsRepo.getAllSessions();
      expect(sessions.length, 3);
      final byId = {for (final s in sessions) s.id: s};
      expect(byId[10]!.networkId, 1);
      expect(byId[10]!.downloadBytes, 1000);
      expect(byId[10]!.uploadBytes, 500);
      expect(byId[10]!.totalBytes, 1500);
      expect(byId[11]!.networkId, isNull);
      expect(byId[12]!.networkId, 2);

      // The new column exists and is empty for historical rows.
      final rawSessions = await db.select(db.sessions).get();
      expect(rawSessions.every((s) => s.sourceUuid == null), isTrue);

      // AUTOINCREMENT continues after the highest migrated id (10-12).
      final next = await sessionsRepo.saveSession(
        networkId: null,
        startTime: DateTime.now(),
        endTime: DateTime.now(),
        durationSeconds: 1,
        downloadBytes: 1,
        uploadBytes: 1,
      );
      expect(next.id, 13);
    });

    test('adds a UNIQUE constraint on source_uuid', () async {
      final db = openExisting(2, [
        v1NetworksTable,
        v2SessionsTable,
        "INSERT INTO networks (id, name, created_at) VALUES (1, 'DormNet', 1700000000);",
        '''
INSERT INTO sessions
  (id, network_id, start_time, end_time, duration_seconds, download_bytes, upload_bytes, total_bytes)
VALUES
  (1, 1, 1700000000, 1700000060, 60, 1, 1, 2),
  (2, 1, 1700000100, 1700000160, 60, 1, 1, 2);''',
      ]);
      addTearDown(db.close);

      // Several NULLs are fine (historical rows were just migrated that way).
      final sessionsRepo = SessionsRepository(
        localDataSource: SessionsLocalDataSource(db),
      );
      expect((await sessionsRepo.getAllSessions()).length, 2);

      // But a duplicate non-null UUID must be rejected by the database itself.
      await db.into(db.sessions).insert(
            SessionsCompanion.insert(
              startTime: DateTime.now(),
              endTime: DateTime.now(),
              durationSeconds: 1,
              downloadBytes: 1,
              uploadBytes: 1,
              totalBytes: 2,
              sourceUuid: const Value('uuid-1'),
            ),
          );

      await expectLater(
        db.into(db.sessions).insert(
              SessionsCompanion.insert(
                startTime: DateTime.now(),
                endTime: DateTime.now(),
                durationSeconds: 1,
                downloadBytes: 1,
                uploadBytes: 1,
                totalBytes: 2,
                sourceUuid: const Value('uuid-1'),
              ),
            ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('keeps the ON DELETE SET NULL foreign key working', () async {
      final db = openExisting(2, [
        v1NetworksTable,
        v2SessionsTable,
        "INSERT INTO networks (id, name, created_at) VALUES (1, 'DormNet', 1700000000);",
        '''
INSERT INTO sessions
  (id, network_id, start_time, end_time, duration_seconds, download_bytes, upload_bytes, total_bytes)
VALUES (1, 1, 1700000000, 1700000060, 60, 100, 50, 150);''',
      ]);
      addTearDown(db.close);

      final networksRepo = NetworksRepository(
        NetworksLocalDataSource(db),
        NetworksNativeDataSource(WifiTrafficService()),
      );
      final sessionsRepo = SessionsRepository(
        localDataSource: SessionsLocalDataSource(db),
      );

      // Foreign keys are enabled after open (beforeOpen).
      final fk = await db.customSelect('PRAGMA foreign_keys;').getSingle();
      expect(fk.read<int>('foreign_keys'), 1);

      final network = (await networksRepo.getAllNetworks()).single;
      await (db.delete(db.networks)..where((t) => t.id.equals(network.id)))
          .go();

      final session = (await sessionsRepo.getAllSessions()).single;
      expect(session.networkId, isNull);
      expect(session.totalBytes, 150);
    });

    test('re-opening an upgraded database does not migrate again', () async {
      final file = File('${tempDir.path}/dormnet_mini.sqlite');

      final first = AppDatabase(
        NativeDatabase(
          file,
          setup: (raw) {
            raw.execute(v1NetworksTable);
            raw.execute(v2SessionsTable);
            raw.execute(
              "INSERT INTO networks (id, name, created_at) VALUES (1, 'DormNet', 1700000000);",
            );
            raw.execute(
              'PRAGMA user_version = 2;',
            );
          },
        ),
      );

      await first.customSelect('SELECT 1;').get();
      expect(await userVersion(first), 7);
      await first.close();

      final second = AppDatabase(NativeDatabase(file));
      addTearDown(second.close);

      expect(await userVersion(second), 7);
      final networksRepo = NetworksRepository(
        NetworksLocalDataSource(second),
        NetworksNativeDataSource(WifiTrafficService()),
      );
      expect((await networksRepo.getAllNetworks()).single.name, 'DormNet');
      expect(await sessionColumns(second), contains('source_uuid'));
    });
  });

  group('Database migration v1 -> v3', () {
    test('creates the sessions table with source_uuid and keeps networks',
        () async {
      final db = openExisting(1, [
        v1NetworksTable,
        "INSERT INTO networks (id, name, created_at) VALUES (1, 'DormNet', 1700000000);",
      ]);
      addTearDown(db.close);

      final networksRepo = NetworksRepository(
        NetworksLocalDataSource(db),
        NetworksNativeDataSource(WifiTrafficService()),
      );
      final sessionsRepo = SessionsRepository(
        localDataSource: SessionsLocalDataSource(db),
      );

      expect(await userVersion(db), 7);
      expect(await sessionColumns(db), contains('source_uuid'));
      expect(await sessionColumns(db), contains('connection_period_id'));
      expect(await sessionColumns(db), contains('record_type'));

      final networks = await networksRepo.getAllNetworks();
      expect(networks.length, 1);
      expect(networks.single.name, 'DormNet');

      final saved = await sessionsRepo.saveSession(
        networkId: networks.single.id,
        startTime: DateTime.now().subtract(const Duration(minutes: 1)),
        endTime: DateTime.now(),
        durationSeconds: 60,
        downloadBytes: 10,
        uploadBytes: 20,
      );
      expect(saved.id, isPositive);
      expect(saved.totalBytes, 30);

      // The v3-only column must already accept values.
      await db.into(db.sessions).insert(
            SessionsCompanion.insert(
              startTime: DateTime.now(),
              endTime: DateTime.now(),
              durationSeconds: 1,
              downloadBytes: 1,
              uploadBytes: 1,
              totalBytes: 2,
              sourceUuid: const Value('uuid-v1'),
            ),
          );
      expect(
        (await db.select(db.sessions).get())
            .where((s) => s.sourceUuid == 'uuid-v1'),
        hasLength(1),
      );
      expect(
        await tableNames(db),
        containsAll(['networks', 'sessions', 'reassignment_ops', 'reassignment_items']),
      );
    });
  });

  group('REL-03: Reassignment audit tables & all upgrade paths to v5', () {
    test('fresh database creates all required tables and foreign keys', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      expect(await userVersion(db), 7);
      expect(
        await tableNames(db),
        containsAll(['networks', 'sessions', 'reassignment_ops', 'reassignment_items']),
      );
      final fk = await db.customSelect('PRAGMA foreign_keys;').getSingle();
      expect(fk.read<int>('foreign_keys'), 1);
    });

    test('v2 -> v5 creates reassignment audit tables and supports inserts', () async {
      final db = openExisting(2, [
        v1NetworksTable,
        v2SessionsTable,
        "INSERT INTO networks (id, name, created_at) VALUES (1, 'DormNet', 1700000000);",
        '''
INSERT INTO sessions
  (id, network_id, start_time, end_time, duration_seconds, download_bytes, upload_bytes, total_bytes)
VALUES (1, NULL, 1700000000, 1700000060, 60, 100, 50, 150);''',
      ]);
      addTearDown(db.close);

      expect(await userVersion(db), 7);
      expect(
        await tableNames(db),
        containsAll(['networks', 'sessions', 'reassignment_ops', 'reassignment_items']),
      );

      final opId = await db.into(db.reassignmentOps).insert(
            ReassignmentOpsCompanion.insert(targetNetworkId: const Value(1)),
          );
      await db.into(db.reassignmentItems).insert(
            ReassignmentItemsCompanion.insert(
              operationId: opId,
              sessionId: 1,
              previousNetworkId: const Value(null),
              newNetworkId: const Value(1),
            ),
          );
      expect((await db.select(db.reassignmentOps).get()), hasLength(1));
      expect((await db.select(db.reassignmentItems).get()), hasLength(1));
    });

    test('v3 -> v5 adds connection_period_id, v5 columns, and audit tables', () async {
      final db = openExisting(3, [
        v1NetworksTable,
        v3SessionsTable,
        "INSERT INTO networks (id, name, created_at) VALUES (1, 'DormNet', 1700000000);",
        '''
INSERT INTO sessions
  (id, network_id, start_time, end_time, duration_seconds, download_bytes, upload_bytes, total_bytes, source_uuid)
VALUES
  (1, 1, 1700000000, 1700000060, 60, 100, 50, 150, 'uuid-measured'),
  (2, NULL, 1700000100, 1700000160, 60, 200, 100, 300, 'uuid-gap_recovered');''',
      ]);
      addTearDown(db.close);

      expect(await userVersion(db), 7);
      expect(
        await tableNames(db),
        containsAll(['networks', 'sessions', 'reassignment_ops', 'reassignment_items']),
      );

      final cols = await sessionColumns(db);
      expect(cols, containsAll(['source_uuid', 'connection_period_id', 'record_type', 'notes', 'has_exact_timestamps']));

      final rows = await db.select(db.sessions).get();
      final byId = {for (final r in rows) r.id: r};
      expect(byId[1]!.recordType, 'measured');
      expect(byId[2]!.recordType, 'recovered');
    });

    test('v4 -> v5 preserves existing reassignment audit data and backfills recovered rows', () async {
      final db = openExisting(4, [
        v1NetworksTable,
        v4SessionsTable,
        v4ReassignmentOpsTable,
        v4ReassignmentItemsTable,
        "INSERT INTO networks (id, name, created_at) VALUES (1, 'DormNet', 1700000000);",
        '''
INSERT INTO sessions
  (id, network_id, start_time, end_time, duration_seconds, download_bytes, upload_bytes, total_bytes, source_uuid, connection_period_id)
VALUES
  (1, 1, 1700000000, 1700000060, 60, 500, 200, 700, 'uuid-a', 'period-1'),
  (2, NULL, 1700000100, 1700000160, 60, 300, 100, 400, 'uuid-a_recovered', NULL);''',
        "INSERT INTO reassignment_ops (id, created_at, target_network_id, undone_at) VALUES (10, 1700000200, 1, NULL);",
        "INSERT INTO reassignment_items (id, operation_id, session_id, previous_network_id, new_network_id) VALUES (20, 10, 1, NULL, 1);",
      ]);
      addTearDown(db.close);

      expect(await userVersion(db), 7);
      final ops = await db.select(db.reassignmentOps).get();
      final items = await db.select(db.reassignmentItems).get();
      expect(ops.single.id, 10);
      expect(ops.single.targetNetworkId, 1);
      expect(items.single.id, 20);
      expect(items.single.sessionId, 1);

      final rows = await db.select(db.sessions).get();
      final byId = {for (final r in rows) r.id: r};
      expect(byId[1]!.recordType, 'measured');
      expect(byId[1]!.connectionPeriodId, 'period-1');
      expect(byId[2]!.recordType, 'recovered');
    });

    test('v5 -> v6 creates daily_alert_settings and preserves all existing data', () async {
      final db = openExisting(5, [
        v1NetworksTable,
        v5SessionsTable,
        v4ReassignmentOpsTable,
        v4ReassignmentItemsTable,
        "INSERT INTO networks (id, name, created_at) VALUES (1, 'DormNet', 1700000000);",
        '''
INSERT INTO sessions
  (id, network_id, start_time, end_time, duration_seconds, download_bytes, upload_bytes, total_bytes, source_uuid, connection_period_id, record_type, notes, has_exact_timestamps)
VALUES
  (1, 1, 1700000000, 1700000060, 60, 500, 200, 700, 'uuid-a', 'period-1', 'measured', NULL, 1);''',
      ]);
      addTearDown(db.close);

      expect(await userVersion(db), 7);
      expect(
        await tableNames(db),
        containsAll([
          'networks',
          'sessions',
          'reassignment_ops',
          'reassignment_items',
          'daily_alert_settings',
        ]),
      );
      expect((await db.select(db.networks).get()).single.name, 'DormNet');
      expect((await db.select(db.sessions).get()).single.totalBytes, 700);
    });

    test('v6 -> v7 creates daily_alert_deliveries and preserves all existing data', () async {
      final db = openExisting(6, [
        v1NetworksTable,
        v5SessionsTable,
        v4ReassignmentOpsTable,
        v4ReassignmentItemsTable,
        v6DailyAlertSettingsTable,
        "INSERT INTO networks (id, name, created_at) VALUES (1, 'DormNet', 1700000000);",
        "INSERT INTO daily_alert_settings (id, alerts_enabled, daily_limit_bytes, thresholds_json) VALUES (1, 1, 1073741824, '[50,80,100]');",
      ]);
      addTearDown(db.close);

      expect(await userVersion(db), 7);
      expect(
        await tableNames(db),
        containsAll([
          'networks',
          'sessions',
          'reassignment_ops',
          'reassignment_items',
          'daily_alert_settings',
          'daily_alert_deliveries',
        ]),
      );
      final settings = (await db.select(db.dailyAlertSettings).get()).single;
      expect(settings.alertsEnabled, isTrue);
      expect(settings.dailyLimitBytes, 1073741824);
    });
  });
}
