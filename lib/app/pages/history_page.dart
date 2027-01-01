import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/services/usage_sync_coordinator.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/reporting_time.dart';
import '../../features/alerts/domain/usecases/daily_usage_alert_engine.dart';
import '../../features/analytics/presentation/widgets/usage_analysis_tab.dart';
import '../../features/networks/data/repositories/networks_repository.dart';
import '../../features/sessions/data/repositories/reassignment_repository.dart';
import '../../features/sessions/data/repositories/sessions_repository.dart';
import '../../features/sessions/presentation/cubit/sessions_cubit.dart';
import '../../features/sessions/presentation/cubit/sessions_state.dart';
import '../../features/sessions/presentation/widgets/classification_changes_sheet.dart';
import '../../features/sessions/presentation/widgets/filter_bar.dart';
import '../../features/sessions/presentation/widgets/manual_entry_sheet.dart';
import '../../features/sessions/presentation/widgets/reassign_sheet.dart';
import '../../features/sessions/presentation/widgets/session_card.dart';
import '../../features/sessions/presentation/widgets/session_details_sheet.dart';
import '../service_locator.dart';

class HistoryPage extends StatefulWidget {
  final SessionsRepository? sessionsRepository;
  final NetworksRepository? networksRepository;
  final ReassignmentRepository? reassignmentRepository;
  final DailyUsageAlertEngine? alertEngine;
  final UsageSyncCoordinator? syncCoordinator;
  final bool isActive;

  /// Optional reference instant for deterministic `Africa/Cairo` Today/Yesterday
  /// group headers in tests (defaults to `DateTime.now()`).
  final DateTime? referenceTime;

  const HistoryPage({
    super.key,
    this.sessionsRepository,
    this.networksRepository,
    this.reassignmentRepository,
    this.alertEngine,
    this.syncCoordinator,
    this.isActive = true,
    this.referenceTime,
  });

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage>
    with SingleTickerProviderStateMixin {
  late final SessionsRepository _sessionsRepo;
  late final NetworksRepository _networksRepo;
  late final ReassignmentRepository _reassignmentRepo;
  UsageSyncCoordinator? _syncCoordinator;

  late final TabController _tabController;
  int _lastSubTabIndex = 0;
  int _analysisRefreshTick = 0;
  bool _pendingExternalRefresh = false;
  bool _suppressCoordinatorEcho = false;

  /// Session list, filters, selection and error state live in the feature
  /// cubit; this screen renders them and forwards user actions.
  late final SessionsCubit _sessionsCubit;
  StreamSubscription<SessionsState>? _sessionsSubscription;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onSubTabChanged);

    _sessionsRepo = widget.sessionsRepository ?? getIt<SessionsRepository>();
    _networksRepo = widget.networksRepository ?? getIt<NetworksRepository>();
    _reassignmentRepo = widget.reassignmentRepository ??
        (getIt.isRegistered<ReassignmentRepository>()
            ? getIt<ReassignmentRepository>()
            : ReassignmentRepository());

    _syncCoordinator = widget.syncCoordinator ??
        (getIt.isRegistered<UsageSyncCoordinator>()
            ? getIt<UsageSyncCoordinator>()
            : null);

    final alertEngine = widget.alertEngine ??
        (getIt.isRegistered<DailyUsageAlertEngine>()
            ? getIt<DailyUsageAlertEngine>()
            : null);

    _sessionsCubit = (widget.sessionsRepository != null ||
            widget.networksRepository != null ||
            widget.reassignmentRepository != null ||
            widget.alertEngine != null ||
            widget.syncCoordinator != null)
        ? SessionsCubit(
            sessionsRepository: _sessionsRepo,
            networksRepository: _networksRepo,
            reassignmentRepository: _reassignmentRepo,
            alertEngine: alertEngine,
            syncCoordinator: _syncCoordinator,
          )
        : getIt<SessionsCubit>();
    _sessionsSubscription = _sessionsCubit.stream.listen((_) {
      if (mounted) setState(() {});
    });
    _syncCoordinator?.addListener(_onExternalDataChanged);

    _sessionsCubit.initialize();
  }

  void _onExternalDataChanged() {
    if (!mounted || _suppressCoordinatorEcho) return;
    if (widget.isActive) {
      _sessionsCubit.refresh(silent: true);
      setState(() {
        _analysisRefreshTick++;
      });
    } else {
      _pendingExternalRefresh = true;
    }
  }

  void _onSubTabChanged() {
    if (!mounted) return;
    if (_tabController.indexIsChanging) return;
    final nextIndex = _tabController.index;
    if (nextIndex == _lastSubTabIndex) return;
    _lastSubTabIndex = nextIndex;

    if (nextIndex == 0) {
      _sessionsCubit.refresh(silent: true);
    } else if (nextIndex == 1) {
      _analysisRefreshTick++;
    }
    setState(() {});
  }

  @override
  void didUpdateWidget(covariant HistoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((!oldWidget.isActive && widget.isActive) ||
        (widget.isActive && _pendingExternalRefresh)) {
      _pendingExternalRefresh = false;
      _sessionsCubit.refresh(silent: true);
      setState(() {
        _analysisRefreshTick++;
      });
    }
  }

  Future<void> _notifyMutationAndRefresh() async {
    _suppressCoordinatorEcho = true;
    try {
      _syncCoordinator?.notifyUsageChanged();
    } finally {
      _suppressCoordinatorEcho = false;
    }
    await _sessionsCubit.refresh(silent: true);
    if (mounted) {
      setState(() {
        _analysisRefreshTick++;
      });
    }
  }

  Future<void> _openAddManualEntry() async {
    final networks = _sessionsCubit.state.networks;
    final saved = await ManualEntrySheet.showAdd(
      context,
      sessionsRepository: _sessionsRepo,
      networks: networks,
    );
    if (saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Manual entry saved.')),
      );
      await _notifyMutationAndRefresh();
    }
  }

  @override
  void dispose() {
    _syncCoordinator?.removeListener(_onExternalDataChanged);
    _tabController.removeListener(_onSubTabChanged);
    _tabController.dispose();
    _sessionsSubscription?.cancel();
    _sessionsCubit.close();
    super.dispose();
  }

  Future<void> _openReassignSheet() async {
    final selected = _sessionsCubit.state.selectedSessionIds;
    if (selected.isEmpty) return;

    final result = await showReassignSheet(
      context,
      sessionIds: selected.toList(),
      networks: _sessionsCubit.state.networks,
      networksRepo: _networksRepo,
      reassignmentRepo: _reassignmentRepo,
    );

    if (result != null && mounted) {
      final count = result.sessionCount;
      final netName = result.networkName;
      final opId = result.operationId;

      _sessionsCubit.clearSelection();

      // Show the SnackBar before the refresh so its timer starts immediately.
      // Replace (not queue behind) any SnackBar still on screen.
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.removeCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Reassigned $count session${count > 1 ? 's' : ''} to $netName.',
          ),
          // Flutter 3.41 defaults `persist` to `action != null`, which keeps a
          // SnackBar with an Undo action on screen until it is dismissed.
          persist: false,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () async {
              try {
                final restored = await _sessionsCubit.undo(opId);
                if (restored == null || !mounted) return;
                if (_syncCoordinator == null) {
                  setState(() {
                    _analysisRefreshTick++;
                  });
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Reassignment undone.')),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Undo failed: $e')));
              }
            },
          ),
        ),
      );

      await _notifyMutationAndRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionsState = _sessionsCubit.state;
    final onSessionsTab = _tabController.index == 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Session History'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: 'Classification changes',
            onPressed: () =>
                ClassificationChangesSheet.show(context, _reassignmentRepo),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.list_alt_rounded), text: 'Sessions'),
            Tab(icon: Icon(Icons.analytics_outlined), text: 'Usage Analysis'),
          ],
        ),
      ),
      floatingActionButton: onSessionsTab
          ? FloatingActionButton.extended(
              onPressed: _openAddManualEntry,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Usage'),
              tooltip: 'Add manual historical usage entry',
            )
          : null,
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Sessions
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Filter bar + Africa/Cairo reporting-day qualifier (UX-08)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: HistoryFilterBar(
                    networks: sessionsState.networks,
                    selectedNetworkId: sessionsState.selectedNetworkId,
                    dateFilter: sessionsState.dateFilter,
                    onNetworkChanged: (newNetId) =>
                        _sessionsCubit.changeNetworkFilter(newNetId),
                    onDateFilterChanged: (newFilter) =>
                        _sessionsCubit.changeDateFilter(newFilter),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
                  child: Text(
                    'Reporting day: Africa/Cairo • Manual entries are excluded from daily limit alerts',
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant
                          .withValues(alpha: 0.8),
                    ),
                  ),
                ),

                // Multi-select banner when unassigned measured sessions are selected
                if (sessionsState.selectedSessionIds.isNotEmpty)
                  Container(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        Text(
                          '${sessionsState.selectedSessionIds.length} unassigned selected',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(
                              context,
                            ).colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _sessionsCubit.clearSelection,
                          child: const Text('Clear'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: _openReassignSheet,
                          icon: const Icon(
                            Icons.drive_file_move_outlined,
                            size: 18,
                          ),
                          label: const Text('Reassign'),
                        ),
                      ],
                    ),
                  ),

                // Content Area wrapped directly in RefreshIndicator
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => _sessionsCubit.refresh(silent: true),
                    child: _buildBody(sessionsState),
                  ),
                ),
              ],
            ),
          ),

          // Tab 2: Usage Analysis
          UsageAnalysisTab(
            networks: sessionsState.networks,
            refreshTick: _analysisRefreshTick,
          ),
        ],
      ),
    );
  }

  Widget _scrollableCentered(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: child),
        ),
      ),
    );
  }

  Widget _buildBody(SessionsState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return _scrollableCentered(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                state.errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _sessionsCubit.refresh(silent: false),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.sessions.isEmpty) {
      if (state.hasActiveFilter) {
        // Empty state when filters return no results
        return _scrollableCentered(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.filter_alt_off_rounded,
                  size: 52,
                  color: Colors.grey.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 12),
                const Text(
                  'No sessions match your filters',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Try choosing a different network or date range.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: _sessionsCubit.resetFilters,
                  icon: const Icon(Icons.clear_all_rounded),
                  label: const Text('Reset Filters'),
                ),
              ],
            ),
          ),
        );
      }

      // Empty state when no sessions exist at all
      return _scrollableCentered(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.history_toggle_off_rounded,
                size: 56,
                color: Colors.grey.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 14),
              const Text(
                'No sessions recorded yet',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Start and stop a session on the Dashboard to see your traffic history here.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return _buildGroupedSessionsList(state);
  }

  Widget _buildGroupedSessionsList(SessionsState state) {
    // Group headers and Today/Yesterday labels use Africa/Cairo reporting days,
    // regardless of the device's local timezone (PD-04 / UX-08).
    final today = ReportingTime.reportingDay(
      widget.referenceTime ?? DateTime.now(),
    );
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    // Build flat list of items: either a header (String) or a SessionWithNetwork
    final listItems = <Object>[];
    DateTime? lastDate;

    for (final item in state.sessions) {
      final sessionDay = ReportingTime.reportingDay(item.session.startTime);

      if (lastDate == null || !lastDate.isAtSameMomentAs(sessionDay)) {
        String header;
        if (sessionDay.isAtSameMomentAs(today)) {
          header = 'Today';
        } else if (sessionDay.isAtSameMomentAs(yesterday)) {
          header = 'Yesterday';
        } else {
          header = AppFormatters.formatCalendarDate(sessionDay);
        }
        listItems.add(header);
        lastDate = sessionDay;
      }
      listItems.add(item);
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      itemCount: listItems.length,
      itemBuilder: (context, index) {
        final entry = listItems[index];

        if (entry is String) {
          return Padding(
            padding: EdgeInsets.only(
              top: index == 0 ? 4 : 14,
              bottom: 8,
              left: 2,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 13,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Text(
                  entry,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
          );
        }

        final item = entry as SessionWithNetwork;
        // PD-01 / UX-01: Only Measured Unassigned records can be reassigned;
        // Recovered records are unverified and read-only, and Manual records
        // are edited directly.
        final canSelect = item.canReassign;

        return SessionCard(
          item: item,
          selected: state.selectedSessionIds.contains(item.session.id),
          onSelectionChanged: canSelect
              ? (val) => _sessionsCubit.setSessionSelected(item.session.id, val)
              : null,
          onTap: () async {
            if (state.selectedSessionIds.isNotEmpty && canSelect) {
              _sessionsCubit.toggleSessionSelected(item.session.id);
            } else {
              final changed = await SessionDetailsSheet.show(
                context,
                item,
                sessionsRepository: _sessionsRepo,
                networks: _sessionsCubit.state.networks,
              );
              if (changed && mounted) {
                await _notifyMutationAndRefresh();
              }
            }
          },
        );
      },
    );
  }
}
