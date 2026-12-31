class ActiveSessionState {
  final String uuid;
  final DateTime startTime;
  final int accumulatedDownload;
  final int accumulatedUpload;
  final int? networkId;
  final String? ssid;
  final String? connectionPeriodId;

  const ActiveSessionState({
    required this.uuid,
    required this.startTime,
    required this.accumulatedDownload,
    required this.accumulatedUpload,
    this.networkId,
    this.ssid,
    this.connectionPeriodId,
  });

  int get totalBytes => accumulatedDownload + accumulatedUpload;

  ActiveSessionState withNetworkId(int? networkId) {
    return ActiveSessionState(
      uuid: uuid,
      startTime: startTime,
      accumulatedDownload: accumulatedDownload,
      accumulatedUpload: accumulatedUpload,
      networkId: networkId,
      ssid: ssid,
      connectionPeriodId: connectionPeriodId,
    );
  }
}