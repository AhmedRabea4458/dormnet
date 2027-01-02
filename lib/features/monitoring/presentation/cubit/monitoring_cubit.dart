import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/usage_sync_coordinator.dart';
import '../../../../core/services/wifi_traffic_service.dart';
import '../../../../features/alerts/domain/usecases/daily_usage_alert_engine.dart';
import '../../../../core/utils/app_error_code.dart';
import '../../../../features/sessions/data/repositories/sessions_repository.dart';
import '../../domain/entities/active_session_state.dart';
import '../../domain/entities/traffic_snapshot.dart';
import '../../domain/repositories/monitoring_repository.dart';
import 'monitoring_state.dart';

/// Owns the monitoring lifecycle for the UI.
class MonitoringCubit extends Cubit<MonitoringState> {
  final MonitoringRepository repository;
  final SessionsRepository sessionsRepository;
  final DailyUsageAlertEngine? alertEngine;
  final UsageSyncCoordinator? syncCoordinator;

  Timer? _timer;
  Timer? _wifiTimer;

  // ── Lifecycle guards: no overlapping work, no conflicting operations ─────
  bool _initializing = false;
  bool _starting = false;
  bool _stopping = false;
  bool _ticking = false;

  /// Set while an explicit classification decision takes place, so periodic
  /// ticks do not overwrite an in-flight segment transition.
  bool _externalUpdateInProgress = false;

  bool _disposed = false;

  MonitoringCubit({
    required this.repository,
    required this.sessionsRepository,
    this.alertEngine,
    this.syncCoordinator,
  }) : super(const MonitoringState());

  /// True while the 1-second poller is running. Exposed so tests can verify
  /// that repeated restores never create duplicate timers.
  @visibleForTesting
  bool get hasTicker => _timer != null;

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  /// Initializes and restores monitoring state when the Dashboard opens.
  Future<void> initialize() async {
    if (_initializing || _disposed) return;

    _initializing = true;
    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      _wifiTimer ??= Timer.periodic(
        const Duration(seconds: 2),
        (_) => _pollWifi(),
      );
      await refresh();
    } finally {
      _initializing = false;
      if (!_disposed) {
        emit(state.copyWith(isLoading: false));
      }
    }
  }

  /// Re-reads the native monitoring state (call on app resume).
  Future<void> refresh() async {
    if (_disposed || _ticking || _starting || _stopping) return;

    try {
      await _loadWifi();

      final isRunning = await repository.isMonitoringServiceRunning();

      if (!isRunning) {
        try {
          await repository.recoverStaleSession();
        } catch (_) {}

        await _syncPending();
        _stopTicker();

        emit(state.copyWith(
          status: MonitoringStatus.inactive,
          elapsed: Duration.zero,
          clearActiveSession: true,
          clearSnapshot: true,
          clearError: true,
        ));
        return;
      }

      final session = await repository.getActiveSession();
      if (session == null) {
        emit(state.copyWith(
          status: MonitoringStatus.connectionLost,
          clearError: true,
        ));
        _startTicker();
        await _syncPending();
        return;
      }

      final snapshot = await _snapshotOrNull();

      emit(state.copyWith(
        status: MonitoringStatus.active,
        snapshot: snapshot,
        activeSession: session,
        elapsed: DateTime.now().difference(session.startTime),
        clearError: true,
      ));

      _startTicker();
      await _syncPending();
      await _consumeUiAction();
    } catch (e) {
      _emitError(e);
    }
  }

  /// Starts monitoring.
  Future<bool> startMonitoring({int? networkId}) async {
    if (_disposed || _starting || _stopping || state.isMonitoring) return false;

    await _loadWifi();
    if (!state.wifiConnected) {
      return false;
    }

    _starting = true;
    emit(state.copyWith(isStarting: true, clearError: true));

    try {
      try {
        await repository.ensurePermissions();
      } catch (_) {}

      final started = await repository.startMonitoringService();

      if (!started) {
        emit(state.copyWith(
          isStarting: false,
          status: MonitoringStatus.error,
          errorMessage: 'Monitoring service did not start.',
          errorCode: AppErrorCode.monitoringStartFailed,
        ));
        return false;
      }

      var session = await _awaitActiveSession();

      if (session == null) {
        try {
          await repository.stopMonitoringService();
        } catch (_) {}

        await _loadWifi();
        if (!state.wifiConnected) {
          _starting = false;
          emit(state.copyWith(isStarting: false));
          return false;
        }

        emit(state.copyWith(
          isStarting: false,
          status: MonitoringStatus.error,
          errorMessage: 'Monitoring service did not report an active session.',
          errorCode: AppErrorCode.monitoringNoActiveSession,
        ));
        return false;
      }

      if (networkId != null) {
        final applied = await repository.assignSessionNetwork(
          sessionUuid: session.uuid,
          networkId: networkId,
        );
        final confirmed = await repository.getActiveSession();
        if (confirmed != null) {
          session = confirmed;
        } else if (applied) {
          session = session.withNetworkId(networkId);
        }
      }

      final snapshot = await _snapshotOrNull();
      await _loadWifi();

      emit(state.copyWith(
        status: MonitoringStatus.active,
        isStarting: false,
        snapshot: snapshot,
        activeSession: session,
        elapsed: DateTime.now().difference(session.startTime),
        clearError: true,
      ));

      _startTicker();
      await _syncPending();
      return true;
    } catch (e) {
      if (!_disposed) {
        emit(state.copyWith(
          isStarting: false,
          status: MonitoringStatus.error,
          errorMessage: _errorText(e),
          errorCode: _errorCode(e),
        ));
      }
      return false;
    } finally {
      _starting = false;
    }
  }

  /// Stops monitoring.
  Future<void> stopMonitoring() async {
    if (_disposed || _starting || _stopping || !state.isMonitoring) return;

    _stopping = true;
    _stopTicker();

    emit(state.copyWith(isStopping: true, clearError: true));

    try {
      final stopped = await repository.stopMonitoringService();

      if (!stopped) {
        emit(state.copyWith(
          isStopping: false,
          status: MonitoringStatus.error,
          errorMessage: 'Monitoring service did not stop.',
          errorCode: AppErrorCode.monitoringStopFailed,
        ));
        return;
      }

      for (var i = 0; i < 20; i++) {
        if (!await repository.isMonitoringServiceRunning()) break;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }

      emit(state.copyWith(
        status: MonitoringStatus.inactive,
        isStopping: false,
        elapsed: Duration.zero,
        clearActiveSession: true,
        clearSnapshot: true,
        clearError: true,
      ));

      await _syncPending();
    } catch (e) {
      if (!_disposed) {
        emit(state.copyWith(
          isStopping: false,
          status: MonitoringStatus.error,
          errorMessage: _errorText(e),
          errorCode: _errorCode(e),
        ));
      }
    } finally {
      _stopping = false;
    }
  }

  /// Assigns or reassigns the active segment to a network.
  Future<bool> assignNetwork(int? networkId) async {
    final currentSession = state.activeSession;
    if (_disposed || !state.isMonitoring || currentSession == null) return false;
    if (currentSession.networkId == networkId) return true;
    if (state.isAssigning) return false;

    emit(state.copyWith(isAssigning: true));
    suspendTicking();

    try {
      if (!await repository.splitActiveSession()) return false;

      final next = await repository.getActiveSession();
      if (next == null) {
        await refresh();
        return false;
      }

      final applied = await repository.assignSessionNetwork(
        sessionUuid: next.uuid,
        networkId: networkId,
      );

      final confirmed = await repository.getActiveSession();
      final updated = confirmed ??
          next.withNetworkId(applied ? networkId : next.networkId);

      emit(state.copyWith(
        activeSession: updated,
        elapsed: DateTime.now().difference(updated.startTime),
      ));

      await _syncPending();
      return updated.networkId == networkId;
    } finally {
      resumeTicking();
      if (!_disposed) {
        emit(state.copyWith(isAssigning: false));
      }
    }
  }

  void adoptActiveSession(ActiveSessionState session) {
    if (_disposed || !state.isMonitoring) return;

    emit(state.copyWith(
      activeSession: session,
      elapsed: DateTime.now().difference(session.startTime),
      clearError: true,
    ));
  }

  void resetToIdle() {
    if (_disposed) return;

    _stopTicker();
    emit(const MonitoringState(status: MonitoringStatus.inactive));
  }

  void reportError(String message) {
    if (_disposed || state.status == MonitoringStatus.error) return;

    emit(state.copyWith(
      status: MonitoringStatus.error,
      errorMessage: message,
    ));
  }

  void suspendTicking() => _externalUpdateInProgress = true;

  void resumeTicking() => _externalUpdateInProgress = false;

  void clearPendingAddNetwork() {
    if (_disposed || state.pendingAddNetworkSsid == null) return;
    emit(state.copyWith(clearPendingAddNetworkSsid: true));
  }

  void clearPendingChooseNetwork() {
    if (_disposed || !state.pendingChooseNetwork) return;
    emit(state.copyWith(clearPendingChooseNetwork: true));
  }

  // ── Polling ───────────────────────────────────────────────────────────────

  void _startTicker() {
    if (_disposed || _timer != null) return;

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _tick(),
    );
  }

  void _stopTicker() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    if (_disposed ||
        _ticking ||
        _starting ||
        _stopping ||
        _externalUpdateInProgress ||
        state.isAssigning) {
      return;
    }

    if (!state.isMonitoring) return;

    _ticking = true;

    try {
      final isRunning = await repository.isMonitoringServiceRunning();

      if (!isRunning) {
        _stopTicker();

        emit(state.copyWith(
          status: MonitoringStatus.inactive,
          elapsed: Duration.zero,
          clearActiveSession: true,
          clearSnapshot: true,
          clearError: true,
        ));
        await _syncPending();
        return;
      }

      await _loadWifi();

      final previousUuid = state.activeSession?.uuid;
      final session = await repository.getActiveSession();
      final snapshot = await _snapshotOrNull();

      if (session != null) {
        emit(state.copyWith(
          status: MonitoringStatus.active,
          snapshot: snapshot,
          activeSession: session,
          elapsed: DateTime.now().difference(session.startTime),
          clearError: true,
        ));

        if (previousUuid != null && previousUuid != session.uuid) {
          await _syncPending();
        }
      } else {
        // When session is null while the monitoring service is running (e.g. Wi-Fi
        // disconnected and native split the segment), transition to connectionLost.
        // Keep activeSession, snapshot, and elapsed frozen at their last valid values.
        if (state.status != MonitoringStatus.connectionLost) {
          emit(state.copyWith(
            status: MonitoringStatus.connectionLost,
            clearError: true,
          ));
          await _syncPending();
        }
      }

      await _consumeUiAction();
    } catch (e) {
      _emitError(e);
    } finally {
      _ticking = false;
    }
  }

  Future<void> _pollWifi() async {
    if (_disposed || state.isMonitoring) return;
    await _loadWifi();
  }

  Future<void> _loadWifi() async {
    try {
      final wifi = await repository.getWifiState();
      LocationPermissionStatus locPerm = state.locationPermission;
      if (wifi.connected && !wifi.ssidAvailable) {
        locPerm = await repository.getLocationPermissionStatus();
      } else if (wifi.ssidAvailable) {
        locPerm = LocationPermissionStatus.allowed;
      }
      if (!_disposed &&
          (wifi != state.wifiState || locPerm != state.locationPermission)) {
        emit(state.copyWith(
          wifiState: wifi,
          locationPermission: locPerm,
        ));
      }
    } catch (_) {}
  }

  /// Requests location permission for Wi-Fi SSID reading in context and
  /// immediately refreshes Wi-Fi state so the network name appears without
  /// restarting the app (UX-07).
  Future<LocationPermissionStatus> requestLocationPermission() async {
    final perm = await repository.requestLocationPermission();
    if (!_disposed) {
      emit(state.copyWith(locationPermission: perm));
    }
    await _loadWifi();
    return perm;
  }

  /// Opens Android App Settings or Location Settings for SSID recovery (UX-07).
  Future<bool> openLocationSettings({bool locationServices = false}) {
    return repository.openLocationSettings(locationServices: locationServices);
  }

  Future<void> _consumeUiAction() async {
    try {
      final action = await repository.consumeUiAction();
      if (action == null || _disposed) return;

      switch (action['type']) {
        case 'open_add_network':
          emit(state.copyWith(
            pendingAddNetworkSsid: (action['ssid'] as String?) ?? '',
            notificationPeriodId: action['periodId'] as String?,
          ));
          break;
        case 'open_choose_network':
          emit(state.copyWith(
            pendingChooseNetwork: true,
            notificationPeriodId: action['periodId'] as String?,
          ));
          break;
        case 'network_assigned':
          final refreshed = await repository.getActiveSession();
          if (refreshed != null) {
            emit(state.copyWith(
              activeSession: refreshed,
              elapsed: DateTime.now().difference(refreshed.startTime),
            ));
          }
          await _syncPending();
          break;
        case 'kept_unassigned':
          break;
      }
    } catch (_) {}
  }

  Future<void> _syncPending() async {
    if (syncCoordinator != null) {
      try {
        await syncCoordinator!.syncPendingAndReconcile(
          syncSessions: () => repository.syncPendingSessions(sessionsRepository),
        );
      } catch (_) {}
      return;
    }

    try {
      await repository.syncPendingSessions(sessionsRepository);
    } catch (_) {}
    try {
      await alertEngine?.evaluate();
    } catch (_) {}
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Future<ActiveSessionState?> _awaitActiveSession() async {
    for (var attempt = 0; attempt < 25; attempt++) {
      final session = await repository.getActiveSession();

      if (session != null) return session;

      await Future<void>.delayed(const Duration(milliseconds: 100));
    }

    return null;
  }

  Future<TrafficSnapshot?> _snapshotOrNull() async {
    try {
      return await repository.getSnapshot();
    } catch (_) {
      return const TrafficSnapshot(
        downloadBytes: 0,
        uploadBytes: 0,
        available: false,
      );
    }
  }

  void _emitError(Object e) {
    if (_disposed) return;
    emit(state.copyWith(
      errorMessage: _errorText(e),
      errorCode: _errorCode(e),
    ));
  }

  AppErrorCode _errorCode(Object e) =>
      e is PlatformException
          ? AppErrorCode.monitoringPlatformError
          : AppErrorCode.monitoringUnexpectedError;

  String _errorText(Object e) {
    if (e is PlatformException) {
      return e.message ?? 'Platform error: ${e.code}';
    }
    return 'Unexpected error: $e';
  }

  /// Clears any transient error message.
  void clearError() {
    if (_disposed) return;
    emit(state.copyWith(clearError: true));
  }

  @override
  Future<void> close() {
    _disposed = true;
    _stopTicker();
    _wifiTimer?.cancel();
    _wifiTimer = null;
    return super.close();
  }
}
