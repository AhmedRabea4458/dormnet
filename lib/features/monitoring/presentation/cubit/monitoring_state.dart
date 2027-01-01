import 'package:equatable/equatable.dart';

import '../../../../core/services/wifi_traffic_service.dart';
import '../../../../core/utils/app_error_code.dart';
import '../../domain/entities/active_session_state.dart';
import '../../domain/entities/traffic_snapshot.dart';

enum MonitoringStatus {
  initial,
  active,
  connectionLost,
  inactive,
  error,
}

class MonitoringState extends Equatable {
  final MonitoringStatus status;
  final bool isLoading;
  final bool isStarting;
  final bool isStopping;
  final bool isAssigning;

  final TrafficSnapshot? snapshot;
  final ActiveSessionState? activeSession;
  final WifiStateSnapshot wifiState;
  final LocationPermissionStatus locationPermission;

  /// Time elapsed since the active checkpoint started. Maintained by the
  /// cubit's 1-second tick from the session start time.
  final Duration elapsed;

  final String? errorMessage;
  final AppErrorCode? errorCode;

  final String? pendingAddNetworkSsid;
  final bool pendingChooseNetwork;
  final String? notificationPeriodId;

  const MonitoringState({
    this.status = MonitoringStatus.initial,
    this.isLoading = false,
    this.isStarting = false,
    this.isStopping = false,
    this.isAssigning = false,
    this.snapshot,
    this.activeSession,
    this.wifiState = const WifiStateSnapshot(connected: false),
    this.locationPermission = LocationPermissionStatus.unknown,
    this.elapsed = Duration.zero,
    this.errorMessage,
    this.errorCode,
    this.pendingAddNetworkSsid,
    this.pendingChooseNetwork = false,
    this.notificationPeriodId,
  });

  bool get isMonitoring =>
      status == MonitoringStatus.active ||
      status == MonitoringStatus.connectionLost;

  bool get isBusy => isLoading || isStarting || isStopping || isAssigning;

  bool get wifiConnected => wifiState.connected;

  String? get detectedSsid => wifiState.ssid;

  /// True when a snapshot was read and explicitly reported unavailable.
  bool get isMeasurementUnavailable =>
      snapshot != null && !snapshot!.available;

  MonitoringState copyWith({
    MonitoringStatus? status,
    bool? isLoading,
    bool? isStarting,
    bool? isStopping,
    bool? isAssigning,
    TrafficSnapshot? snapshot,
    ActiveSessionState? activeSession,
    WifiStateSnapshot? wifiState,
    LocationPermissionStatus? locationPermission,
    Duration? elapsed,
    String? errorMessage,
    AppErrorCode? errorCode,
    String? pendingAddNetworkSsid,
    bool? pendingChooseNetwork,
    String? notificationPeriodId,
    bool clearSnapshot = false,
    bool clearActiveSession = false,
    bool clearError = false,
    bool clearPendingAddNetworkSsid = false,
    bool clearPendingChooseNetwork = false,
    bool clearNotificationPeriodId = false,
  }) {
    return MonitoringState(
      status: status ?? this.status,
      isLoading: isLoading ?? this.isLoading,
      isStarting: isStarting ?? this.isStarting,
      isStopping: isStopping ?? this.isStopping,
      isAssigning: isAssigning ?? this.isAssigning,
      snapshot: clearSnapshot ? null : snapshot ?? this.snapshot,
      activeSession:
          clearActiveSession ? null : activeSession ?? this.activeSession,
      wifiState: wifiState ?? this.wifiState,
      locationPermission: locationPermission ?? this.locationPermission,
      elapsed: elapsed ?? this.elapsed,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      errorCode: clearError ? null : errorCode ?? this.errorCode,
      pendingAddNetworkSsid: clearPendingAddNetworkSsid
          ? null
          : pendingAddNetworkSsid ?? this.pendingAddNetworkSsid,
      pendingChooseNetwork: clearPendingChooseNetwork
          ? false
          : pendingChooseNetwork ?? this.pendingChooseNetwork,
      notificationPeriodId: clearNotificationPeriodId
          ? null
          : notificationPeriodId ?? this.notificationPeriodId,
    );
  }

  @override
  List<Object?> get props => [
        status,
        isLoading,
        isStarting,
        isStopping,
        isAssigning,
        snapshot,
        activeSession,
        wifiState,
        locationPermission,
        elapsed,
        errorMessage,
        errorCode,
        pendingAddNetworkSsid,
        pendingChooseNetwork,
        notificationPeriodId,
      ];
}
