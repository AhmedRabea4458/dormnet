import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';

class NetworksLocalDataSource {
  final AppDatabase _db;

  NetworksLocalDataSource([AppDatabase? db]) : _db = db ?? AppDatabase.instance;

  AppDatabase get db => _db;

  Future<List<Network>> getAllNetworks() {
    return (_db.select(_db.networks)
      ..orderBy([
        (tbl) => OrderingTerm(
              expression: tbl.name,
              mode: OrderingMode.asc,
            ),
      ]))
        .get();
  }

  Stream<List<Network>> watchAllNetworks() {
    return (_db.select(_db.networks)
      ..orderBy([
        (tbl) => OrderingTerm(
              expression: tbl.name,
              mode: OrderingMode.asc,
            ),
      ]))
        .watch();
  }

  Future<Network?> getNetworkById(int id) {
    return (_db.select(_db.networks)
          ..where((tbl) => tbl.id.equals(id)))
        .getSingleOrNull();
  }

  Future<Network?> getNetworkByName(String name) {
    return (_db.select(_db.networks)
          ..where(
            (tbl) => tbl.name.upper().equals(name.toUpperCase()),
          ))
        .getSingleOrNull();
  }

  Future<Network> insertNetwork(String name) async {
    final id = await _db.into(_db.networks).insert(
          NetworksCompanion.insert(
            name: name,
            createdAt: Value(DateTime.now()),
          ),
        );

    final created = await getNetworkById(id);

    if (created == null) {
      throw StateError('Failed to load created network.');
    }

    return created;
  }
}
