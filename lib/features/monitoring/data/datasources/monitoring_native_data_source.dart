import '../../../../core/services/wifi_traffic_service.dart';
import '../../../../features/sessions/data/repositories/sessions_repository.dart';
import '../../domain/entities/active_session_state.dart';
import '../../domain/entities/traffic_snapshot.dart';
import 'monitoring_data_source.dart';

class MonitoringDataSourceImpl implements MonitoringDataSource {
  final WifiTrafficService wifiTrafficService;

  MonitoringDataSourceImpl({
    required this.wifiTrafficService,
  });

  @override
  Future<TrafficSnapshot> getSnapshot() => wifiTrafficService.getSnapshot();

  @override
  Future<bool> startMonitoringService({String? networkName}) =>
      wifiTrafficService.startMonitoringService(networkName: networkName);

  @override
  Future<bool> stopMonitoringService() =>
      wifiTrafficService.stopMonitoringService();

  @override
  Future<bool> isMonitoringServiceRunning() =>
      wifiTrafficService.isMonitoringServiceRunning();

  @override
  Future<ActiveSessionState?> getActiveSession() =>
      wifiTrafficService.getActiveSession();

  @override
  Future<bool> recoverStaleSession() =>
      wifiTrafficService.recoverStaleSession();

  @override
  Future<WifiStateSnapshot> getWifiState() =>
      wifiTrafficService.getWifiState();

  @override
  Future<bool> ensurePermissions() =>
      wifiTrafficService.ensurePermissions();

  @override
  Future<LocationPermissionStatus> getLocationPermissionStatus() =>
      wifiTrafficService.getLocationPermissionStatus();

  @override
  Future<LocationPermissionStatus> requestLocationPermission() =>
      wifiTrafficService.requestLocationPermission();

  @override
  Future<bool> openLocationSettings({bool locationServices = false}) =>
      wifiTrafficService.openLocationSettings(
        locationServices: locationServices,
      );

  @override
  Future<bool> assignSessionNetwork({
    required String sessionUuid,
    required int? networkId,
  }) =>
      wifiTrafficService.assignSessionNetwork(
        sessionUuid: sessionUuid,
        networkId: networkId,
      );

  @override
  Future<bool> splitActiveSession() =>
      wifiTrafficService.splitActiveSession();

  @override
  Future<Map<String, dynamic>?> consumeUiAction() =>
      wifiTrafficService.consumeUiAction();

  @override
  Future<int> syncPendingSessions(SessionsRepository sessionsRepo) =>
      sessionsRepo.syncPendingSessions();
}
