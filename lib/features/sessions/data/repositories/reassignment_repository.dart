import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../datasources/sessions_local_datasource.dart';

/// Raised when a reassignment request cannot be applied safely.
class ReassignmentException implements Exception {
  final String message;
  const ReassignmentException(this.message);

  @override
  String toString() => message;
}

/// One recorded reassignment, as shown in the classification-change history.
class ReassignmentHistoryEntry {
  final int id;
  final DateTime createdAt;
  final DateTime? undoneAt;
  final int? targetNetworkId;
  final String targetNetworkName;
  final int sessionCount;

  const ReassignmentHistoryEntry({
    required this.id,
    required this.createdAt,
    required this.undoneAt,
    required this.targetNetworkId,
    required this.targetNetworkName,
    required this.sessionCount,
  });

  bool get isUndone => undoneAt != null;
}

/// Reassigns **Unassigned** sessions to a saved network, with a local audit
/// trail and a single-level undo per operation.
class ReassignmentRepository {
  final SessionsLocalDataSource _localDataSource;

  ReassignmentRepository({
    SessionsLocalDataSource? localDataSource,
  }) : _localDataSource = localDataSource ?? SessionsLocalDataSource();

  static bool _isRecoveredRecord(Session session) {
    return session.recordType == 'recovered' ||
        (session.sourceUuid != null &&
            session.sourceUuid!.endsWith('_recovered'));
  }

  /// Moves [sessionIds] to [targetNetworkId].
  Future<int> reassignSessions({
    required List<int> sessionIds,
    required int targetNetworkId,
  }) async {
    final ids = sessionIds.toSet().toList(growable: false);
    if (ids.isEmpty) {
      throw const ReassignmentException('Select at least one session.');
    }

    return _localDataSource.transaction(() async {
      final network = await _localDataSource.getNetworkById(targetNetworkId);
      if (network == null) {
        throw const ReassignmentException(
          'The selected network no longer exists.',
        );
      }

      final rows = await _localDataSource.getSessionsByIds(ids);

      if (rows.length != ids.length) {
        throw const ReassignmentException(
          'Some selected sessions no longer exist. Reload and try again.',
        );
      }
      if (rows.any(_isRecoveredRecord)) {
        throw const ReassignmentException(
          'Recovered usage is unverified and cannot be reassigned to a network.',
        );
      }
      if (rows.any((s) => s.recordType == 'manual')) {
        throw const ReassignmentException(
          'Manual usage entries cannot be bulk-reassigned. Edit the manual entry instead.',
        );
      }
      if (rows.any((s) => s.networkId != null)) {
        throw const ReassignmentException(
          'Only unassigned sessions can be reassigned.',
        );
      }

      // One header row for the whole action (one logical operation).
      final operationId = await _localDataSource.insertReassignmentOp(
        ReassignmentOpsCompanion.insert(
          targetNetworkId: Value(targetNetworkId),
        ),
      );

      for (final session in rows) {
        await _localDataSource.insertReassignmentItem(
          ReassignmentItemsCompanion.insert(
            operationId: operationId,
            sessionId: session.id,
            previousNetworkId: Value(session.networkId),
            newNetworkId: Value(targetNetworkId),
          ),
        );

        // Only the classification changes — traffic and timestamps are left
        // exactly as they were measured.
        await _localDataSource.updateSessionNetworkId(
          sessionId: session.id,
          networkId: targetNetworkId,
        );
      }

      return operationId;
    });
  }

  /// Undoes [operationId] and returns how many sessions were actually restored.
  Future<int> undoOperation(int operationId) async {
    return _localDataSource.transaction(() async {
      final operation = await _localDataSource.getReassignmentOpById(operationId);
      if (operation == null) {
        throw const ReassignmentException('This change no longer exists.');
      }
      if (operation.undoneAt != null) {
        throw const ReassignmentException('This change was already undone.');
      }

      final items = await _localDataSource.getReassignmentItems(operationId);

      var restored = 0;
      for (final item in items) {
        final session = await _localDataSource.getSessionById(item.sessionId);
        if (session == null) continue; // session deleted: nothing to restore
        if (session.networkId != item.newNetworkId) continue; // changed later

        await _localDataSource.updateSessionNetworkId(
          sessionId: item.sessionId,
          networkId: item.previousNetworkId,
        );
        restored++;
      }

      await _localDataSource.markReassignmentOpUndone(operationId);

      return restored;
    });
  }

  /// Undoes the most recent operation that was not undone yet.
  Future<int?> undoLatest() async {
    final operation = await _localDataSource.getLatestUndoneReassignmentOp();

    if (operation == null) return null;
    await undoOperation(operation.id);
    return operation.id;
  }

  /// Local audit history, newest first.
  Future<List<ReassignmentHistoryEntry>> getHistory({int limit = 50}) async {
    final ops = await _localDataSource.getReassignmentOps(limit: limit);

    if (ops.isEmpty) return const [];

    final opIds = ops.map((o) => o.id).toList();
    final items = await _localDataSource.getReassignmentItemsForOps(opIds);

    final counts = <int, int>{};
    for (final item in items) {
      counts[item.operationId] = (counts[item.operationId] ?? 0) + 1;
    }

    final networks = await _localDataSource.getAllNetworks();
    final namesById = {for (final n in networks) n.id: n.name};

    return ops
        .map(
          (op) => ReassignmentHistoryEntry(
            id: op.id,
            createdAt: op.createdAt,
            undoneAt: op.undoneAt,
            targetNetworkId: op.targetNetworkId,
            targetNetworkName: op.targetNetworkId == null
                ? 'Unknown Network'
                : (namesById[op.targetNetworkId] ?? 'Deleted network'),
            sessionCount: counts[op.id] ?? 0,
          ),
        )
        .toList();
  }
}
