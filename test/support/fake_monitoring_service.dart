import 'dart:convert';

import 'package:dormnet_mini/core/services/wifi_traffic_service.dart';
import 'package:dormnet_mini/features/monitoring/domain/entities/active_session_state.dart';
import 'package:dormnet_mini/features/monitoring/domain/entities/traffic_snapshot.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';

/// In-memory stand-in for the native Foreground Service.
///
/// Mirrors the native contract closely enough to exercise the cubit,
/// checkpoint persistence, START_STICKY recovery, boot/counter continuity,
/// unified assignment resolution, pending queue deduplication, and atomic
/// commit ordering.
class FakeMonitoringService implements WifiTrafficService {
  static const int maxClockDriftMs = 60000;

  bool running = false;
  bool failStart = false;

  /// When set, the next `assignSessionNetwork` reports success/failure without
  /// applying the assignment (simulates a segment changing underneath a
  /// confirmation).
  bool dropNextAssignment = false;

  /// When set, the next atomic queue persistence commit fails, leaving the
  /// stored checkpoint intact on disk instead of losing confirmed data.
  bool failNextQueueCommit = false;

  /// When false, simulates unsupported / API < 31 / denied traffic counters.
  bool countersAvailable = true;
  bool failGetSnapshot = false;
  bool _hasValidBaseline = true;

  ActiveSessionState? session;
  WifiStateSnapshot wifi = const WifiStateSnapshot(connected: false);

  /// Simulated persistent SharedPreferences state.
  Map<String, dynamic>? storedCheckpoint;
  Map<String, dynamic>? storedActiveAssignment;

  /// Completed segments not yet imported into Drift.
  final List<Map<String, dynamic>> pending = [];

  /// Simulated OS monotonic clock, wall clock, boot counter, and wlan0 counters.
  DateTime _clock;
  int elapsedRealtimeMs = 100000;
  int bootCount = 1;
  int wlanRxBytes = 1000;
  int wlanTxBytes = 500;
  int _baselineRx = 1000;
  int _baselineTx = 500;

  int startCalls = 0;
  int stopCalls = 0;
  int splitCalls = 0;
  int recoverCalls = 0;
  int syncCalls = 0;

  List<SavedNetworkRef> savedNetworks = [];
  Map<String, dynamic>? nextUiAction;
  bool classificationCancelled = false;

  int _uuid = 0;
  int _period = 0;
  String _nextUuid() => 'uuid-${++_uuid}';
  String _nextPeriodId() => 'period-${++_period}';

  FakeMonitoringService({DateTime? initialTime})
      : _clock = initialTime ?? DateTime.now();

  DateTime get now => _clock;

  void setNow(DateTime value) {
    _clock = value;
  }

  // ── WifiTrafficService ───────────────────────────────────────────────────

  @override
  Future<TrafficSnapshot> getSnapshot() async {
    if (failGetSnapshot) {
      throw Exception('Counter read failed');
    }
    if (!countersAvailable || wlanRxBytes < 0 || wlanTxBytes < 0) {
      return const TrafficSnapshot(
        downloadBytes: 0,
        uploadBytes: 0,
        available: false,
      );
    }
    return TrafficSnapshot(
      downloadBytes: wlanRxBytes,
      uploadBytes: wlanTxBytes,
      available: true,
    );
  }

  @override
  Future<bool> startMonitoringService({String? networkName}) async {
    startCalls++;
    if (failStart) return false;

    if (!running) {
      await recoverStaleSession();
      running = true;
      if (wifi.connected) {
        _beginNewSegment(periodId: _nextPeriodId());
      } else {
        session = null;
        storedCheckpoint = null;
      }
    } else if (wifi.connected && session == null) {
      _beginNewSegment(periodId: _nextPeriodId());
    }
    return true;
  }

  @override
  Future<bool> stopMonitoringService() async {
    stopCalls++;
    if (!running) return true;
    if (!_finalizeCurrentSegment()) {
      return false;
    }
    running = false;
    return true;
  }

  @override
  Future<bool> isMonitoringServiceRunning() async => running;

  @override
  Future<WifiStateSnapshot> getWifiState() async => wifi;

  @override
  Future<ActiveSessionState?> getActiveSession() async {
    if (!running) return null;
    final current = session;
    if (current == null) return null;
    final resolvedNetId = resolveAssignedNetworkId(
      current.uuid,
      checkpoint: storedCheckpoint,
      fallbackSessionNetworkId: current.networkId,
    );
    return current.withNetworkId(resolvedNetId);
  }

  @override
  Future<bool> assignSessionNetwork({
    required String sessionUuid,
    required int? networkId,
  }) async {
    final current = session;
    if (!running || current == null || current.uuid != sessionUuid) {
      return false;
    }
    if (storedCheckpoint != null &&
        storedCheckpoint!['uuid'] != null &&
        storedCheckpoint!['uuid'] != sessionUuid) {
      return false;
    }
    if (dropNextAssignment) {
      dropNextAssignment = false;
      return true;
    }

    session = current.withNetworkId(networkId);
    storedActiveAssignment = {
      'uuid': sessionUuid,
      'networkId': networkId,
    };
    if (storedCheckpoint != null && storedCheckpoint!['uuid'] == sessionUuid) {
      storedCheckpoint!['networkId'] = networkId;
    }
    classificationCancelled = true;
    return true;
  }

  @override
  Future<bool> splitActiveSession() async {
    splitCalls++;
    if (!running || session == null) return false;

    final currentPeriod = session!.connectionPeriodId ?? _nextPeriodId();

    // Mirrors the native service: the final delta is captured once and a
    // segment without traffic is dropped instead of recorded.
    if (session!.totalBytes > 0) {
      if (!_finalizeCurrentSegment()) return false;
    } else {
      final oldUuid = session!.uuid;
      storedCheckpoint = null;
      if (storedActiveAssignment?['uuid'] == oldUuid) {
        storedActiveAssignment = null;
      }
      session = null;
    }

    _beginNewSegment(periodId: currentPeriod);
    return true;
  }

  @override
  Future<bool> recoverStaleSession() async {
    recoverCalls++;
    if (running) return false;

    final cp = storedCheckpoint;
    if (cp == null) return false;

    final uuid = (cp['uuid'] as String?) ?? '';
    final startMs = (cp['startTimeMs'] as int?) ?? 0;
    if (uuid.isEmpty || startMs <= 0) {
      storedCheckpoint = null;
      if (storedActiveAssignment?['uuid'] == uuid) {
        storedActiveAssignment = null;
      }
      return false;
    }

    final rawLastMs = cp['lastCheckpointMs'] as int?;
    final hasValidLastMs =
        rawLastMs != null && rawLastMs >= startMs && rawLastMs > 0;
    final endMs = hasValidLastMs ? rawLastMs : startMs;
    final download = ((cp['accumulatedDownload'] as int?) ?? 0).clamp(0, 1 << 62);
    final upload = ((cp['accumulatedUpload'] as int?) ?? 0).clamp(0, 1 << 62);
    final baseRx = (cp['baselineRx'] as int?) ?? -1;
    final baseTx = (cp['baselineTx'] as int?) ?? -1;
    final resolvedNetId = resolveAssignedNetworkId(uuid, checkpoint: cp);

    final interruptedEntry = <String, dynamic>{
      'uuid': uuid,
      'networkName': (cp['networkName'] as String?) ?? 'Wi-Fi',
      'startTimeMs': startMs,
      'endTimeMs': endMs,
      'durationSeconds': ((endMs - startMs) ~/ 1000).clamp(0, 1 << 30),
      'downloadBytes': download,
      'uploadBytes': upload,
      'totalBytes': download + upload,
      'networkId': resolvedNetId,
      'periodId': (cp['periodId'] as String?) ?? '',
    };

    final recoveryMs = _clock.millisecondsSinceEpoch;
    final cpBootCount = cp['bootCount'] as int?;
    final cpElapsedMs = cp['checkpointElapsedRealtimeMs'] as int?;

    final sameBootProven = cpBootCount != null &&
        cpBootCount >= 0 &&
        bootCount >= 0 &&
        cpBootCount == bootCount &&
        cpElapsedMs != null &&
        cpElapsedMs > 0 &&
        elapsedRealtimeMs >= cpElapsedMs;

    final wallGapMs = hasValidLastMs ? (recoveryMs - rawLastMs) : -1;
    final monoGapMs = sameBootProven ? (elapsedRealtimeMs - cpElapsedMs) : -1;
    final clockConsistent = hasValidLastMs &&
        wallGapMs >= 0 &&
        monoGapMs >= 0 &&
        (wallGapMs - monoGapMs).abs() <= maxClockDriftMs;

    final sameReportingDay = hasValidLastMs &&
        recoveryMs < firstCairoMidnightAfterMs(rawLastMs);

    Map<String, dynamic>? recoveredEntry;
    if (sameBootProven &&
        clockConsistent &&
        sameReportingDay &&
        baseRx >= 0 &&
        baseTx >= 0 &&
        wlanRxBytes >= 0 &&
        wlanTxBytes >= 0) {
      final deltaRx = wlanRxBytes - baseRx;
      final deltaTx = wlanTxBytes - baseTx;

      if (deltaRx >= 0 && deltaTx >= 0 && (deltaRx + deltaTx) > 0) {
        final durationSeconds =
            (monoGapMs ~/ 1000) < 1 ? 1 : (monoGapMs ~/ 1000);
        final maxAllowed =
            50 * 1024 * 1024 + durationSeconds * 150 * 1024 * 1024;
        if (deltaRx <= maxAllowed && deltaTx <= maxAllowed) {
          recoveredEntry = <String, dynamic>{
            'uuid': '${uuid}_recovered',
            'networkName': 'Unassigned (Recovered)',
            'startTimeMs': rawLastMs,
            'endTimeMs': recoveryMs,
            'durationSeconds': durationSeconds,
            'downloadBytes': deltaRx,
            'uploadBytes': deltaTx,
            'totalBytes': deltaRx + deltaTx,
            'networkId': null, // Strictly Unassigned
            'periodId': '', // Detached from pre-interruption period
          };
        }
      }
    }

    // Atomic commit simulation: if queue write fails, checkpoint stays intact.
    if (failNextQueueCommit) {
      failNextQueueCommit = false;
      return false;
    }

    final existingUuids = pending.map((e) => e['uuid'] as String?).toSet();
    if (!existingUuids.contains(uuid)) {
      pending.add(interruptedEntry);
    }
    if (recoveredEntry != null) {
      final recUuid = recoveredEntry['uuid'] as String;
      if (!existingUuids.contains(recUuid)) {
        pending.add(recoveredEntry);
      }
    }

    storedCheckpoint = null;
    if (storedActiveAssignment == null ||
        storedActiveAssignment!['uuid'] == uuid) {
      storedActiveAssignment = null;
    }
    return true;
  }

  LocationPermissionStatus locationPermission = LocationPermissionStatus.allowed;
  int requestLocationPermissionCalls = 0;
  int openLocationSettingsCalls = 0;
  bool? lastLocationSettingsMode;

  @override
  Future<bool> ensurePermissions() async => true;

  @override
  Future<LocationPermissionStatus> getLocationPermissionStatus() async =>
      locationPermission;

  @override
  Future<LocationPermissionStatus> requestLocationPermission() async {
    requestLocationPermissionCalls++;
    return locationPermission;
  }

  @override
  Future<bool> openLocationSettings({bool locationServices = false}) async {
    openLocationSettingsCalls++;
    lastLocationSettingsMode = locationServices;
    return true;
  }

  @override
  Future<bool> setSavedNetworks(List<SavedNetworkRef> networks) async {
    savedNetworks = List.from(networks);
    return true;
  }

  @override
  Future<Map<String, dynamic>?> consumeUiAction() async {
    final action = nextUiAction;
    nextUiAction = null;
    return action;
  }

  @override
  Future<void> cancelClassificationNotification() async {
    classificationCancelled = true;
  }

  @override
  Future<List<Map<String, dynamic>>> getRawPendingSessions() async {
    return List<Map<String, dynamic>>.from(pending);
  }

  @override
  Future<int> removePendingSessions(List<String> uuids) async {
    final before = pending.length;
    pending.removeWhere((e) => uuids.contains(e['uuid']));
    return before - pending.length;
  }

  Future<int> syncPendingSessions(SessionsRepository sessionsRepo) async {
    syncCalls++;
    if (pending.isEmpty) return 0;

    final batch = List<Map<String, dynamic>>.from(pending);
    final result = await sessionsRepo.importPendingEntries(batch);
    pending.removeWhere((e) => result.processedUuids.contains(e['uuid']));
    return result.imported;
  }

  // ── Unified assignment lookup (mirrors TrafficMonitoringService) ─────────

  int? resolveAssignedNetworkId(
    String uuid, {
    Map<String, dynamic>? checkpoint,
    int? fallbackSessionNetworkId,
  }) {
    if (uuid.isEmpty) return null;
    final active = storedActiveAssignment;
    if (active != null && active['uuid'] == uuid) {
      return active['networkId'] as int?;
    }
    final cp = checkpoint ?? storedCheckpoint;
    if (cp != null && cp['uuid'] == uuid) {
      return cp['networkId'] as int?;
    }
    return fallbackSessionNetworkId;
  }

  /// Epoch-ms of the first Africa/Cairo (UTC+2) midnight strictly after [epochMs].
  static int firstCairoMidnightAfterMs(int epochMs) {
    final cairoTime =
        DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true)
            .add(const Duration(hours: 2));
    final nextCairoMidnight =
        DateTime.utc(cairoTime.year, cairoTime.month, cairoTime.day + 1);
    return nextCairoMidnight
        .subtract(const Duration(hours: 2))
        .millisecondsSinceEpoch;
  }

  // ── Internals (mirror the native service) ────────────────────────────────

  void _beginNewSegment({required String periodId}) {
    final uuid = _nextUuid();
    if (countersAvailable && wlanRxBytes >= 0 && wlanTxBytes >= 0) {
      _baselineRx = wlanRxBytes;
      _baselineTx = wlanTxBytes;
      _hasValidBaseline = true;
    } else {
      _baselineRx = -1;
      _baselineTx = -1;
      _hasValidBaseline = false;
    }
    session = ActiveSessionState(
      uuid: uuid,
      startTime: _clock,
      accumulatedDownload: 0,
      accumulatedUpload: 0,
      ssid: wifi.ssid,
      connectionPeriodId: periodId,
    );
    _writeCheckpoint();
  }

  void _writeCheckpoint() {
    final current = session;
    if (!running || current == null) return;
    final resolvedNetId = resolveAssignedNetworkId(
      current.uuid,
      checkpoint: storedCheckpoint,
      fallbackSessionNetworkId: current.networkId,
    );
    storedCheckpoint = <String, dynamic>{
      'uuid': current.uuid,
      'networkName': 'Wi-Fi',
      'startTimeMs': current.startTime.millisecondsSinceEpoch,
      'lastCheckpointMs': _clock.millisecondsSinceEpoch,
      'checkpointElapsedRealtimeMs': elapsedRealtimeMs,
      'bootCount': bootCount,
      'accumulatedDownload': current.accumulatedDownload,
      'accumulatedUpload': current.accumulatedUpload,
      'baselineRx': _baselineRx,
      'baselineTx': _baselineTx,
      'networkId': resolvedNetId,
      'ssid': current.ssid,
      'periodId': current.connectionPeriodId ?? '',
    };
  }

  /// Moves the live segment into the pending queue atomically with checkpoint
  /// cleanup, mirroring native `finalizeCurrentSession()`.
  bool _finalizeCurrentSegment() {
    final current = session;
    if (current == null) return true;

    if (failNextQueueCommit) {
      failNextQueueCommit = false;
      return false;
    }

    final endMs = _clock.millisecondsSinceEpoch <
            current.startTime.millisecondsSinceEpoch
        ? current.startTime.millisecondsSinceEpoch
        : _clock.millisecondsSinceEpoch;
    final resolvedNetId = resolveAssignedNetworkId(
      current.uuid,
      checkpoint: storedCheckpoint,
      fallbackSessionNetworkId: current.networkId,
    );

    final alreadyQueued = pending.any((e) => e['uuid'] == current.uuid);
    if (!alreadyQueued) {
      pending.add({
        'uuid': current.uuid,
        'networkName': 'Wi-Fi',
        'startTimeMs': current.startTime.millisecondsSinceEpoch,
        'endTimeMs': endMs,
        'durationSeconds':
            (endMs - current.startTime.millisecondsSinceEpoch) ~/ 1000,
        'downloadBytes': current.accumulatedDownload,
        'uploadBytes': current.accumulatedUpload,
        'totalBytes': current.totalBytes,
        'networkId': resolvedNetId,
        'periodId': current.connectionPeriodId ?? '',
      });
    }

    if (storedCheckpoint?['uuid'] == current.uuid) {
      storedCheckpoint = null;
    }
    if (storedActiveAssignment?['uuid'] == current.uuid) {
      storedActiveAssignment = null;
    }
    session = null;
    return true;
  }

  // ── Test simulation helpers ──────────────────────────────────────────────

  /// Simulates a raw `takeSample()` poll with explicit [rxBytes] / [txBytes]
  /// values and [available] flag, mirroring native independent RX/TX reset
  /// handling and REL-02 availability rules.
  void sampleCounters({
    required int rxBytes,
    required int txBytes,
    bool available = true,
    Duration sampleElapsed = const Duration(seconds: 3),
  }) {
    elapsedRealtimeMs += sampleElapsed.inMilliseconds;
    _clock = _clock.add(sampleElapsed);
    countersAvailable = available;
    wlanRxBytes = rxBytes;
    wlanTxBytes = txBytes;

    final current = session;
    if (!running || current == null) return;

    if (!available || rxBytes < 0 || txBytes < 0) {
      _baselineRx = -1;
      _baselineTx = -1;
      _hasValidBaseline = false;
      _writeCheckpoint();
      return;
    }

    if (!_hasValidBaseline || _baselineRx < 0 || _baselineTx < 0) {
      _baselineRx = rxBytes;
      _baselineTx = txBytes;
      _hasValidBaseline = true;
      _writeCheckpoint();
      return;
    }

    final deltaRx = rxBytes - _baselineRx;
    final deltaTx = txBytes - _baselineTx;

    final nextDownload =
        current.accumulatedDownload + (deltaRx >= 0 ? deltaRx : 0);
    final nextUpload = current.accumulatedUpload + (deltaTx >= 0 ? deltaTx : 0);
    _baselineRx = rxBytes;
    _baselineTx = txBytes;

    session = ActiveSessionState(
      uuid: current.uuid,
      startTime: current.startTime,
      accumulatedDownload: nextDownload,
      accumulatedUpload: nextUpload,
      networkId: current.networkId,
      ssid: current.ssid,
      connectionPeriodId: current.connectionPeriodId,
    );
    _writeCheckpoint();
  }

  /// Adds traffic to the live segment (as the native sampler would) and
  /// advances both interface counters and checkpoint timestamps.
  void addTraffic({
    int download = 0,
    int upload = 0,
    Duration sampleElapsed = const Duration(seconds: 3),
  }) {
    wlanRxBytes += download;
    wlanTxBytes += upload;
    elapsedRealtimeMs += sampleElapsed.inMilliseconds;
    _clock = _clock.add(sampleElapsed);

    final current = session;
    if (current == null) return;
    if (!countersAvailable || wlanRxBytes < 0 || wlanTxBytes < 0) {
      // Invalidate baseline on unavailable reading; never accumulate.
      _baselineRx = -1;
      _baselineTx = -1;
      _hasValidBaseline = false;
      _writeCheckpoint();
      return;
    }
    if (!_hasValidBaseline || _baselineRx < 0 || _baselineTx < 0) {
      // First valid reading after unavailability: establish fresh baseline
      // without fabricating a delta.
      _baselineRx = wlanRxBytes;
      _baselineTx = wlanTxBytes;
      _hasValidBaseline = true;
      _writeCheckpoint();
      return;
    }
    _baselineRx = wlanRxBytes;
    _baselineTx = wlanTxBytes;
    session = ActiveSessionState(
      uuid: current.uuid,
      startTime: current.startTime,
      accumulatedDownload: current.accumulatedDownload + download,
      accumulatedUpload: current.accumulatedUpload + upload,
      networkId: current.networkId,
      ssid: current.ssid,
      connectionPeriodId: current.connectionPeriodId,
    );
    _writeCheckpoint();
  }

  /// Simulates an abrupt kernel OOM / SIGKILL process death: in-memory state
  /// vanishes without running `onDestroy`, leaving `storedCheckpoint` and
  /// `storedActiveAssignment` on disk.
  void simulateProcessDeath() {
    running = false;
    session = null;
  }

  /// Advances time and `wlan0` counters while the monitoring service is dead.
  void simulateUnmonitoredGap({
    required Duration monotonicElapsed,
    Duration? wallClockElapsed,
    int gapDownloadBytes = 0,
    int gapUploadBytes = 0,
  }) {
    elapsedRealtimeMs += monotonicElapsed.inMilliseconds;
    _clock = _clock.add(wallClockElapsed ?? monotonicElapsed);
    wlanRxBytes += gapDownloadBytes;
    wlanTxBytes += gapUploadBytes;
  }

  /// Simulates a device reboot during an outage: increments [bootCount] and
  /// resets monotonic clock and `wlan0` counters to post-boot values.
  void simulateDeviceReboot({
    Duration wallDowntime = const Duration(minutes: 2),
    int postBootElapsedMs = 15000,
    int postBootRxBytes = 0,
    int postBootTxBytes = 0,
  }) {
    bootCount++;
    _clock = _clock.add(wallDowntime);
    elapsedRealtimeMs = postBootElapsedMs;
    wlanRxBytes = postBootRxBytes;
    wlanTxBytes = postBootTxBytes;
  }

  /// Simulates Android `START_STICKY` (`onStartCommand(intent = null)`):
  /// never resumes a prior session; recovers any stale checkpoint safely and
  /// starts a fresh unassigned segment with re-anchored baselines.
  Future<void> simulateStickyRestart() async {
    if (running) return;
    await recoverStaleSession();
    running = true;
    if (wifi.connected) {
      _beginNewSegment(periodId: _nextPeriodId());
    } else {
      session = null;
      storedCheckpoint = null;
    }
  }

  /// Last non-null SSID of the current connection (native `lastKnownSsid`).
  String? _lastKnownSsid;

  /// Simulates a Wi-Fi state change and the native auto-split behavior.
  void setWifi({
    required bool connected,
    String? ssid,
    bool nativeAutoSplit = true,
  }) {
    final wasConnected = wifi.connected;
    final changed = wasConnected != connected || wifi.ssid != ssid;

    final newConnection = connected && !wasConnected;
    final ssidChanged = connected &&
        !newConnection &&
        ssid != null &&
        _lastKnownSsid != null &&
        ssid != _lastKnownSsid;
    final identityChanged =
        changed && (!connected || newConnection || ssidChanged);

    wifi = WifiStateSnapshot(connected: connected, ssid: ssid);
    if (ssid != null) _lastKnownSsid = ssid;
    if (!connected) _lastKnownSsid = null;
    if (!changed) return;

    final current = session;
    if (nativeAutoSplit && running && current != null && identityChanged) {
      splitActiveSession();
    }

    // The native checkpoint records the latest detected SSID.
    final updated = session;
    if (updated != null) {
      session = ActiveSessionState(
        uuid: updated.uuid,
        startTime: updated.startTime,
        accumulatedDownload: updated.accumulatedDownload,
        accumulatedUpload: updated.accumulatedUpload,
        networkId: updated.networkId,
        ssid: ssid,
        connectionPeriodId: updated.connectionPeriodId,
      );
      _writeCheckpoint();
    }
  }

  /// JSON payload used by MethodChannel-level tests.
  String pendingJson() => jsonEncode(pending);
}
