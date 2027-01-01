import '../../../../core/services/wifi_traffic_service.dart';
import '../../../../features/sessions/data/repositories/sessions_repository.dart';
import '../../domain/entities/active_session_state.dart';
import '../../domain/entities/traffic_snapshot.dart';
import '../../domain/repositories/monitoring_repository.dart';
import '../datasources/monitoring_data_source.dart';

class MonitoringRepositoryImpl implements MonitoringRepository {
  final MonitoringDataSource dataSource;

  MonitoringRepositoryImpl({
    required this.dataSource,
  });

  @override
  Future<TrafficSnapshot> getSnapshot() => dataSource.getSnapshot();

  @override
  Future<bool> startMonitoringService({String? networkName}) =>
      dataSource.startMonitoringService(networkName: networkName);

  @override
  Future<bool> stopMonitoringService() =>
      dataSource.stopMonitoringService();

  @override
  Future<bool> isMonitoringServiceRunning() =>
      dataSource.isMonitoringServiceRunning();

  @override
  Future<ActiveSessionState?> getActiveSession() =>
      dataSource.getActiveSession();

  @override
  Future<bool> recoverStaleSession() =>
      dataSource.recoverStaleSession();

  @override
  Future<WifiStateSnapshot> getWifiState() =>
      dataSource.getWifiState();

  @override
  Future<bool> ensurePermissions() =>
      dataSource.ensurePermissions();

  @override
  Future<LocationPermissionStatus> getLocationPermissionStatus() =>
      dataSource.getLocationPermissionStatus();

  @override
  Future<LocationPermissionStatus> requestLocationPermission() =>
      dataSource.requestLocationPermission();

  @override
  Future<bool> openLocationSettings({bool locationServices = false}) =>
      dataSource.openLocationSettings(locationServices: locationServices);

  @override
  Future<bool> assignSessionNetwork({
    required String sessionUuid,
    required int? networkId,
  }) =>
      dataSource.assignSessionNetwork(
        sessionUuid: sessionUuid,
        networkId: networkId,
      );

  @override
  Future<bool> splitActiveSession() =>
      dataSource.splitActiveSession();

  @override
  Future<Map<String, dynamic>?> consumeUiAction() =>
      dataSource.consumeUiAction();

  @override
  Future<int> syncPendingSessions(SessionsRepository sessionsRepo) =>
      dataSource.syncPendingSessions(sessionsRepo);
}
