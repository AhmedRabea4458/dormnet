import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/netscope_design_system.dart';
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
import '../service_locator.dart';
import '../../l10n/generated/app_localizations.dart';

class HistoryPage extends StatefulWidget {
  final SessionsRepository? sessionsRepository;
  final NetworksRepository? networksRepository;
  final ReassignmentRepository? reassignmentRepository;
  final DateTime? referenceTime;
  final bool isActive;

  const HistoryPage({
    super.key,
    this.sessionsRepository,
    this.networksRepository,
    this.reassignmentRepository,
    this.referenceTime,
    this.isActive = true,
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
  ThemeModeController? _themeController;

  @override
  void initState() {
    super.initState();
    _sessionsRepo = widget.sessionsRepository ?? getIt<SessionsRepository>();
    _networksRepo = widget.networksRepository ?? getIt<NetworksRepository>();
    _reassignmentRepo =
        widget.reassignmentRepository ?? getIt<ReassignmentRepository>();

    if (getIt.isRegistered<ThemeModeController>()) {
      _themeController = getIt<ThemeModeController>();
    }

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
        SnackBar(content: Text(AppLocalizations.of(context).manualEntrySaved)),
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
      final messenger = ScaffoldMessenger.of(context);
      messenger.removeCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).reassignedSnackbar(count, netName),
          ),
          persist: false,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: AppLocalizations.of(context).undo,
            onPressed: () async {
              final undoFailedMsg = AppLocalizations.of(context).undoFailed;
              final undoneMsg = AppLocalizations.of(context).reassignmentUndone;
              try {
                final restored = await _sessionsCubit.undo(opId);
                if (restored == null || !mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(undoneMsg)),
                );
              } catch (e) {
                debugPrint('Undo failed: $e');
                if (!mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(undoFailedMsg)));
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final sessionsState = _sessionsCubit.state;

    final l10n = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.historyTitle),
          centerTitle: false,
          titleSpacing: NetScopeTokens.pageHorizontalMargin,
          actions: [
            _HistoryCircularAction(
              tooltip: l10n.classificationChangesTitle,
              icon: Icons.history_rounded,
              onPressed: () =>
                  ClassificationChangesSheet.show(context, _reassignmentRepo),
            ),
            if (_themeController != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: NetScopeTokens.spaceSm,
                ),
                child: _HistoryThemeMenuButton(controller: _themeController!),
              )
            else
              const SizedBox(width: NetScopeTokens.spaceSm),
          ],
          bottom: TabBar(
            indicatorSize: TabBarIndicatorSize.tab,
            indicatorWeight: 2,
            dividerColor: colorScheme.outlineVariant,
            tabs: [
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.list_alt_rounded, size: 17),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.tabSessions,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bar_chart_rounded, size: 17),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.tabUsageAnalysis,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: _AddManualEntryFab(onTap: _openAddManualEntry),
        body: TabBarView(
          children: [
            // Tab 1: Sessions
            SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      NetScopeTokens.pageHorizontalMargin,
                      12,
                      NetScopeTokens.pageHorizontalMargin,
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

                  if (sessionsState.selectedSessionIds.isNotEmpty)
                    Container(
                      color: colorScheme.primaryContainer,
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: NetScopeTokens.pageHorizontalMargin,
                        vertical: 8,
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: NetScopeTokens.spaceSm,
                        runSpacing: NetScopeTokens.spaceXs,
                        children: [
                          Text(
                            l10n.selectedUnassignedCount(
                              sessionsState.selectedSessionIds.length,
                            ),
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: _sessionsCubit.clearSelection,
                                child: Text(AppLocalizations.of(context).commonClear),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                onPressed: _openReassignSheet,
                                icon: const Icon(
                                  Icons.drive_file_move_outlined,
                                  size: 18,
                                ),
                                label: Text(AppLocalizations.of(context).reassign),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _sessionsCubit.retry,
                      child: _buildBody(sessionsState),
                    ),
                  ),
                ],
              ),
            ),

            // Tab 2: Usage Analysis
            UsageAnalysisTab(
              networks: sessionsState.networks,
              refreshToken: Object.hash(
                sessionsState.sessions.length,
                sessionsState.sessions.firstOrNull?.session.id,
                sessionsState.sessions.firstOrNull?.session.totalBytes,
                sessionsState.sessions.firstOrNull?.session.networkId,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scrollableCentered(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: child),
          ),
        );
      },
    );
  }

  Widget _buildBody(SessionsState state) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);

    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null || state.errorCode != null) {
      return _scrollableCentered(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 44,
                color: colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                localizeAppError(
                  l10n,
                  state.errorCode,
                  detail: state.errorDetail,
                  fallbackMessage: state.errorMessage,
                ),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colorScheme.error,
                ),
              ),
              if (state.errorDetail != null &&
                  state.errorDetail!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  state.errorDetail!,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _sessionsCubit.retry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(AppLocalizations.of(context).commonRetry),
              ),
            ],
          ),
        ),
      );
    }

    if (state.sessions.isEmpty) {
      if (state.hasActiveFilter) {
        return _scrollableCentered(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.filter_alt_off_rounded,
                  size: 48,
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.noSessionsMatch,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.noSessionsMatchHint,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: _sessionsCubit.resetFilters,
                  icon: const Icon(Icons.clear_all_rounded),
                  label: Text(AppLocalizations.of(context).resetFilters),
                ),
              ],
            ),
          ),
        );
      }

      return _scrollableCentered(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.history_toggle_off_rounded,
                size: 52,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
              ),
              const SizedBox(height: 14),
              Text(
                l10n.noSessionsRecorded,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.noSessionsRecordedHint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _buildGroupedSessionsList(state);
  }

  @override
  void didUpdateWidget(covariant HistoryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _sessionsCubit.refresh(silent: true);
    }
  }

  Widget _buildGroupedSessionsList(SessionsState state) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textStyles = context.netScopeTextStyles;
    final l10n = AppLocalizations.of(context);

    final nowCairo =
        ReportingTime.reportingDay(widget.referenceTime ?? DateTime.now());
    final yesterdayCairo = DateTime(
      nowCairo.year,
      nowCairo.month,
      nowCairo.day - 1,
    );

    // Precompute daily totals per group in the visible filtered list.
    final Map<DateTime, int> dayTotals = {};
    for (final item in state.sessions) {
      final day = ReportingTime.reportingDay(item.session.startTime);
      dayTotals[day] = (dayTotals[day] ?? 0) + item.session.totalBytes;
    }

    final listItems = <Object>[];
    DateTime? lastDate;

    for (final item in state.sessions) {
      final sessionDay = ReportingTime.reportingDay(item.session.startTime);

      if (lastDate == null || !lastDate.isAtSameMomentAs(sessionDay)) {
        final formattedDate = AppFormatters.formatDate(
          item.session.startTime,
          locale: l10n.localeName,
        );
        final String title;
        if (sessionDay.isAtSameMomentAs(nowCairo)) {
          title = l10n.historyTodayHeader(formattedDate);
        } else if (sessionDay.isAtSameMomentAs(yesterdayCairo)) {
          title = l10n.historyYesterdayHeader(formattedDate);
        } else {
          title = formattedDate;
        }
        listItems.add(
          _DaySectionHeader(
            title: title,
            totalBytes: dayTotals[sessionDay] ?? 0,
          ),
        );
        lastDate = sessionDay;
      }
      listItems.add(item);
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.fromSTEB(
        NetScopeTokens.pageHorizontalMargin,
        4,
        NetScopeTokens.pageHorizontalMargin,
        88,
      ),
      itemCount: listItems.length,
      itemBuilder: (context, index) {
        final entry = listItems[index];

        if (entry is _DaySectionHeader) {
          return Padding(
            padding: EdgeInsetsDirectional.only(
              top: index == 0 ? 4 : 12,
              bottom: 8,
              start: 2,
              end: 2,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: NetScopeTokens.spaceSm),
                Text(
                  AppFormatters.formatBytes(
                    entry.totalBytes,
                    locale: l10n.localeName,
                  ),
                  style: textStyles.monoSm.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        }

        final item = entry as SessionWithNetwork;
        final isUnassigned = item.session.networkId == null;
        final canSelect = isUnassigned && !item.isManual && !item.isRecovered;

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

class _DaySectionHeader {
  final String title;
  final int totalBytes;

  const _DaySectionHeader({
    required this.title,
    required this.totalBytes,
  });
}

class _HistoryCircularAction extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  const _HistoryCircularAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onPressed,
        radius: 22,
        child: SizedBox(
          width: NetScopeTokens.minTouchTarget,
          height: NetScopeTokens.minTouchTarget,
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colorScheme.outlineVariant,
                  width: NetScopeTokens.hairlineBorderWidth,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                icon,
                size: 19,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryThemeMenuButton extends StatelessWidget {
  final ThemeModeController controller;

  const _HistoryThemeMenuButton({required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);

    PopupMenuItem<ThemeMode> buildItem(
      ThemeMode mode,
      String label,
      IconData icon,
    ) {
      final selected = controller.themeMode == mode;
      return PopupMenuItem<ThemeMode>(
        value: mode,
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color:
                  selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color:
                      selected ? colorScheme.primary : colorScheme.onSurface,
                ),
              ),
            ),
            if (selected)
              Icon(
                Icons.check_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
          ],
        ),
      );
    }

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return PopupMenuButton<ThemeMode>(
          tooltip: l10n.themeAppearance,
          initialValue: controller.themeMode,
          onSelected: controller.setThemeMode,
          padding: EdgeInsets.zero,
          position: PopupMenuPosition.under,
          itemBuilder: (ctx) => [
            buildItem(
              ThemeMode.system,
              l10n.themeSystemDefault,
              Icons.brightness_auto_rounded,
            ),
            buildItem(
              ThemeMode.light,
              l10n.themeLight,
              Icons.light_mode_outlined,
            ),
            buildItem(
              ThemeMode.dark,
              l10n.themeDark,
              Icons.dark_mode_outlined,
            ),
          ],
          child: SizedBox(
            width: NetScopeTokens.minTouchTarget,
            height: NetScopeTokens.minTouchTarget,
            child: Center(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colorScheme.outlineVariant,
                    width: NetScopeTokens.hairlineBorderWidth,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.contrast_rounded,
                  size: 19,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ),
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
      icon: const Icon(Icons.add_rounded, size: 20),
      label: Text(l10n.addUsage),
      tooltip: l10n.addManualUsageTooltip,
    );
  }
}
