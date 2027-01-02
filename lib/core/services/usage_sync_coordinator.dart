import 'package:flutter/foundation.dart';

import '../../features/alerts/domain/usecases/daily_usage_alert_engine.dart';
import '../../features/sessions/data/repositories/sessions_repository.dart';

/// Centralizes pending native session ingestion, daily alert reconciliation,
/// and cross-screen usage invalidation (UX-05, UX-06, UX-22).
///
/// Every entry point that syncs completed native sessions (Dashboard launch/
/// resume, monitoring transitions, notification actions, and History refresh)
/// goes through [syncPendingAndReconcile] so alerts are always reconciled
/// consistently and open views stay fresh.
class UsageSyncCoordinator extends ChangeNotifier {
  final SessionsRepository _sessionsRepository;
  final DailyUsageAlertEngine? _alertEngine;

  int _revision = 0;

  UsageSyncCoordinator({
    required SessionsRepository sessionsRepository,
    DailyUsageAlertEngine? alertEngine,
  })  : _sessionsRepository = sessionsRepository,
        _alertEngine = alertEngine;

  /// Monotonically increasing counter bumped whenever persisted usage or
  /// session classification data changes.
  int get revision => _revision;

  /// Signals listeners (Dashboard Overview, Daily Alerts, History, and Usage
  /// Analysis) that stored usage or classification data changed.
  void notifyUsageChanged() {
    _revision++;
    notifyListeners();
  }

  /// Ingests pending native sessions and reconciles daily usage alerts.
  ///
  /// Callers with a custom ingestion delegate (such as [MonitoringRepository])
  /// can pass [syncSessions]; otherwise [_sessionsRepository.syncPendingSessions]
  /// is used directly. Alert evaluation always runs (even if zero new sessions
  /// were imported or ingestion threw) so existing usage and retried deliveries
  /// are reconciled consistently.
  Future<int> syncPendingAndReconcile({
    Future<int> Function()? syncSessions,
    DateTime? referenceTime,
    bool notifyIfUnchanged = false,
  }) async {
    int imported = 0;
    Object? syncError;
    StackTrace? syncStack;

    try {
      imported = await (syncSessions != null
          ? syncSessions()
          : _sessionsRepository.syncPendingSessions());
    } catch (e, st) {
      syncError = e;
      syncStack = st;
      debugPrint('Pending session sync failed during reconciliation: $e');
    }

    try {
      await _alertEngine?.evaluate(referenceTime: referenceTime);
    } catch (e) {
      debugPrint('Daily alert reconciliation failed (non-fatal): $e');
    }

    if (imported > 0 || notifyIfUnchanged) {
      notifyUsageChanged();
    }

    if (syncError != null) {
      Error.throwWithStackTrace(syncError, syncStack!);
    }
    return imported;
  }
}
