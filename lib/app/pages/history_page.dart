import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/utils/formatters.dart';
import '../../core/utils/localized_errors.dart';
import '../../core/utils/reporting_time.dart';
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
import '../../l10n/generated/app_localizations.dart';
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

  late final SessionsCubit _sessionsCubit;
  StreamSubscription<SessionsState>? _sessionsSubscription;

  @override
  void initState() {
    super.initState();
    _sessionsRepo = widget.sessionsRepository ?? getIt<SessionsRepository>();
    _networksRepo = widget.networksRepository ?? getIt<NetworksRepository>();
    _reassignmentRepo = widget.reassignmentRepository ??
        (getIt.isRegistered<ReassignmentRepository>()
            ? getIt<ReassignmentRepository>()
            : ReassignmentRepository());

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
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.manualEntrySaved)),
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

      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final messenger = ScaffoldMessenger.of(context);
      messenger.removeCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.reassignedSnackbar(count, netName)),
          persist: false,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () async {
              try {
                final restored = await _sessionsCubit.undo(opId);
                if (restored == null || !mounted) return;
                final undoL10n = AppLocalizations.of(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(undoL10n.reassignmentUndone)),
                );
              } catch (e) {
                debugPrint('Undo failed: $e');
                if (!mounted) return;
                final undoL10n = AppLocalizations.of(context);
                final msg = e is ReassignmentException
                    ? localizeAppError(
                        undoL10n,
                        e.code,
                        fallbackMessage: undoL10n.undoFailed,
                      )
                    : undoL10n.undoFailed;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(msg)),
                );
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
    final l10n = AppLocalizations.of(context);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.historyTitle),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.history_rounded),
              tooltip: l10n.classificationChangesTitle,
              onPressed: () =>
                  ClassificationChangesSheet.show(context, _reassignmentRepo),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(
                icon: const Icon(Icons.list_alt_rounded),
                text: l10n.tabSessions,
              ),
              Tab(
                icon: const Icon(Icons.analytics_outlined),
                text: l10n.tabUsageAnalysis,
              ),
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
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        12,
                        16,
                        8,
                      ),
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
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.selectedUnassignedCount(
                                  sessionsState.selectedSessionIds.length,
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _sessionsCubit.clearSelection,
                              child: Text(l10n.commonClear),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              onPressed: _openReassignSheet,
                              icon: const Icon(
                                Icons.drive_file_move_outlined,
                                size: 18,
                              ),
                              label: Text(l10n.reassign),
                            ),
                          ],
                        ),
                      ),

                    // Content Area
                    Expanded(child: _buildBody(sessionsState, l10n)),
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

  Widget _buildBody(SessionsState state, AppLocalizations l10n) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorCode != null || state.errorMessage != null) {
      final errText = localizeAppError(
        l10n,
        state.errorCode,
        fallbackMessage: state.errorMessage,
      );
      return Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 32),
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
                errText,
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
                label: Text(l10n.commonRetry),
              ),
            ],
          ),
        ),
      );
    }

    if (state.sessions.isEmpty) {
      if (state.hasActiveFilter) {
        return Center(
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.filter_alt_off_rounded,
                  size: 52,
                  color: Colors.grey.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.noSessionsMatch,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.noSessionsMatchHint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: _sessionsCubit.resetFilters,
                  icon: const Icon(Icons.clear_all_rounded),
                  label: Text(l10n.resetFilters),
                ),
              ],
            ),
          ),
        );
      }

      return Center(
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.history_toggle_off_rounded,
                size: 56,
                color: Colors.grey.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.noSessionsRecorded,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.noSessionsRecordedHint,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return _buildGroupedSessionsList(state, l10n);
  }

  Widget _buildGroupedSessionsList(
    SessionsState state,
    AppLocalizations l10n,
  ) {
    final today = ReportingTime.reportingDay(DateTime.now());
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final locale = l10n.localeName;

    final listItems = <Object>[];
    DateTime? lastDate;

    for (final item in state.sessions) {
      final sessionDay = ReportingTime.reportingDay(item.session.startTime);

      if (lastDate == null || !lastDate.isAtSameMomentAs(sessionDay)) {
        String header;
        if (sessionDay.isAtSameMomentAs(today)) {
          header = l10n.dateToday;
        } else if (sessionDay.isAtSameMomentAs(yesterday)) {
          header = l10n.dateYesterday;
        } else {
          header = AppFormatters.formatCalendarDate(sessionDay, locale: locale);
        }
        listItems.add(header);
        lastDate = sessionDay;
      }
      listItems.add(item);
    }

    return ListView.builder(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 20),
      itemCount: listItems.length,
      itemBuilder: (context, index) {
        final entry = listItems[index];

        if (entry is String) {
          return Padding(
            padding: EdgeInsetsDirectional.only(
              top: index == 0 ? 4 : 14,
              bottom: 8,
              start: 2,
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
        final canSelect = isUnassigned && !item.isManual;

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
                await _sessionsCubit.fetch();
              }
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
    final l10n = AppLocalizations.of(context);
    return FloatingActionButton.extended(
      onPressed: widget.onTap,
      icon: const Icon(Icons.add_rounded),
      label: Text(l10n.addUsage),
      tooltip: l10n.addManualUsageTooltip,
    );
  }
}
