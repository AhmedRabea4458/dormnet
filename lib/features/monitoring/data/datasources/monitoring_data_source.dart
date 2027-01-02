import '../../../../core/services/wifi_traffic_service.dart';
import '../../../../features/sessions/data/repositories/sessions_repository.dart';
import '../../domain/entities/active_session_state.dart';
import '../../domain/entities/traffic_snapshot.dart';

abstract interface class MonitoringDataSource {
  Future<TrafficSnapshot> getSnapshot();

  Future<bool> startMonitoringService({String? networkName});

  Future<bool> stopMonitoringService();

  Future<bool> isMonitoringServiceRunning();

  Future<ActiveSessionState?> getActiveSession();

  Future<bool> recoverStaleSession();

  Future<WifiStateSnapshot> getWifiState();

  Future<bool> ensurePermissions();

  Future<LocationPermissionStatus> getLocationPermissionStatus();

  Future<LocationPermissionStatus> requestLocationPermission();

  Future<bool> openLocationSettings({bool locationServices = false});

  Future<bool> assignSessionNetwork({
    required String sessionUuid,
    required int? networkId,
  });

  Future<bool> splitActiveSession();

  Future<Map<String, dynamic>?> consumeUiAction();

  Future<int> syncPendingSessions(SessionsRepository sessionsRepo);
}
