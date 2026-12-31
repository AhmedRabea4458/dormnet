import '../../../../core/services/wifi_traffic_service.dart';

class NetworksNativeDataSource {
  final WifiTrafficService _service;

  NetworksNativeDataSource([WifiTrafficService? service])
      : _service = service ?? WifiTrafficService();

  Future<bool> setSavedNetworks(
    List<SavedNetworkRef> networks,
  ) {
    return _service.setSavedNetworks(networks);
  }
}
