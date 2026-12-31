import '../../domain/entities/active_session_state.dart';

class ActiveSessionStateModel {
  final String uuid;
  final DateTime startTime;
  final int accumulatedDownload;
  final int accumulatedUpload;
  final int? networkId;
  final String? ssid;
  final String? connectionPeriodId;

  const ActiveSessionStateModel({
    required this.uuid,
    required this.startTime,
    required this.accumulatedDownload,
    required this.accumulatedUpload,
    this.networkId,
    this.ssid,
    this.connectionPeriodId,
  });

  static ActiveSessionStateModel? fromJson(Map<String, dynamic> json) {
    final uuid = json['uuid'] as String?;
    final startMs = (json['startTimeMs'] as num?)?.toInt();

    if (uuid == null || uuid.isEmpty || startMs == null || startMs <= 0) {
      return null;
    }

    final periodId = (json['periodId'] as String?)?.trim();

    return ActiveSessionStateModel(
      uuid: uuid,
      startTime: DateTime.fromMillisecondsSinceEpoch(startMs),
      accumulatedDownload:
          (json['accumulatedDownload'] as num?)?.toInt() ?? 0,
      accumulatedUpload:
          (json['accumulatedUpload'] as num?)?.toInt() ?? 0,
      networkId: (json['networkId'] as num?)?.toInt(),
      ssid: json['ssid'] as String?,
      connectionPeriodId:
          (periodId == null || periodId.isEmpty) ? null : periodId,
    );
  }

  ActiveSessionState toEntity() {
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