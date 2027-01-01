import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/date_filter.dart';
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
  }) : _sessionsRepository = sessionsRepository,
       _networksRepository = networksRepository,
       _reassignmentRepository = reassignmentRepository,
       super(const SessionsState());

  final SessionsRepository _sessionsRepository;
  final NetworksRepository _networksRepository;
  final ReassignmentRepository _reassignmentRepository;
  bool _disposed = false;
  int _fetchVersion = 0;

  // ── Loading ────────────────────────────────────────────────────────────────

  /// Restores the screen: filter options first, then the first list load.
  Future<void> initialize() async {
    await _loadNetworks();
    await fetch();
  }

  /// Refreshes both network filter options and the session list (used by
  /// Retry and pull-to-refresh so recovery also restores failed networks).
  Future<void> retry() async {
    await _loadNetworks();
    await fetch();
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
  /// Ingests any pending native sessions before querying to ensure up-to-date data.
  /// Never throws: a failure is reported through [SessionsState.errorMessage]
  /// so the screen keeps showing its retry affordance.
  Future<void> fetch() async {
    if (_disposed) return;

    final fetchVersion = ++_fetchVersion;
    emit(state.copyWith(isLoading: true, clearErrorMessage: true));

    try {
      // Ingest pending native sessions first so completed sessions are visible.
      try {
        await _sessionsRepository.syncPendingSessions();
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

      // Clean up selections that no longer exist or are no longer Unassigned
      // (business rule: only Unassigned sessions can be reassigned).
      final unassignedIds = {
        for (final item in results)
          if (item.session.networkId == null) item.session.id,
      };

      emit(
        state.copyWith(
          sessions: results,
          isLoading: false,
          clearErrorMessage: true,
          selectedSessionIds: state.selectedSessionIds
              .where(unassignedIds.contains)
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

  /// Marks [sessionId] as selected or not (checkbox on an Unassigned card).
  void setSessionSelected(int sessionId, bool selected) {
    if (_disposed) return;
    final next = Set<int>.of(state.selectedSessionIds);
    if (selected) {
      next.add(sessionId);
    } else {
      next.remove(sessionId);
    }
    emit(state.copyWith(selectedSessionIds: next));
  }

  /// Toggles the selection when an Unassigned card is tapped while the
  /// selection is active.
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
  ///
  /// Returns the number of restored sessions, or null when an undo is already
  /// running — the SnackBar action ignores that tap instead of queueing a
  /// second undo. Repository failures propagate so the caller can surface
  /// them; the list is only refreshed when the undo itself succeeded.
  Future<int?> undo(int operationId) async {
    if (_disposed || state.isUndoing) return null;

    emit(state.copyWith(isUndoing: true));
    try {
      final restored = await _reassignmentRepository.undoOperation(operationId);
      await fetch();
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
