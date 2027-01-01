import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/service_locator.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/date_filter.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/localized_errors.dart';
import '../../../../core/widgets/usage_bar_chart.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/repositories/analytics_repository.dart';
import '../cubit/usage_analysis_cubit.dart';
import '../cubit/usage_analysis_state.dart';

/// Usage Analysis tab: aggregates every matching session over an
/// `Africa/Cairo` reporting-day date range and an optional network filter.
class UsageAnalysisTab extends StatefulWidget {
  final AnalyticsRepository? analyticsRepository;
  final List<Network> networks;

  const UsageAnalysisTab({
    super.key,
    this.analyticsRepository,
    required this.networks,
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

  String _networkLabel(AppLocalizations l10n) {
    final networkFilter = _cubit.state.networkFilter;
    if (networkFilter == UsageAnalysisState.unassignedNetworkValue) {
      return l10n.unassigned;
    }
    if (networkFilter == null) return l10n.filterAllNetworks;
    return widget.networks
            .where((n) => n.id == networkFilter)
            .firstOrNull
            ?.name ??
        l10n.deletedNetwork;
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
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final state = _cubit.state;
    final netLabel = _networkLabel(l10n);

    final hasActiveFilter = state.networkFilter != null ||
        state.filter.type != DateFilterType.thisWeek;
    final isEmptyData = state.data.sessionCount == 0;

    return RefreshIndicator(
      onRefresh: _cubit.load,
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 24),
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
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 14,
                vertical: 8,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        size: 18,
                        color: Colors.teal,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.filterPeriodLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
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
                                        ? '${l10n.dateCustomRange}…'
                                        : DateFilterValue(type: type)
                                            .label(l10n),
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
                      const Icon(
                        Icons.wifi_rounded,
                        size: 18,
                        color: Colors.indigo,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.filterNetworkLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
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
                              DropdownMenuItem<int?>(
                                value: null,
                                child: Text(l10n.filterAllNetworks),
                              ),
                              ...widget.networks.map(
                                (n) => DropdownMenuItem<int?>(
                                  value: n.id,
                                  child: Text(n.name),
                                ),
                              ),
                              DropdownMenuItem<int?>(
                                value:
                                    UsageAnalysisState.unassignedNetworkValue,
                                child: Text(l10n.unassigned),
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
                      alignment: AlignmentDirectional.centerEnd,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 2),
                        child: InkWell(
                          onTap: _pickCustomRange,
                          child: Text(
                            state.filter.label(l10n),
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

          if (state.errorCode != null || state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                localizeAppError(
                  l10n,
                  state.errorCode,
                  fallbackMessage: state.errorMessage,
                ),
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
                padding: const EdgeInsetsDirectional.symmetric(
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
                          ? l10n.analysisNoMatchFilters
                          : l10n.analysisNoUsageYet,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      hasActiveFilter
                          ? l10n.analysisNoMatchDetail(
                              netLabel,
                              state.filter.label(l10n),
                            )
                          : l10n.analysisEmptyDetail,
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
                        label: Text(l10n.resetFilters),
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
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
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
                        Expanded(
                          child: Text(
                            l10n.analysisTitle,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            '$netLabel · ${state.filter.label(l10n)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Primary Hero: Total Usage
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsetsDirectional.symmetric(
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
                          Expanded(
                            child: Text(
                              l10n.totalUsage,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            AppFormatters.formatBytes(
                              state.data.totalBytes,
                              locale: locale,
                            ),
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

                    _MetricRow(
                      icon: Icons.arrow_downward_rounded,
                      label: l10n.metricDownload,
                      value: AppFormatters.formatBytes(
                        state.data.downloadBytes,
                        locale: locale,
                      ),
                      color: Colors.blue,
                    ),
                    const Divider(height: 12),
                    _MetricRow(
                      icon: Icons.arrow_upward_rounded,
                      label: l10n.metricUpload,
                      value: AppFormatters.formatBytes(
                        state.data.uploadBytes,
                        locale: locale,
                      ),
                      color: Colors.orange,
                    ),
                    const Divider(height: 12),
                    _MetricRow(
                      icon: Icons.list_alt_rounded,
                      label: l10n.completedSessions,
                      value: AppFormatters.formatInt(
                        state.data.sessionCount,
                        locale: locale,
                      ),
                      color: Colors.teal,
                    ),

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
                            l10n.breakdownBySource,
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
                        label: l10n.measured,
                        value: AppFormatters.formatBytes(
                          state.data.measuredBytes,
                          locale: locale,
                        ),
                        color: Colors.indigo,
                      ),
                      if (state.data.recoveredBytes > 0) ...[
                        const SizedBox(height: 4),
                        _MetricRow(
                          icon: Icons.restore_rounded,
                          label: l10n.recovered,
                          value: AppFormatters.formatBytes(
                            state.data.recoveredBytes,
                            locale: locale,
                          ),
                          color: Colors.purple,
                        ),
                      ],
                      if (state.data.manualBytes > 0) ...[
                        const SizedBox(height: 4),
                        _MetricRow(
                          icon: Icons.edit_note_rounded,
                          label: l10n.manual,
                          value: AppFormatters.formatBytes(
                            state.data.manualBytes,
                            locale: locale,
                          ),
                          color: Colors.teal,
                        ),
                      ],
                    ],

                    const SizedBox(height: 18),

                    UsageBarChart(dailyUsage: state.data.dailyUsage),

                    const SizedBox(height: 12),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 13,
                          color: colorScheme.onSurfaceVariant
                              .withValues(alpha: 0.7),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.analysisFootnote,
                            style: TextStyle(
                              fontSize: 10.5,
                              height: 1.35,
                              color: colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.7),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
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
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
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
