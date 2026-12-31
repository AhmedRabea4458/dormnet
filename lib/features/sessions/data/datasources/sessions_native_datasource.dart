import '../../../../core/services/wifi_traffic_service.dart';

class SessionsNativeDataSource {
  final WifiTrafficService _service;

  SessionsNativeDataSource([WifiTrafficService? service])
      : _service = service ?? WifiTrafficService();

  Future<List<Map<String, dynamic>>> getPendingSessions() {
    return _service.getRawPendingSessions();
  }

  Future<int> removePendingSessions(List<String> uuids) {
    return _service.removePendingSessions(uuids);
  }
}
