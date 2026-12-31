import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/session_with_network.dart';

class SessionsLocalDataSource {
  final AppDatabase _db;

  SessionsLocalDataSource([AppDatabase? db]) : _db = db ?? AppDatabase.instance;

  OrderingTerm _newestFirst($SessionsTable tbl) =>
      OrderingTerm.desc(tbl.startTime);

  void _applyNetworkFilterJoin(
    JoinedSelectStatement query, {
    required int? networkId,
    required bool unassignedOnly,
  }) {
    if (unassignedOnly) {
      query.where(_db.sessions.networkId.isNull());
    } else if (networkId != null) {
      query.where(_db.sessions.networkId.equals(networkId));
    }
  }

  void _applyDateFilterJoin(
    JoinedSelectStatement query, {
    required DateTime? startDate,
    required DateTime? endDate,
  }) {
    if (startDate != null) {
      query.where(_db.sessions.startTime.isBiggerOrEqualValue(startDate));
    }
    if (endDate != null) {
      query.where(_db.sessions.startTime.isSmallerOrEqualValue(endDate));
    }
  }

  Future<int> insertSession(SessionsCompanion companion) {
    return _db.into(_db.sessions).insert(companion);
  }

  Future<bool> updateSession(SessionsCompanion companion) {
    return _db.update(_db.sessions).replace(companion);
  }

  Future<int> deleteSession(int id) {
    return (_db.delete(_db.sessions)..where((tbl) => tbl.id.equals(id))).go();
  }

  Future<Session?> getSessionById(int id) {
    return (_db.select(_db.sessions)..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<Session?> getSessionBySourceUuid(String sourceUuid) {
    return (_db.select(_db.sessions)
          ..where((tbl) => tbl.sourceUuid.equals(sourceUuid)))
        .getSingleOrNull();
  }

  Future<Network?> getNetworkById(int networkId) {
    return (_db.select(_db.networks)..where((tbl) => tbl.id.equals(networkId)))
        .getSingleOrNull();
  }

  Future<List<Session>> getAllSessions() {
    return (_db.select(_db.sessions)
          ..orderBy([(tbl) => _newestFirst(tbl)]))
        .get();
  }

  Stream<List<Session>> watchAllSessions() {
    return (_db.select(_db.sessions)
          ..orderBy([(tbl) => _newestFirst(tbl)]))
        .watch();
  }

  Future<List<Session>> getSessionsByNetwork(int networkId) {
    return (_db.select(_db.sessions)
          ..where((tbl) => tbl.networkId.equals(networkId))
          ..orderBy([(tbl) => _newestFirst(tbl)]))
        .get();
  }

  Stream<List<Session>> watchSessionsByNetwork(int networkId) {
    return (_db.select(_db.sessions)
          ..where((tbl) => tbl.networkId.equals(networkId))
          ..orderBy([(tbl) => _newestFirst(tbl)]))
        .watch();
  }

  Future<List<SessionWithNetwork>> getSessionsWithNetworks({
    int? networkId,
    DateTime? startDate,
    DateTime? endDate,
    bool unassignedOnly = false,
  }) async {
    final query = _db.select(_db.sessions).join([
      leftOuterJoin(
        _db.networks,
        _db.networks.id.equalsExp(_db.sessions.networkId),
      ),
    ]);

    _applyNetworkFilterJoin(query,
        networkId: networkId, unassignedOnly: unassignedOnly);
    _applyDateFilterJoin(query, startDate: startDate, endDate: endDate);

    query.orderBy([OrderingTerm.desc(_db.sessions.startTime)]);

    final rows = await query.get();
    return rows.map((row) {
      return SessionWithNetwork(
        session: row.readTable(_db.sessions),
        network: row.readTableOrNull(_db.networks),
      );
    }).toList();
  }

  Stream<List<SessionWithNetwork>> watchSessionsWithNetworks({
    int? networkId,
    DateTime? startDate,
    DateTime? endDate,
    bool unassignedOnly = false,
  }) {
    final query = _db.select(_db.sessions).join([
      leftOuterJoin(
        _db.networks,
        _db.networks.id.equalsExp(_db.sessions.networkId),
      ),
    ]);

    _applyNetworkFilterJoin(query,
        networkId: networkId, unassignedOnly: unassignedOnly);
    _applyDateFilterJoin(query, startDate: startDate, endDate: endDate);

    query.orderBy([OrderingTerm.desc(_db.sessions.startTime)]);

    return query.watch().map((rows) {
      return rows.map((row) {
        return SessionWithNetwork(
          session: row.readTable(_db.sessions),
          network: row.readTableOrNull(_db.networks),
        );
      }).toList();
    });
  }

  Future<T> transaction<T>(Future<T> Function() action) {
    return _db.transaction(action);
  }

  Future<List<Session>> getSessionsByIds(List<int> ids) {
    return (_db.select(_db.sessions)..where((tbl) => tbl.id.isIn(ids))).get();
  }

  Future<int> insertReassignmentOp(ReassignmentOpsCompanion companion) {
    return _db.into(_db.reassignmentOps).insert(companion);
  }

  Future<int> insertReassignmentItem(ReassignmentItemsCompanion companion) {
    return _db.into(_db.reassignmentItems).insert(companion);
  }

  Future<int> updateSessionNetworkId({
    required int sessionId,
    required int? networkId,
  }) {
    return (_db.update(_db.sessions)..where((tbl) => tbl.id.equals(sessionId)))
        .write(SessionsCompanion(networkId: Value(networkId)));
  }

  Future<ReassignmentOp?> getReassignmentOpById(int operationId) {
    return (_db.select(_db.reassignmentOps)
          ..where((tbl) => tbl.id.equals(operationId)))
        .getSingleOrNull();
  }

  Future<List<ReassignmentItem>> getReassignmentItems(int operationId) {
    return (_db.select(_db.reassignmentItems)
          ..where((tbl) => tbl.operationId.equals(operationId)))
        .get();
  }

  Future<int> markReassignmentOpUndone(int operationId) {
    return (_db.update(_db.reassignmentOps)
          ..where((tbl) => tbl.id.equals(operationId)))
        .write(ReassignmentOpsCompanion(undoneAt: Value(DateTime.now())));
  }

  Future<ReassignmentOp?> getLatestUndoneReassignmentOp() {
    return (_db.select(_db.reassignmentOps)
          ..where((tbl) => tbl.undoneAt.isNull())
          ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.createdAt),
            (tbl) => OrderingTerm.desc(tbl.id),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<List<ReassignmentOp>> getReassignmentOps({int limit = 50}) {
    return (_db.select(_db.reassignmentOps)
          ..orderBy([
            (tbl) => OrderingTerm.desc(tbl.createdAt),
            (tbl) => OrderingTerm.desc(tbl.id),
          ])
          ..limit(limit))
        .get();
  }

  Future<List<ReassignmentItem>> getReassignmentItemsForOps(List<int> opIds) {
    return (_db.select(_db.reassignmentItems)
          ..where((tbl) => tbl.operationId.isIn(opIds)))
        .get();
  }

  Future<List<Network>> getAllNetworks() {
    return _db.select(_db.networks).get();
  }
}
