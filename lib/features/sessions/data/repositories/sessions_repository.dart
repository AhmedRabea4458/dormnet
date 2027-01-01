import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/utils/app_error_code.dart';
import '../../domain/entities/session_with_network.dart';
import '../datasources/sessions_local_datasource.dart';
import '../datasources/sessions_native_datasource.dart';

export '../../domain/entities/session_with_network.dart';

class SessionValidationException implements Exception {
  final String message;
  final AppErrorCode? code;
  const SessionValidationException(this.message, {this.code});

  @override
  String toString() => message;
}

class SessionRepositoryException implements Exception {
  final String message;
  final AppErrorCode? code;
  const SessionRepositoryException(this.message, {this.code});

  @override
  String toString() => message;
}

class SessionsRepository {
  final SessionsLocalDataSource _localDataSource;
  final SessionsNativeDataSource _nativeDataSource;

  SessionsRepository({
    SessionsLocalDataSource? localDataSource,
    SessionsNativeDataSource? nativeDataSource,
  })  : _localDataSource = localDataSource ?? SessionsLocalDataSource(),
        _nativeDataSource = nativeDataSource ?? SessionsNativeDataSource();

  /// Save a completed session.
  ///
  /// Validates input values before insertion.
  Future<Session> saveSession({
    required int? networkId,
    required DateTime startTime,
    required DateTime endTime,
    required int durationSeconds,
    required int downloadBytes,
    required int uploadBytes,
    int? totalBytes,
  }) async {
    if (endTime.isBefore(startTime)) {
      throw const SessionValidationException(
        'Session endTime cannot be before startTime.',
        code: AppErrorCode.sessionEndBeforeStart,
      );
    }
    if (durationSeconds < 0) {
      throw const SessionValidationException(
        'Session durationSeconds cannot be negative.',
        code: AppErrorCode.sessionNegativeDuration,
      );
    }
    if (downloadBytes < 0) {
      throw const SessionValidationException(
        'Session downloadBytes cannot be negative.',
        code: AppErrorCode.sessionNegativeDownload,
      );
    }
    if (uploadBytes < 0) {
      throw const SessionValidationException(
        'Session uploadBytes cannot be negative.',
        code: AppErrorCode.sessionNegativeUpload,
      );
    }

    final calculatedTotal = totalBytes ?? (downloadBytes + uploadBytes);
    if (calculatedTotal < 0) {
      throw const SessionValidationException(
        'Session totalBytes cannot be negative.',
        code: AppErrorCode.sessionNegativeTotal,
      );
    }

    try {
      final companion = SessionsCompanion.insert(
        networkId: Value(networkId),
        startTime: startTime,
        endTime: endTime,
        durationSeconds: durationSeconds,
        downloadBytes: downloadBytes,
        uploadBytes: uploadBytes,
        totalBytes: calculatedTotal,
      );

      final id = await _localDataSource.insertSession(companion);
      final created = await _localDataSource.getSessionById(id);
      if (created == null) {
        throw const SessionRepositoryException(
          'Failed to retrieve saved session.',
          code: AppErrorCode.sessionRetrieveFailed,
        );
      }
      return created;
    } catch (e) {
      if (e is SessionValidationException || e is SessionRepositoryException) {
        rethrow;
      }
      throw SessionRepositoryException('Database error saving session: $e');
    }
  }

  /// Retrieve all sessions ordered by startTime descending (newest first).
  Future<List<Session>> getAllSessions() => _localDataSource.getAllSessions();

  /// Watch all sessions as a broadcast stream, newest first.
  Stream<List<Session>> watchAllSessions() => _localDataSource.watchAllSessions();

  /// Retrieve sessions joined with their networks, newest first, with optional filters.
  Future<List<SessionWithNetwork>> getSessionsWithNetworks({
    int? networkId,
    DateTime? startDate,
    DateTime? endDate,
    bool unassignedOnly = false,
  }) {
    return _localDataSource.getSessionsWithNetworks(
      networkId: networkId,
      startDate: startDate,
      endDate: endDate,
      unassignedOnly: unassignedOnly,
    );
  }

  /// Watch sessions joined with their networks, newest first, with optional filters.
  Stream<List<SessionWithNetwork>> watchSessionsWithNetworks({
    int? networkId,
    DateTime? startDate,
    DateTime? endDate,
    bool unassignedOnly = false,
  }) {
    return _localDataSource.watchSessionsWithNetworks(
      networkId: networkId,
      startDate: startDate,
      endDate: endDate,
      unassignedOnly: unassignedOnly,
    );
  }

  /// Retrieve sessions associated with a specific [networkId], newest first.
  Future<List<Session>> getSessionsByNetwork(int networkId) =>
      _localDataSource.getSessionsByNetwork(networkId);

  /// Watch sessions for a specific [networkId], newest first.
  Stream<List<Session>> watchSessionsByNetwork(int networkId) =>
      _localDataSource.watchSessionsByNetwork(networkId);

  /// Retrieve a single session by its primary key [id].
  Future<Session?> getSessionById(int id) => _localDataSource.getSessionById(id);

  /// Retrieve a single session by the native-generated [sourceUuid].
  Future<Session?> getSessionBySourceUuid(String sourceUuid) =>
      _localDataSource.getSessionBySourceUuid(sourceUuid);

  /// Import a session that was completed by the native background service.
  Future<Session?> importPendingSession({
    required String sourceUuid,
    required int? networkId,
    required DateTime startTime,
    required DateTime endTime,
    required int durationSeconds,
    required int downloadBytes,
    required int uploadBytes,
    String? connectionPeriodId,
  }) async {
    if (sourceUuid.isEmpty ||
        endTime.isBefore(startTime) ||
        durationSeconds < 0 ||
        downloadBytes < 0 ||
        uploadBytes < 0) {
      return null;
    }

    // Idempotency: never create a second row for the same native session.
    final existing = await _localDataSource.getSessionBySourceUuid(sourceUuid);
    if (existing != null) return null;

    final isRecovered = sourceUuid.endsWith('_recovered');

    // Recovered interruption intervals are never attributed to a saved network
    // or linked to a pre-interruption connection period. For measured sessions,
    // never lose traffic if a network profile was deleted meanwhile.
    var safeNetworkId = isRecovered ? null : networkId;
    if (safeNetworkId != null) {
      final network = await _localDataSource.getNetworkById(safeNetworkId);
      if (network == null) safeNetworkId = null;
    }
    final safePeriodId = isRecovered ? null : connectionPeriodId;

    final total = downloadBytes + uploadBytes;

    final companion = SessionsCompanion.insert(
      networkId: Value(safeNetworkId),
      startTime: startTime,
      endTime: endTime,
      durationSeconds: durationSeconds,
      downloadBytes: downloadBytes,
      uploadBytes: uploadBytes,
      totalBytes: total,
      sourceUuid: Value(sourceUuid),
      connectionPeriodId: Value(safePeriodId),
      recordType: Value(isRecovered ? 'recovered' : 'measured'),
      hasExactTimestamps: const Value(true),
    );

    final id = await _localDataSource.insertSession(companion);
    return _localDataSource.getSessionById(id);
  }

  /// Parses and imports a batch of raw native pending-session entries into Drift.
  Future<({int imported, List<String> processedUuids})> importPendingEntries(
    List<Map<String, dynamic>> entries,
  ) async {
    int imported = 0;
    final processedUuids = <String>[];

    for (final entry in entries) {
      final uuid = entry['uuid'] as String?;
      if (uuid == null || uuid.isEmpty) continue;

      final startMs = (entry['startTimeMs'] as num?)?.toInt();
      final endMs = (entry['endTimeMs'] as num?)?.toInt();
      final durationSeconds = (entry['durationSeconds'] as num?)?.toInt();
      final downloadBytes = (entry['downloadBytes'] as num?)?.toInt();
      final uploadBytes = (entry['uploadBytes'] as num?)?.toInt();
      final networkId = (entry['networkId'] as num?)?.toInt();
      final periodId = (entry['periodId'] as String?)?.trim();

      if (startMs == null ||
          endMs == null ||
          startMs <= 0 ||
          endMs < startMs ||
          durationSeconds == null ||
          durationSeconds < 0 ||
          downloadBytes == null ||
          downloadBytes < 0 ||
          uploadBytes == null ||
          uploadBytes < 0) {
        continue;
      }

      try {
        final session = await importPendingSession(
          sourceUuid: uuid,
          networkId: networkId,
          startTime: DateTime.fromMillisecondsSinceEpoch(startMs),
          endTime: DateTime.fromMillisecondsSinceEpoch(endMs),
          durationSeconds: durationSeconds,
          downloadBytes: downloadBytes,
          uploadBytes: uploadBytes,
          connectionPeriodId:
              (periodId == null || periodId.isEmpty) ? null : periodId,
        );
        if (session != null) imported++;
        processedUuids.add(uuid);
      } catch (_) {
        // Keep the entry in the queue; retried on next sync.
      }
    }

    return (imported: imported, processedUuids: processedUuids);
  }

  /// Synchronizes pending native sessions into local storage.
  Future<int> syncPendingSessions() async {
    final entries = await _nativeDataSource.getPendingSessions();
    if (entries.isEmpty) return 0;

    final result = await importPendingEntries(entries);
    if (result.processedUuids.isNotEmpty) {
      await _nativeDataSource.removePendingSessions(result.processedUuids);
    }

    return result.imported;
  }

  // ── Manual Historical Usage Entries (MAN-04) ─────────────────────────────

  /// Creates a manual historical usage entry.
  ///
  /// - [date]: The calendar date for the usage.
  /// - [startTime] and [endTime]: Optional timestamps. If provided, both must be supplied and end > start.
  ///   If null, a date anchor is used with [durationSeconds] = 0 and [hasExactTimestamps] = false.
  /// - [downloadBytes] and [uploadBytes]: Must be non-negative and at least one must be > 0.
  Future<Session> createManualEntry({
    required DateTime date,
    DateTime? startTime,
    DateTime? endTime,
    required int downloadBytes,
    required int uploadBytes,
    int? networkId,
    String? notes,
  }) async {
    if (downloadBytes < 0 || uploadBytes < 0) {
      throw const SessionValidationException(
        'Download and upload bytes cannot be negative.',
        code: AppErrorCode.sessionManualNegativeBytes,
      );
    }
    if (downloadBytes == 0 && uploadBytes == 0) {
      throw const SessionValidationException(
        'At least one of download or upload must be greater than zero.',
        code: AppErrorCode.sessionManualBothZero,
      );
    }

    final bool hasTimes = startTime != null || endTime != null;
    if (hasTimes && (startTime == null || endTime == null)) {
      throw const SessionValidationException(
        'Start time and end time must both be provided or both omitted.',
        code: AppErrorCode.sessionManualTimesBothOrNeither,
      );
    }
    if (hasTimes && !endTime!.isAfter(startTime!)) {
      throw const SessionValidationException(
        'End time must be after start time.',
        code: AppErrorCode.sessionManualEndAfterStart,
      );
    }

    // Date-only records use a consistent anchor: noon of the given local date, 0 duration
    final effectiveStart = hasTimes ? startTime! : DateTime(date.year, date.month, date.day, 12, 0);
    final effectiveEnd = hasTimes ? endTime! : effectiveStart;
    final durationSeconds = hasTimes ? effectiveEnd.difference(effectiveStart).inSeconds : 0;
    final totalBytes = downloadBytes + uploadBytes;

    var safeNetworkId = networkId;
    if (safeNetworkId != null) {
      final network = await _localDataSource.getNetworkById(safeNetworkId);
      if (network == null) safeNetworkId = null;
    }

    final companion = SessionsCompanion.insert(
      networkId: Value(safeNetworkId),
      startTime: effectiveStart,
      endTime: effectiveEnd,
      durationSeconds: durationSeconds,
      downloadBytes: downloadBytes,
      uploadBytes: uploadBytes,
      totalBytes: totalBytes,
      recordType: const Value('manual'),
      notes: Value(notes?.trim().isEmpty == true ? null : notes?.trim()),
      hasExactTimestamps: Value(hasTimes),
    );

    final id = await _localDataSource.insertSession(companion);
    final session = await _localDataSource.getSessionById(id);
    if (session == null) {
      throw const SessionRepositoryException(
        'Failed to retrieve newly created manual session.',
        code: AppErrorCode.sessionManualCreateRetrieveFailed,
      );
    }
    return session;
  }

  /// Updates an existing manual usage record.
  /// Rejects updating measured or recovered records.
  Future<Session> updateManualEntry({
    required int id,
    required DateTime date,
    DateTime? startTime,
    DateTime? endTime,
    required int downloadBytes,
    required int uploadBytes,
    int? networkId,
    String? notes,
  }) async {
    final existing = await _localDataSource.getSessionById(id);
    if (existing == null) {
      throw const SessionRepositoryException(
        'Session not found.',
        code: AppErrorCode.sessionManualNotFound,
      );
    }
    if (existing.recordType != 'manual') {
      throw const SessionValidationException(
        'Only manual records can be edited.',
        code: AppErrorCode.sessionManualOnlyEdit,
      );
    }

    if (downloadBytes < 0 || uploadBytes < 0) {
      throw const SessionValidationException(
        'Download and upload bytes cannot be negative.',
        code: AppErrorCode.sessionManualNegativeBytes,
      );
    }
    if (downloadBytes == 0 && uploadBytes == 0) {
      throw const SessionValidationException(
        'At least one of download or upload must be greater than zero.',
        code: AppErrorCode.sessionManualBothZero,
      );
    }

    final bool hasTimes = startTime != null || endTime != null;
    if (hasTimes && (startTime == null || endTime == null)) {
      throw const SessionValidationException(
        'Start time and end time must both be provided or both omitted.',
        code: AppErrorCode.sessionManualTimesBothOrNeither,
      );
    }
    if (hasTimes && !endTime!.isAfter(startTime!)) {
      throw const SessionValidationException(
        'End time must be after start time.',
        code: AppErrorCode.sessionManualEndAfterStart,
      );
    }

    final effectiveStart = hasTimes ? startTime! : DateTime(date.year, date.month, date.day, 12, 0);
    final effectiveEnd = hasTimes ? endTime! : effectiveStart;
    final durationSeconds = hasTimes ? effectiveEnd.difference(effectiveStart).inSeconds : 0;
    final totalBytes = downloadBytes + uploadBytes;

    var safeNetworkId = networkId;
    if (safeNetworkId != null) {
      final network = await _localDataSource.getNetworkById(safeNetworkId);
      if (network == null) safeNetworkId = null;
    }

    final companion = SessionsCompanion(
      id: Value(id),
      networkId: Value(safeNetworkId),
      startTime: Value(effectiveStart),
      endTime: Value(effectiveEnd),
      durationSeconds: Value(durationSeconds),
      downloadBytes: Value(downloadBytes),
      uploadBytes: Value(uploadBytes),
      totalBytes: Value(totalBytes),
      recordType: const Value('manual'),
      notes: Value(notes?.trim().isEmpty == true ? null : notes?.trim()),
      hasExactTimestamps: Value(hasTimes),
      sourceUuid: Value(existing.sourceUuid),
      connectionPeriodId: Value(existing.connectionPeriodId),
    );

    final updated = await _localDataSource.updateSession(companion);
    if (!updated) {
      throw const SessionRepositoryException(
        'Failed to update manual session.',
        code: AppErrorCode.sessionManualUpdateFailed,
      );
    }
    return (await _localDataSource.getSessionById(id))!;
  }

  /// Deletes a manual usage record.
  /// Rejects deleting measured or recovered records.
  Future<void> deleteManualEntry(int id) async {
    final existing = await _localDataSource.getSessionById(id);
    if (existing == null) return;
    if (existing.recordType != 'manual') {
      throw const SessionValidationException(
        'Only manual records can be deleted.',
        code: AppErrorCode.sessionManualOnlyDelete,
      );
    }
    await _localDataSource.deleteSession(id);
  }
}
