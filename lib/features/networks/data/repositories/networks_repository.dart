import '../../../../core/database/app_database.dart';
import '../../../../core/services/wifi_traffic_service.dart';
import '../../../../core/utils/app_error_code.dart';
import '../datasources/networks_local_datasource.dart';
import '../datasources/networks_native_datasource.dart';

class DuplicateNetworkException implements Exception {
  final String message;
  final AppErrorCode? code;
  final String? detail;
  const DuplicateNetworkException(this.message, {this.code, this.detail});

  @override
  String toString() => message;
}

class NetworkValidationException implements Exception {
  final String message;
  final AppErrorCode? code;
  const NetworkValidationException(this.message, {this.code});

  @override
  String toString() => message;
}

class NetworksRepository {
  final NetworksLocalDataSource _localDataSource;
  final NetworksNativeDataSource _nativeDataSource;

  NetworksRepository(
    this._localDataSource,
    this._nativeDataSource,
  );

  AppDatabase get db => _localDataSource.db;

  Future<List<Network>> getAllNetworks() {
    return _localDataSource.getAllNetworks();
  }

  Stream<List<Network>> watchAllNetworks() {
    return _localDataSource.watchAllNetworks();
  }

  Future<Network?> getNetworkById(int id) {
    return _localDataSource.getNetworkById(id);
  }

  Future<Network> addNetwork(String rawName) async {
    final trimmed = rawName.trim();

    if (trimmed.isEmpty) {
      throw const NetworkValidationException(
        'Network name cannot be empty.',
        code: AppErrorCode.networkNameEmpty,
      );
    }

    final existing = await _localDataSource.getNetworkByName(trimmed);

    if (existing != null) {
      throw DuplicateNetworkException(
        'A network named "$trimmed" already exists.',
        code: AppErrorCode.networkDuplicate,
        detail: trimmed,
      );
    }

    try {
      final created = await _localDataSource.insertNetwork(trimmed);
      await syncSavedNetworks();
      return created;
    } catch (e) {
      if (e.toString().contains('UNIQUE') ||
          e.toString().contains('2067')) {
        throw DuplicateNetworkException(
          'A network named "$trimmed" already exists.',
          code: AppErrorCode.networkDuplicate,
          detail: trimmed,
        );
      }

      rethrow;
    }
  }

  Future<bool> syncSavedNetworks() async {
    final networks = await _localDataSource.getAllNetworks();

    return _nativeDataSource.setSavedNetworks(
      networks
          .map(
            (network) => SavedNetworkRef(
              id: network.id,
              name: network.name,
            ),
          )
          .toList(),
    );
  }
}
