import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/utils/formatters.dart';
import '../../features/analytics/presentation/widgets/usage_analysis_tab.dart';
import '../../features/networks/data/repositories/networks_repository.dart';
import '../../features/sessions/data/repositories/reassignment_repository.dart';
import '../../features/sessions/presentation/cubit/sessions_cubit.dart';
import '../../features/sessions/presentation/cubit/sessions_state.dart';
import '../../features/sessions/presentation/widgets/classification_changes_sheet.dart';
import '../../features/sessions/presentation/widgets/filter_bar.dart';
import '../../features/sessions/presentation/widgets/manual_entry_sheet.dart';
import '../../features/sessions/presentation/widgets/reassign_sheet.dart';
import '../../features/sessions/presentation/widgets/session_card.dart';
import '../../features/sessions/presentation/widgets/session_details_sheet.dart';
import '../../features/sessions/data/repositories/sessions_repository.dart';
import '../service_locator.dart';

class HistoryPage extends StatefulWidget {
  final SessionsRepository? sessionsRepository;
  final NetworksRepository? networksRepository;
  final ReassignmentRepository? reassignmentRepository;

  const HistoryPage({
    super.key,
    this.sessionsRepository,
    this.networksRepository,
    this.reassignmentRepository,
  });

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late final SessionsRepository _sessionsRepo;
  late final NetworksRepository _networksRepo;
  late final ReassignmentRepository _reassignmentRepo;

  /// Session list, filters, selection and error state live in the feature
  /// cubit; this screen renders them and forwards user actions. The
  /// repositories are kept here because the sheets take them directly.
  late final SessionsCubit _sessionsCubit;
  StreamSubscription<SessionsState>? _sessionsSubscription;

  @override
  void initState() {
    super.initState();
    _sessionsRepo = widget.sessionsRepository ?? getIt<SessionsRepository>();
    _networksRepo = widget.networksRepository ?? getIt<NetworksRepository>();
    _reassignmentRepo =
        widget.reassignmentRepository ?? getIt<ReassignmentRepository>();

    _sessionsCubit = (widget.sessionsRepository != null ||
            widget.networksRepository != null ||
            widget.reassignmentRepository != null)
        ? SessionsCubit(
            sessionsRepository: _sessionsRepo,
            networksRepository: _networksRepo,
            reassignmentRepository: _reassignmentRepo,
          )
        : getIt<SessionsCubit>();
    _sessionsSubscription = _sessionsCubit.stream.listen((_) {
      if (mounted) setState(() {});
    });

    _sessionsCubit.initialize();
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
      await _sessionsCubit.fetch();
    }
  }

  @override
  void dispose() {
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
              // Guard: one undo at a time — the cubit ignores a tap that
              // arrives while an earlier undo is still running, and rethrows
              // repository failures (e.g. already undone) for this handler.
              try {
                final restored = await _sessionsCubit.undo(opId);
                if (restored == null || !mounted) return;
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

      await _sessionsCubit.fetch();
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionsState = _sessionsCubit.state;
    return DefaultTabController(
      length: 2,
      child: Scaffold(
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
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.list_alt_rounded), text: 'Sessions'),
              Tab(icon: Icon(Icons.analytics_outlined), text: 'Usage Analysis'),
            ],
          ),
        ),
        floatingActionButton: _AddManualEntryFab(onTap: _openAddManualEntry),
        body: TabBarView(
          children: [
            // Tab 1: Sessions
            SafeArea(
              child: RefreshIndicator(
                onRefresh: _sessionsCubit.fetch,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Filter bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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

                    // Multi-select banner when unassigned sessions are selected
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

                    // Content Area
                    Expanded(child: _buildBody(sessionsState)),
                  ],
                ),
              ),
            ),

            // Tab 2: Usage Analysis
            UsageAnalysisTab(
              networks: sessionsState.networks,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(SessionsState state) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null) {
      return Center(
        child: Padding(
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
                onPressed: _sessionsCubit.fetch,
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
        return Center(
          child: Padding(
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
      return Center(
        child: Padding(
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
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    // Build flat list of items: either a header (String) or a SessionWithNetwork
    final listItems = <Object>[];
    DateTime? lastDate;

    for (final item in state.sessions) {
      final sDate = item.session.startTime.toLocal();
      final sessionDay = DateTime(sDate.year, sDate.month, sDate.day);

      if (lastDate == null || !lastDate.isAtSameMomentAs(sessionDay)) {
        String header;
        if (sessionDay.isAtSameMomentAs(today)) {
          header = 'Today';
        } else if (sessionDay.isAtSameMomentAs(yesterday)) {
          header = 'Yesterday';
        } else {
          header = AppFormatters.formatDate(sessionDay);
        }
        listItems.add(header);
        lastDate = sessionDay;
      }
      listItems.add(item);
    }

    return ListView.builder(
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
        final isUnassigned = item.session.networkId == null;
        // Manual records are not reassignable via multi-select.
        final canSelect = isUnassigned && !item.isManual;

        return SessionCard(
          item: item,
          selected: state.selectedSessionIds.contains(item.session.id),
          onSelectionChanged: canSelect
              ? (val) => _sessionsCubit.setSessionSelected(item.session.id, val)
              : null,
          onTap: () {
            if (state.selectedSessionIds.isNotEmpty && canSelect) {
              _sessionsCubit.toggleSessionSelected(item.session.id);
            } else {
              SessionDetailsSheet.show(
                context,
                item,
                sessionsRepository: _sessionsRepo,
                networks: _sessionsCubit.state.networks,
              );
            }
          },
        );
      },
    );
  }
}

/// A FAB that is only visible on the Sessions tab (tab index 0).
class _AddManualEntryFab extends StatefulWidget {
  final VoidCallback onTap;
  const _AddManualEntryFab({required this.onTap});

  @override
  State<_AddManualEntryFab> createState() => _AddManualEntryFabState();
}

class _AddManualEntryFabState extends State<_AddManualEntryFab> {
  TabController? _tabController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tc = DefaultTabController.of(context);
    if (_tabController != tc) {
      _tabController?.removeListener(_onTabChanged);
      _tabController = tc;
      _tabController?.addListener(_onTabChanged);
    }
  }

  void _onTabChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tabController?.removeListener(_onTabChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onSessionsTab = (_tabController?.index ?? 0) == 0;
    if (!onSessionsTab) return const SizedBox.shrink();
    return FloatingActionButton.extended(
      onPressed: widget.onTap,
      icon: const Icon(Icons.add_rounded),
      label: const Text('Add Usage'),
      tooltip: 'Add manual historical usage entry',
    );
  }
}
