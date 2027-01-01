import 'dart:convert';

import 'package:flutter/services.dart';
import '../../features/monitoring/domain/entities/traffic_snapshot.dart';
import '../../features/monitoring/data/models/active_session_state_model.dart';
import '../../features/monitoring/domain/entities/active_session_state.dart';/// Lightweight snapshot of the Wi-Fi connection state detected by the
/// native NetworkCallback in TrafficMonitoringService.
///
/// [connected] – true when the device is on a Wi-Fi network.
/// [ssid]      – the SSID string when readable, null when unavailable
///               (location permission denied, hidden network, API < 29).
class WifiStateSnapshot {
  final bool connected;
  final String? ssid;

  const WifiStateSnapshot({required this.connected, this.ssid});

  /// Whether the SSID was successfully read (non-null, non-empty).
  bool get ssidAvailable => ssid != null && ssid!.isNotEmpty;

  @override
  String toString() =>
      'WifiStateSnapshot(connected=$connected, ssid=$ssid)';
}


/// Minimal mirror of a saved network, used only to label the actions of the
/// native classification notification (id + display name).
class SavedNetworkRef {
  final int id;
  final String name;

  const SavedNetworkRef({required this.id, required this.name});
}

/// Normalized Android location / SSID-readiness state (UX-07).
enum SsidPermissionReadiness {
  allowed,
  notRequested,
  denied,
  permanentlyDenied,
  locationServicesDisabled,
  unknown,
}

/// Permission and system-location readiness for reading the connected Wi-Fi SSID.
class LocationPermissionStatus {
  final bool granted;
  final bool canReadSsid;
  final String status;

  const LocationPermissionStatus({
    required this.granted,
    required this.canReadSsid,
    required this.status,
  });

  static const unknown = LocationPermissionStatus(
    granted: false,
    canReadSsid: false,
    status: 'unknown',
  );

  static const allowed = LocationPermissionStatus(
    granted: true,
    canReadSsid: true,
    status: 'allowed',
  );

  SsidPermissionReadiness get readiness => switch (status) {
        'allowed' => SsidPermissionReadiness.allowed,
        'not_requested' => SsidPermissionReadiness.notRequested,
        'denied' => SsidPermissionReadiness.denied,
        'permanently_denied' => SsidPermissionReadiness.permanentlyDenied,
        'location_services_disabled' =>
          SsidPermissionReadiness.locationServicesDisabled,
        _ => canReadSsid
            ? SsidPermissionReadiness.allowed
            : SsidPermissionReadiness.unknown,
      };

  bool get canRequestInApp =>
      readiness == SsidPermissionReadiness.notRequested ||
      readiness == SsidPermissionReadiness.denied;

  bool get requiresSystemSettings =>
      readiness == SsidPermissionReadiness.permanentlyDenied ||
      readiness == SsidPermissionReadiness.locationServicesDisabled;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LocationPermissionStatus &&
          other.granted == granted &&
          other.canReadSsid == canReadSsid &&
          other.status == status;

  @override
  int get hashCode => Object.hash(granted, canReadSsid, status);
}

class WifiTrafficService {
  static const _channel = MethodChannel('com.dormnet/device');

  Future<TrafficSnapshot> getSnapshot() async {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'getWifiTraffic',
    );

    if (result == null) {
      throw PlatformException(
        code: 'NULL_RESULT',
        message: 'getWifiTraffic returned null',
      );
    }

    final available = result['available'] as bool? ?? false;
    final rawDl = (result['downloadBytes'] as num?)?.toInt();
    final rawUl = (result['uploadBytes'] as num?)?.toInt();

    if (!available || rawDl == null || rawUl == null || rawDl < 0 || rawUl < 0) {
      return const TrafficSnapshot(
        downloadBytes: 0,
        uploadBytes: 0,
        available: false,
      );
    }

    return TrafficSnapshot(
      downloadBytes: rawDl,
      uploadBytes: rawUl,
      available: true,
    );
  }

  /// Starts the native background monitoring Foreground Service.
  Future<bool> startMonitoringService({String? networkName}) async {
    final result = await _channel.invokeMethod<bool>(
      'startMonitoringService',
      {'networkName': networkName},
    );
    return result ?? false;
  }

  /// Stops the native background monitoring Foreground Service.
  ///
  /// Native finalization is synchronous, so the completed session is already in
  /// the pending queue when this returns.
  Future<bool> stopMonitoringService() async {
    final result = await _channel.invokeMethod<bool>('stopMonitoringService');
    return result ?? false;
  }

  /// Checks if the native background monitoring service is currently running.
  Future<bool> isMonitoringServiceRunning() async {
    final result = await _channel.invokeMethod<bool>('isMonitoringServiceRunning');
    return result ?? false;
  }

  /// Returns the latest Wi-Fi connection state written by the native
  /// NetworkCallback (or the live state when the service is not running).
  ///
  /// - [WifiStateSnapshot.connected] = true  → device is on Wi-Fi.
  /// - [WifiStateSnapshot.ssid] = non-null   → SSID was readable.
  /// - [WifiStateSnapshot.ssid] = null       → connected but SSID unavailable
  ///   (location permission denied, API < 29, or hidden network).
  Future<WifiStateSnapshot> getWifiState() async {
    final result =
        await _channel.invokeMapMethod<String, dynamic>('getWifiState');
    if (result == null) {
      return const WifiStateSnapshot(connected: false);
    }
    return WifiStateSnapshot(
      connected: result['connected'] as bool? ?? false,
      ssid: result['ssid'] as String?,
    );
  }

  /// Reads the active checkpoint from the native service.
  ///
  /// Returns null when no session is active.
  Future<ActiveSessionState?> getActiveSession() async {
  final raw = await _channel.invokeMethod<String>('getActiveSession');
  if (raw == null || raw.isEmpty) return null;

  try {
    final decoded = jsonDecode(raw);

    if (decoded is! Map<String, dynamic>) return null;

    final model = ActiveSessionStateModel.fromJson(decoded);

    return model?.toEntity();
  } catch (_) {
    return null;
  }
}

  /// Records an **explicit user confirmation** of the Drift network for the
  /// given native session segment. Never called automatically.
  Future<bool> assignSessionNetwork({
    required String sessionUuid,
    required int? networkId,
  }) async {
    final result = await _channel.invokeMethod<bool>(
      'assignSessionNetwork',
      {'sessionUuid': sessionUuid, 'networkId': networkId},
    );
    return result ?? false;
  }

  /// Closes the current segment and starts a new one, so a confirmation only
  /// classifies traffic from this point forward.
  Future<bool> splitActiveSession() async {
    final result = await _channel.invokeMethod<bool>('splitActiveSession');
    return result ?? false;
  }

  /// Finalizes a checkpoint left behind by a process death.
  Future<bool> recoverStaleSession() async {
    final result = await _channel.invokeMethod<bool>('recoverStaleSession');
    return result ?? false;
  }

  /// Requests the runtime permissions the monitoring notification needs.
  ///
  /// Requests location permission for SSID reading when eligible without
  /// touching notification permission (UX-04 / UX-07).
  Future<bool> ensurePermissions() async {
    final result = await _channel.invokeMethod<bool>('ensurePermissions');
    return result ?? false;
  }

  /// Inspects Android location permission and device location readiness for
  /// reading the connected Wi-Fi network name without prompting (UX-07).
  Future<LocationPermissionStatus> getLocationPermissionStatus() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'getLocationPermissionStatus',
      );
      if (result == null) return LocationPermissionStatus.unknown;
      return LocationPermissionStatus(
        granted: result['granted'] as bool? ?? false,
        canReadSsid: result['canReadSsid'] as bool? ?? false,
        status: result['status'] as String? ?? 'unknown',
      );
    } catch (_) {
      return LocationPermissionStatus.unknown;
    }
  }

  /// Requests `ACCESS_FINE_LOCATION` in context so Android can expose the
  /// connected Wi-Fi SSID (UX-07).
  Future<LocationPermissionStatus> requestLocationPermission() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'requestLocationPermission',
      );
      if (result == null) return getLocationPermissionStatus();
      return LocationPermissionStatus(
        granted: result['granted'] as bool? ?? false,
        canReadSsid: result['canReadSsid'] as bool? ?? false,
        status: result['status'] as String? ?? 'unknown',
      );
    } catch (_) {
      return getLocationPermissionStatus();
    }
  }

  /// Opens either Android app details settings or device Location settings
  /// so the user can restore Wi-Fi network-name access (UX-07).
  Future<bool> openLocationSettings({bool locationServices = false}) async {
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openLocationSettings',
        {'mode': locationServices ? 'location_services' : 'app_details'},
      );
      return opened ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Mirrors the saved networks to native storage so the classification
  /// notification can name its actions ("Use DormNet").
  Future<bool> setSavedNetworks(List<SavedNetworkRef> networks) async {
    final payload = jsonEncode([
      for (final n in networks) {'id': n.id, 'name': n.name},
    ]);
    final result = await _channel.invokeMethod<bool>(
      'setSavedNetworks',
      {'networks': payload},
    );
    return result ?? false;
  }

  /// Returns a decision made from a notification action, if one is waiting.
  ///
  /// The payload is a small map such as
  /// `{type: 'network_assigned', networkId: 3, networkName: 'Dorm'}` or
  /// `{type: 'open_add_network', ssid: 'Dorm'}`. Consumed once.
  Future<Map<String, dynamic>?> consumeUiAction() async {
    final raw = await _channel.invokeMethod<String>('consumeUiAction');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  /// Dismisses the classification prompt (e.g. after the decision was made in
  /// the app instead of from the notification).
  Future<void> cancelClassificationNotification() async {
    try {
      await _channel.invokeMethod<void>('cancelClassificationNotification');
    } catch (_) {
      // Cosmetic only — never block a classification on it.
    }
  }

  /// Retrieves the raw pending sessions from native storage.
  Future<List<Map<String, dynamic>>> getRawPendingSessions() async {
    final raw = await _channel.invokeMethod<String>('getPendingSessions');
    if (raw == null || raw.isEmpty || raw == '[]') return [];

    final List<dynamic> entries;
    try {
      entries = jsonDecode(raw) as List<dynamic>;
    } catch (_) {
      return [];
    }
    if (entries.isEmpty) return [];

    return entries
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  /// Removes pending session entries by UUIDs from native storage.
  Future<int> removePendingSessions(List<String> uuids) async {
    final result = await _channel.invokeMethod<int>(
      'removePendingSessions',
      {'uuids': uuids},
    );
    return result ?? 0;
  }
}
