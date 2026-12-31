// test/manual_entry_test.dart
//
// MAN-04: Manual Historical Usage Entry — unit tests.
//
// Tests are grouped logically:
//   - Create:  valid creation cases
//   - Validation: rejection of invalid inputs
//   - Date-only: anchor and hasExactTimestamps semantics
//   - Edit: updateManualEntry happy path and guards
//   - Delete: deleteManualEntry happy path and guards
//   - Analytics: manual records contribute to totals and breakdown
//   - Migration: DB v4→v5 backfill of recordType

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_local_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';
import 'package:dormnet_mini/features/analytics/data/repositories/analytics_repository_impl.dart';

// ── Helpers ───────────────────────────────────────────────────────────────────

AppDatabase _makeDb() => AppDatabase(NativeDatabase.memory());

SessionsRepository _makeRepo(AppDatabase db) {
  return SessionsRepository(localDataSource: SessionsLocalDataSource(db));
}

AnalyticsRepositoryImpl _makeAnalytics(AppDatabase db) {
  return AnalyticsRepositoryImpl(
    dataSource: AnalyticsLocalDataSource(db),
  );
}

final _today = DateTime(2026, 11, 20);
final _start = DateTime(2026, 11, 20, 10, 0);
final _end = DateTime(2026, 11, 20, 11, 0);

// ── Test suite ────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late SessionsRepository repo;

  setUp(() {
    db = _makeDb();
    repo = _makeRepo(db);
  });

  tearDown(() async => db.close());

  // ── Create ───────────────────────────────────────────────────────────────

  group('Create manual entry', () {
    test('creates a record with recordType=manual', () async {
      final s = await repo.createManualEntry(
        date: _today,
        downloadBytes: 10 * 1024 * 1024,
        uploadBytes: 2 * 1024 * 1024,
      );

      expect(s.recordType, equals('manual'));
      expect(s.downloadBytes, equals(10 * 1024 * 1024));
      expect(s.uploadBytes, equals(2 * 1024 * 1024));
      expect(s.totalBytes, equals(12 * 1024 * 1024));
    });

    test('assigns network ID when network exists', () async {
      final netId = await db.into(db.networks).insert(
            NetworksCompanion.insert(name: 'Dorm WiFi'),
          );
      final s = await repo.createManualEntry(
        date: _today,
        downloadBytes: 5 * 1024 * 1024,
        uploadBytes: 1 * 1024 * 1024,
        networkId: netId,
      );

      expect(s.networkId, equals(netId));
    });

    test('falls back to unassigned when networkId does not exist', () async {
      final s = await repo.createManualEntry(
        date: _today,
        downloadBytes: 5 * 1024 * 1024,
        uploadBytes: 1 * 1024 * 1024,
        networkId: 9999, // non-existent
      );

      expect(s.networkId, isNull);
    });

    test('stores trimmed notes', () async {
      final s = await repo.createManualEntry(
        date: _today,
        downloadBytes: 1024 * 1024,
        uploadBytes: 0,
        notes: '  morning usage  ',
      );

      expect(s.notes, equals('morning usage'));
    });

    test('stores null notes when empty string passed', () async {
      final s = await repo.createManualEntry(
        date: _today,
        downloadBytes: 1024 * 1024,
        uploadBytes: 0,
        notes: '   ',
      );

      expect(s.notes, isNull);
    });

    test('with exact times sets hasExactTimestamps=true', () async {
      final s = await repo.createManualEntry(
        date: _today,
        startTime: _start,
        endTime: _end,
        downloadBytes: 1024 * 1024,
        uploadBytes: 512 * 1024,
      );

      expect(s.hasExactTimestamps, isTrue);
      expect(s.startTime, equals(_start));
      expect(s.endTime, equals(_end));
      expect(s.durationSeconds, equals(3600));
    });

    test('upload-only entry is accepted', () async {
      final s = await repo.createManualEntry(
        date: _today,
        downloadBytes: 0,
        uploadBytes: 5 * 1024 * 1024,
      );
      expect(s.uploadBytes, equals(5 * 1024 * 1024));
      expect(s.downloadBytes, equals(0));
    });
  });

  // ── Validation ───────────────────────────────────────────────────────────

  group('Validation — creation rejects', () {
    test('negative download', () async {
      expect(
        () => repo.createManualEntry(
          date: _today,
          downloadBytes: -1,
          uploadBytes: 1024,
        ),
        throwsA(isA<SessionValidationException>()),
      );
    });

    test('negative upload', () async {
      expect(
        () => repo.createManualEntry(
          date: _today,
          downloadBytes: 1024,
          uploadBytes: -1,
        ),
        throwsA(isA<SessionValidationException>()),
      );
    });

    test('zero download AND zero upload', () async {
      expect(
        () => repo.createManualEntry(
          date: _today,
          downloadBytes: 0,
          uploadBytes: 0,
        ),
        throwsA(isA<SessionValidationException>()),
      );
    });

    test('only startTime provided (endTime missing)', () async {
      expect(
        () => repo.createManualEntry(
          date: _today,
          startTime: _start,
          // endTime omitted
          downloadBytes: 1024 * 1024,
          uploadBytes: 0,
        ),
        throwsA(isA<SessionValidationException>()),
      );
    });

    test('only endTime provided (startTime missing)', () async {
      expect(
        () => repo.createManualEntry(
          date: _today,
          // startTime omitted
          endTime: _end,
          downloadBytes: 1024 * 1024,
          uploadBytes: 0,
        ),
        throwsA(isA<SessionValidationException>()),
      );
    });

    test('end time equal to start time (not after)', () async {
      expect(
        () => repo.createManualEntry(
          date: _today,
          startTime: _start,
          endTime: _start, // same instant
          downloadBytes: 1024 * 1024,
          uploadBytes: 0,
        ),
        throwsA(isA<SessionValidationException>()),
      );
    });

    test('end time before start time', () async {
      expect(
        () => repo.createManualEntry(
          date: _today,
          startTime: _end,
          endTime: _start, // reversed
          downloadBytes: 1024 * 1024,
          uploadBytes: 0,
        ),
        throwsA(isA<SessionValidationException>()),
      );
    });
  });

  // ── Date-only entries ─────────────────────────────────────────────────────

  group('Date-only entry', () {
    test('uses noon anchor and sets hasExactTimestamps=false', () async {
      final date = DateTime(2026, 11, 15);
      final s = await repo.createManualEntry(
        date: date,
        downloadBytes: 20 * 1024 * 1024,
        uploadBytes: 5 * 1024 * 1024,
        // no startTime / endTime
      );

      expect(s.hasExactTimestamps, isFalse);
      expect(s.durationSeconds, equals(0));

      // Anchor = noon of given local date
      final expectedAnchor = DateTime(2026, 11, 15, 12, 0);
      expect(s.startTime, equals(expectedAnchor));
      expect(s.endTime, equals(expectedAnchor));
    });

    test('totalBytes is correctly computed for date-only entry', () async {
      final s = await repo.createManualEntry(
        date: _today,
        downloadBytes: 100 * 1024 * 1024,
        uploadBytes: 20 * 1024 * 1024,
      );
      expect(s.totalBytes, equals(120 * 1024 * 1024));
    });
  });

  // ── Edit ─────────────────────────────────────────────────────────────────

  group('Edit manual entry', () {
    test('updates bytes, notes, and timestamps', () async {
      final created = await repo.createManualEntry(
        date: _today,
        downloadBytes: 10 * 1024 * 1024,
        uploadBytes: 2 * 1024 * 1024,
        notes: 'old note',
      );

      final updated = await repo.updateManualEntry(
        id: created.id,
        date: _today,
        startTime: _start,
        endTime: _end,
        downloadBytes: 50 * 1024 * 1024,
        uploadBytes: 10 * 1024 * 1024,
        notes: 'new note',
      );

      expect(updated.downloadBytes, equals(50 * 1024 * 1024));
      expect(updated.uploadBytes, equals(10 * 1024 * 1024));
      expect(updated.totalBytes, equals(60 * 1024 * 1024));
      expect(updated.notes, equals('new note'));
      expect(updated.hasExactTimestamps, isTrue);
      expect(updated.durationSeconds, equals(3600));
    });

    test('rejects editing a measured record', () async {
      final s = await repo.saveSession(
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 1024 * 1024,
        uploadBytes: 512 * 1024,
      );

      expect(
        () => repo.updateManualEntry(
          id: s.id,
          date: _today,
          downloadBytes: 1024,
          uploadBytes: 0,
        ),
        throwsA(isA<SessionValidationException>()),
      );
    });

    test('rejects editing a recovered record', () async {
      await repo.importPendingSession(
        sourceUuid: 'sess-abc_recovered',
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 1024 * 1024,
        uploadBytes: 512 * 1024,
      );

      final recovered = (await repo.getAllSessions()).first;
      expect(recovered.recordType, equals('recovered'));

      expect(
        () => repo.updateManualEntry(
          id: recovered.id,
          date: _today,
          downloadBytes: 1024,
          uploadBytes: 0,
        ),
        throwsA(isA<SessionValidationException>()),
      );
    });

    test('rejects editing non-existent record', () async {
      expect(
        () => repo.updateManualEntry(
          id: 9999,
          date: _today,
          downloadBytes: 1024 * 1024,
          uploadBytes: 0,
        ),
        throwsA(isA<SessionRepositoryException>()),
      );
    });
  });

  // ── Delete ───────────────────────────────────────────────────────────────

  group('Delete manual entry', () {
    test('deletes a manual record', () async {
      final s = await repo.createManualEntry(
        date: _today,
        downloadBytes: 5 * 1024 * 1024,
        uploadBytes: 1 * 1024 * 1024,
      );

      await repo.deleteManualEntry(s.id);
      final found = await repo.getSessionById(s.id);
      expect(found, isNull);
    });

    test('rejects deleting a measured record', () async {
      final s = await repo.saveSession(
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 1024 * 1024,
        uploadBytes: 512 * 1024,
      );

      expect(
        () => repo.deleteManualEntry(s.id),
        throwsA(isA<SessionValidationException>()),
      );
    });

    test('rejects deleting a recovered record', () async {
      await repo.importPendingSession(
        sourceUuid: 'sess-xyz_recovered',
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 1024 * 1024,
        uploadBytes: 512 * 1024,
      );
      final recovered = (await repo.getAllSessions()).first;

      expect(
        () => repo.deleteManualEntry(recovered.id),
        throwsA(isA<SessionValidationException>()),
      );
    });

    test('silently ignores deleting a non-existent record', () async {
      // deleteManualEntry returns without throwing when id is not found
      await expectLater(repo.deleteManualEntry(99999), completes);
    });
  });

  // ── Analytics ────────────────────────────────────────────────────────────

  group('Analytics aggregation', () {
    test('manual bytes appear in daily totals', () async {
      final analytics = _makeAnalytics(db);

      await repo.createManualEntry(
        date: _today,
        downloadBytes: 100 * 1024 * 1024,
        uploadBytes: 20 * 1024 * 1024,
      );

      final overview = await analytics.getUsageOverview();
      expect(overview.totalBytes, equals(120 * 1024 * 1024));
      expect(overview.downloadBytes, equals(100 * 1024 * 1024));
    });

    test('UsageAnalysisData breakdown splits measured/recovered/manual', () async {
      final analytics = _makeAnalytics(db);

      // measured
      await repo.saveSession(
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 50 * 1024 * 1024,
        uploadBytes: 10 * 1024 * 1024,
      );

      // recovered
      await repo.importPendingSession(
        sourceUuid: 'sess-recover_recovered',
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 30 * 1024 * 1024,
        uploadBytes: 5 * 1024 * 1024,
      );

      // manual
      await repo.createManualEntry(
        date: _today,
        downloadBytes: 20 * 1024 * 1024,
        uploadBytes: 2 * 1024 * 1024,
      );

      final data = await analytics.getUsageAnalysis();

      expect(data.measuredBytes, equals(60 * 1024 * 1024));
      expect(data.recoveredBytes, equals(35 * 1024 * 1024));
      expect(data.manualBytes, equals(22 * 1024 * 1024));
      expect(data.totalBytes,
          equals(data.measuredBytes + data.recoveredBytes + data.manualBytes));
      expect(data.hasBreakdown, isTrue);
    });

    test('hasBreakdown is false when only measured records exist', () async {
      final analytics = _makeAnalytics(db);

      await repo.saveSession(
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 10 * 1024 * 1024,
        uploadBytes: 2 * 1024 * 1024,
      );

      final data = await analytics.getUsageAnalysis();
      expect(data.hasBreakdown, isFalse);
      expect(data.recoveredBytes, equals(0));
      expect(data.manualBytes, equals(0));
    });

    test('combined totals have no double-counting', () async {
      final analytics = _makeAnalytics(db);

      await repo.createManualEntry(
        date: _today,
        downloadBytes: 7 * 1024 * 1024,
        uploadBytes: 3 * 1024 * 1024,
      );
      await repo.saveSession(
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 5 * 1024 * 1024,
        uploadBytes: 1 * 1024 * 1024,
      );

      final data = await analytics.getUsageAnalysis();
      expect(data.sessionCount, equals(2));
      expect(data.totalBytes, equals(16 * 1024 * 1024));
      expect(
        data.measuredBytes + data.recoveredBytes + data.manualBytes,
        equals(data.totalBytes),
      );
    });
  });

  // ── DB Migration: recordType defaults ────────────────────────────────────

  group('DB v5 schema defaults', () {
    test('saveSession produces recordType=measured by default', () async {
      final s = await repo.saveSession(
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 1024 * 1024,
        uploadBytes: 512 * 1024,
      );
      expect(s.recordType, equals('measured'));
      expect(s.hasExactTimestamps, isTrue);
    });

    test('importPendingSession with _recovered uuid produces recordType=recovered', () async {
      await repo.importPendingSession(
        sourceUuid: 'abc123_recovered',
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 2 * 1024 * 1024,
        uploadBytes: 1 * 1024 * 1024,
      );
      final s = await repo.getSessionBySourceUuid('abc123_recovered');
      expect(s, isNotNull);
      expect(s!.recordType, equals('recovered'));
    });

    test('importPendingSession without _recovered suffix produces recordType=measured', () async {
      await repo.importPendingSession(
        sourceUuid: 'abc123',
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 2 * 1024 * 1024,
        uploadBytes: 1 * 1024 * 1024,
      );
      final s = await repo.getSessionBySourceUuid('abc123');
      expect(s, isNotNull);
      expect(s!.recordType, equals('measured'));
    });

    test('createManualEntry produces hasExactTimestamps=false for date-only', () async {
      final s = await repo.createManualEntry(
        date: _today,
        downloadBytes: 1 * 1024 * 1024,
        uploadBytes: 0,
      );
      expect(s.hasExactTimestamps, isFalse);
      expect(s.recordType, equals('manual'));
    });
  });

  // ── SessionWithNetwork entity helpers ────────────────────────────────────

  group('SessionWithNetwork entity', () {
    test('isManual true for manual recordType', () async {
      final s = await repo.createManualEntry(
        date: _today,
        downloadBytes: 1 * 1024 * 1024,
        uploadBytes: 0,
      );
      final rows = await repo.getSessionsWithNetworks();
      final item = rows.firstWhere((r) => r.session.id == s.id);
      expect(item.isManual, isTrue);
      expect(item.isRecovered, isFalse);
      expect(item.isMeasured, isFalse);
    });

    test('isRecovered true for recovered recordType', () async {
      await repo.importPendingSession(
        sourceUuid: 'sess-yyy_recovered',
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 1024 * 1024,
        uploadBytes: 512 * 1024,
      );
      final rows = await repo.getSessionsWithNetworks();
      final item = rows.first;
      expect(item.isRecovered, isTrue);
      expect(item.isManual, isFalse);
      expect(item.isMeasured, isFalse);
    });

    test('networkName for unassigned manual is "Unassigned (Manual)"', () async {
      final s = await repo.createManualEntry(
        date: _today,
        downloadBytes: 1 * 1024 * 1024,
        uploadBytes: 0,
      );
      final rows = await repo.getSessionsWithNetworks();
      final item = rows.firstWhere((r) => r.session.id == s.id);
      expect(item.networkName, equals('Unassigned (Manual)'));
    });

    test('networkName for unassigned recovered is "Unassigned (Recovered)"', () async {
      await repo.importPendingSession(
        sourceUuid: 'sess-zzz_recovered',
        networkId: null,
        startTime: _start,
        endTime: _end,
        durationSeconds: 3600,
        downloadBytes: 1024 * 1024,
        uploadBytes: 512 * 1024,
      );
      final rows = await repo.getSessionsWithNetworks();
      final item = rows.first;
      expect(item.networkName, equals('Unassigned (Recovered)'));
    });
  });
}
