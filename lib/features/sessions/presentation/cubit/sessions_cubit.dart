import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/usage_sync_coordinator.dart';
import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/date_filter.dart';
import '../../../../features/alerts/domain/usecases/daily_usage_alert_engine.dart';
import '../../../../features/networks/data/repositories/networks_repository.dart';
import '../../../../features/sessions/data/repositories/reassignment_repository.dart';
import '../../data/repositories/sessions_repository.dart';
import 'sessions_state.dart';

/// Owns the state of the Sessions feature: the History filters, the session
/// list they select, the loading/error flags, the Unassigned multi-select and
/// the reassignment undo guard.
class SessionsCubit extends Cubit<SessionsState> {
  SessionsCubit({
    required SessionsRepository sessionsRepository,
    required NetworksRepository networksRepository,
    required ReassignmentRepository reassignmentRepository,
    DailyUsageAlertEngine? alertEngine,
    UsageSyncCoordinator? syncCoordinator,
  })  : _sessionsRepository = sessionsRepository,
        _networksRepository = networksRepository,
        _reassignmentRepository = reassignmentRepository,
        _alertEngine = alertEngine,
        _syncCoordinator = syncCoordinator,
        super(const SessionsState());

  final SessionsRepository _sessionsRepository;
  final NetworksRepository _networksRepository;
  final ReassignmentRepository _reassignmentRepository;
  final DailyUsageAlertEngine? _alertEngine;
  final UsageSyncCoordinator? _syncCoordinator;

  bool _disposed = false;
  bool _hasLoadedOnce = false;
  int _fetchVersion = 0;

  // ── Loading ────────────────────────────────────────────────────────────────

  /// Restores the screen: filter options first, then the first list load.
  Future<void> initialize() async {
    await _loadNetworks();
    await fetch();
  }

  /// Refreshes both network filter options and the session list (used by
  /// Retry and pull-to-refresh so recovery also restores failed networks).
  Future<void> retry() => refresh(silent: false);

  /// Reloads networks and sessions when the tab becomes visible or the user
  /// triggers pull-to-refresh / retry (UX-06).
  Future<void> refresh({bool silent = true}) async {
    await _loadNetworks();
    await fetch(silent: silent);
  }

  /// Reloads the network filter options. Best-effort: on failure the filter
  /// simply falls back to "All networks".
  Future<void> _loadNetworks() async {
    try {
      final networks = await _networksRepository.getAllNetworks();
      if (!_disposed) emit(state.copyWith(networks: networks));
    } catch (e, st) {
      debugPrint('Loading networks for history failed: $e\n$st');
    }
  }

  /// Runs the current filters against the repository and refreshes the list.
  ///
  /// Ingests any pending native sessions and reconciles daily usage alerts via
  /// the centralized sync path before querying (UX-05 / UX-22).
  /// When [silent] is true and data has already loaded without error, retains
  /// existing sessions on screen to avoid blank loading flicker (UX-06).
  Future<void> fetch({bool silent = false}) async {
    if (_disposed) return;

    final fetchVersion = ++_fetchVersion;
    final showLoading = !silent || !_hasLoadedOnce || state.errorMessage != null;
    if (showLoading) {
      emit(state.copyWith(isLoading: true, clearErrorMessage: true));
    }

    try {
      // Centralized pending-session ingestion + daily alert reconciliation (UX-22).
      try {
        if (_syncCoordinator != null) {
          await _syncCoordinator.syncPendingAndReconcile();
        } else {
          await _sessionsRepository.syncPendingSessions();
          try {
            await _alertEngine?.evaluate();
          } catch (e) {
            debugPrint('Alert reconciliation during fetch failed (non-fatal): $e');
          }
        }
      } catch (e, st) {
        debugPrint(
          'Syncing pending sessions during fetch failed (non-fatal): $e\n$st',
        );
      }

      if (_disposed || fetchVersion != _fetchVersion) return;

      final (startDate, endDate) = state.dateFilter.toDateRange();
      final isUnassigned =
          state.selectedNetworkId == SessionsState.unassignedNetworkValue;
      final results = await _sessionsRepository.getSessionsWithNetworks(
        networkId: isUnassigned ? null : state.selectedNetworkId,
        unassignedOnly: isUnassigned,
        startDate: startDate,
        endDate: endDate,
      );
      if (_disposed || fetchVersion != _fetchVersion) return;

      _hasLoadedOnce = true;

      // Clean up selections that no longer exist or are not eligible for
      // reassignment (PD-01 / UX-01: only Measured Unassigned records can be
      // reassigned; Recovered and Manual records are excluded).
      final assignableIds = {
        for (final item in results)
          if (item.canReassign) item.session.id,
      };

      emit(
        state.copyWith(
          sessions: results,
          isLoading: false,
          clearErrorMessage: true,
          selectedSessionIds: state.selectedSessionIds
              .where(assignableIds.contains)
              .toSet(),
        ),
      );
    } catch (e, st) {
      debugPrint('Loading sessions failed: $e\n$st');
      if (_disposed || fetchVersion != _fetchVersion) return;
      final detail = '$e'.trim();
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to load sessions. Pull down to retry.',
          errorCode: AppErrorCode.sessionsLoadFailed,
          errorDetail: detail.isEmpty ? e.runtimeType.toString() : detail,
        ),
      );
    }
  }

  // ── Filters ────────────────────────────────────────────────────────────────

  /// Applies the network filter (null = All networks) and refreshes.
  Future<void> changeNetworkFilter(int? networkId) async {
    if (_disposed) return;
    emit(
      state.copyWith(
        selectedNetworkId: networkId,
        clearSelectedNetworkId: networkId == null,
      ),
    );
    await fetch();
  }

  /// Applies the period filter and refreshes.
  Future<void> changeDateFilter(DateFilterValue dateFilter) async {
    if (_disposed) return;
    emit(state.copyWith(dateFilter: dateFilter));
    await fetch();
  }

  /// Restores the default filters (All networks / All time) and refreshes.
  Future<void> resetFilters() async {
    if (_disposed) return;
    emit(
      state.copyWith(
        clearSelectedNetworkId: true,
        dateFilter: const DateFilterValue(type: DateFilterType.allTime),
      ),
    );
    await fetch();
  }

  // ── Reassignment selection ─────────────────────────────────────────────────

  /// Marks [sessionId] as selected or not (checkbox on a Measured Unassigned
  /// card). Rejects selecting Recovered or Manual records (UX-01).
  void setSessionSelected(int sessionId, bool selected) {
    if (_disposed) return;
    if (selected) {
      final matching = state.sessions
          .where((item) => item.session.id == sessionId)
          .firstOrNull;
      if (matching != null && !matching.canReassign) {
        return;
      }
    }
    final next = Set<int>.of(state.selectedSessionIds);
    if (selected) {
      next.add(sessionId);
    } else {
      next.remove(sessionId);
    }
    emit(state.copyWith(selectedSessionIds: next));
  }

  /// Toggles the selection when an assignable card is tapped while multi-select
  /// is active.
  void toggleSessionSelected(int sessionId) {
    setSessionSelected(
      sessionId,
      !state.selectedSessionIds.contains(sessionId),
    );
  }

  /// Clears the selection (used by the banner's "Clear" action).
  void clearSelection() {
    if (_disposed || state.selectedSessionIds.isEmpty) return;
    emit(state.copyWith(selectedSessionIds: const {}));
  }

  // ── Undo ───────────────────────────────────────────────────────────────────

  /// Undoes the reassignment [operationId] and refreshes the list.
  Future<int?> undo(int operationId) async {
    if (_disposed || state.isUndoing) return null;

    emit(state.copyWith(isUndoing: true));
    try {
      final restored = await _reassignmentRepository.undoOperation(operationId);
      _syncCoordinator?.notifyUsageChanged();
      await fetch(silent: true);
      return restored;
    } finally {
      if (!_disposed) emit(state.copyWith(isUndoing: false));
    }
  }

  @override
  Future<void> close() {
    _disposed = true;
    return super.close();
  }
}
