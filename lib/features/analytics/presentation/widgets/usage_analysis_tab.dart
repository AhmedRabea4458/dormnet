import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/service_locator.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/date_filter.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/usage_bar_chart.dart';
import '../../domain/repositories/analytics_repository.dart';
import '../cubit/usage_analysis_cubit.dart';
import '../cubit/usage_analysis_state.dart';

/// Usage Analysis tab: aggregates every matching session (not just the latest
/// one) over an `Africa/Cairo` reporting-day date range and an optional network filter.
class UsageAnalysisTab extends StatefulWidget {
  final AnalyticsRepository? analyticsRepository;
  final List<Network> networks;

  /// Incremented by the parent whenever the Usage Analysis tab becomes visible
  /// or underlying session/manual data changes so data refreshes without
  /// losing filter state or flickering (UX-06).
  final int refreshTick;

  const UsageAnalysisTab({
    super.key,
    this.analyticsRepository,
    required this.networks,
    this.refreshTick = 0,
  });

  @override
  State<UsageAnalysisTab> createState() => _UsageAnalysisTabState();
}

class _UsageAnalysisTabState extends State<UsageAnalysisTab> {
  static const _periods = [
    DateFilterType.today,
    DateFilterType.thisWeek,
    DateFilterType.thisMonth,
    DateFilterType.custom,
  ];

  /// Filters, aggregates and load/error state live in the feature cubit;
  /// this widget only renders them and forwards user actions. The tab owns
  /// its cubit because it is self-contained inside the History screen.
  late final UsageAnalysisCubit _cubit;
  StreamSubscription<UsageAnalysisState>? _cubitSubscription;

  @override
  void initState() {
    super.initState();
    _cubit = UsageAnalysisCubit(
      repository: widget.analyticsRepository ?? getIt<AnalyticsRepository>(),
    );
    _cubitSubscription = _cubit.stream.listen((_) {
      if (mounted) setState(() {});
    });
    _cubit.load();
  }

  @override
  void didUpdateWidget(covariant UsageAnalysisTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) {
      _cubit.load(silent: true);
    }
  }

  @override
  void dispose() {
    _cubitSubscription?.cancel();
    _cubit.close();
    super.dispose();
  }

  Future<void> _pickCustomRange() async {
    final filter = _cubit.state.filter;
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
      initialDateRange: (filter.customStart != null && filter.customEnd != null)
          ? DateTimeRange(start: filter.customStart!, end: filter.customEnd!)
          : DateTimeRange(
              start: now.subtract(const Duration(days: 7)),
              end: now,
            ),
    );
    if (picked == null) return;

    await _cubit.changeDateFilter(
      DateFilterValue(
        type: DateFilterType.custom,
        customStart: picked.start,
        customEnd: picked.end,
      ),
    );
  }

  Future<void> _handlePeriodChanged(DateFilterType? type) async {
    if (type == null) return;
    if (type == DateFilterType.custom) {
      await _pickCustomRange();
      return;
    }
    await _cubit.changeDateFilter(DateFilterValue(type: type));
  }

  String get _networkLabel {
    final networkFilter = _cubit.state.networkFilter;
    if (networkFilter == UsageAnalysisState.unassignedNetworkValue) {
      return 'Unassigned';
    }
    if (networkFilter == null) return 'All Networks';
    return widget.networks
            .where((n) => n.id == networkFilter)
            .firstOrNull
            ?.name ??
        'Deleted network';
  }

  Future<void> _resetFilters() async {
    await _cubit.changeNetworkFilter(null);
    await _cubit.changeDateFilter(
      const DateFilterValue(type: DateFilterType.thisWeek),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final state = _cubit.state;

    final hasActiveFilter = state.networkFilter != null ||
        state.filter.type != DateFilterType.thisWeek;
    final isEmptyData = state.data.sessionCount == 0;

    return RefreshIndicator(
      onRefresh: () => _cubit.load(silent: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          // ── Filters ────────────────────────────────────────────────
          Card(
            elevation: 0,
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.3),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded,
                          size: 18, color: Colors.teal),
                      const SizedBox(width: 8),
                      const Text(
                        'Period:',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<DateFilterType>(
                            value: state.filter.type,
                            isExpanded: true,
                            isDense: true,
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                            items: [
                              for (final type in _periods)
                                DropdownMenuItem(
                                  value: type,
                                  child: Text(
                                    type == DateFilterType.custom
                                        ? 'Custom Range…'
                                        : DateFilterValue(type: type).label,
                                  ),
                                ),
                            ],
                            onChanged: _handlePeriodChanged,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.wifi_rounded,
                          size: 18, color: Colors.indigo),
                      const SizedBox(width: 8),
                      const Text(
                        'Network:',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<int?>(
                            value: state.networkFilter,
                            isExpanded: true,
                            isDense: true,
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                            items: [
                              const DropdownMenuItem<int?>(
                                value: null,
                                child: Text('All Networks'),
                              ),
                              ...widget.networks.map(
                                (n) => DropdownMenuItem<int?>(
                                  value: n.id,
                                  child: Text(n.name),
                                ),
                              ),
                              const DropdownMenuItem<int?>(
                                value:
                                    UsageAnalysisState.unassignedNetworkValue,
                                child: Text('Unassigned'),
                              ),
                            ],
                            onChanged: _cubit.changeNetworkFilter,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (state.filter.type == DateFilterType.custom &&
                      state.filter.customStart != null &&
                      state.filter.customEnd != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 2),
                        child: InkWell(
                          onTap: _pickCustomRange,
                          child: Text(
                            state.filter.label,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.teal,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                state.errorMessage!,
                style: TextStyle(fontSize: 12, color: colorScheme.error),
              ),
            ),

          // ── Results or Contextual Empty State ─────────────────────────────
          if (state.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (isEmptyData)
            Card(
              elevation: 0,
              color: colorScheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 36,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasActiveFilter
                          ? Icons.filter_alt_off_rounded
                          : Icons.insights_rounded,
                      size: 48,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      hasActiveFilter
                          ? 'No usage matches these filters'
                          : 'No usage recorded yet',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hasActiveFilter
                          ? 'No completed sessions match "$_networkLabel" in ${state.filter.label}.'
                          : 'Completed sessions will appear here as daily traffic analysis.',
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    if (hasActiveFilter) ...[
                      const SizedBox(height: 16),
                      FilledButton.tonalIcon(
                        onPressed: _resetFilters,
                        icon: const Icon(Icons.clear_all_rounded, size: 18),
                        label: const Text('Reset Filters'),
                      ),
                    ],
                  ],
                ),
              ),
            )
          else
            Card(
              elevation: 0,
              color: colorScheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.analytics_outlined,
                          size: 20,
                          color: Colors.indigo,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Usage Analysis',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$_networkLabel · ${state.filter.label}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Primary Hero: Total Usage
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 14,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorScheme.outlineVariant
                              .withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.swap_vert_rounded,
                            size: 20,
                            color: Colors.purple,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Total Usage',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            AppFormatters.formatBytes(state.data.totalBytes),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: Colors.purple,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 10),

                    // Secondary Metrics: Download, Upload, Sessions
                    _MetricRow(
                      icon: Icons.arrow_downward_rounded,
                      label: 'Download',
                      value: AppFormatters.formatBytes(
                        state.data.downloadBytes,
                      ),
                      color: Colors.blue,
                    ),
                    const Divider(height: 12),
                    _MetricRow(
                      icon: Icons.arrow_upward_rounded,
                      label: 'Upload',
                      value: AppFormatters.formatBytes(
                        state.data.uploadBytes,
                      ),
                      color: Colors.orange,
                    ),
                    const Divider(height: 12),
                    _MetricRow(
                      icon: Icons.list_alt_rounded,
                      label: 'Completed Sessions',
                      value: '${state.data.sessionCount}',
                      color: Colors.teal,
                    ),

                    // Record-type breakdown (MAN-04): only shown when
                    // recovered or manual bytes are present so the view
                    // stays clean for a pure measured-only history.
                    if (state.data.hasBreakdown) ...[
                      const Divider(height: 20),
                      Row(
                        children: [
                          Icon(
                            Icons.pie_chart_outline_rounded,
                            size: 14,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Breakdown by source',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      _MetricRow(
                        icon: Icons.sensors_rounded,
                        label: 'Measured',
                        value: AppFormatters.formatBytes(
                            state.data.measuredBytes),
                        color: Colors.indigo,
                      ),
                      if (state.data.recoveredBytes > 0) ...[
                        const SizedBox(height: 4),
                        _MetricRow(
                          icon: Icons.restore_rounded,
                          label: 'Recovered',
                          value: AppFormatters.formatBytes(
                              state.data.recoveredBytes),
                          color: Colors.purple,
                        ),
                      ],
                      if (state.data.manualBytes > 0) ...[
                        const SizedBox(height: 4),
                        _MetricRow(
                          icon: Icons.edit_note_rounded,
                          label: 'Manual',
                          value: AppFormatters.formatBytes(
                              state.data.manualBytes),
                          color: Colors.teal,
                        ),
                      ],
                    ],

                    const SizedBox(height: 18),

                    // Daily breakdown chart
                    UsageBarChart(dailyUsage: state.data.dailyUsage),
                  ],
                ),
              ),
            ),

          if (!state.isLoading) ...[
            const SizedBox(height: 12),
            // Footnote accurately explaining session aggregation & Africa/Cairo midnight boundary
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 13,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Includes recorded usage (measured, recovered, and manual entries; excludes live session). '
                      'Active monitoring sessions rotate automatically at midnight Africa/Cairo to keep daily totals accurate.',
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.35,
                        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MetricRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    );
  }
}
