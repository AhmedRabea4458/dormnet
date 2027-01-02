import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../app/service_locator.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/theme/netscope_design_system.dart';
import '../../../../core/utils/date_filter.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/localized_errors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/repositories/analytics_repository.dart';
import '../cubit/usage_analysis_cubit.dart';
import '../cubit/usage_analysis_state.dart';

/// Usage Analysis tab: aggregates completed sessions across a reporting-day
/// period (`Daily`, `Weekly`, `Monthly`, `All Time`, or `Custom Range`) and an
/// optional network filter, rendering Total, Download, Upload, session count,
/// source attribution breakdown, and a stacked Download/Upload daily bar chart.
class UsageAnalysisTab extends StatefulWidget {
  final AnalyticsRepository? analyticsRepository;
  final List<Network> networks;
  final Object? refreshToken;

  const UsageAnalysisTab({
    super.key,
    this.analyticsRepository,
    required this.networks,
    this.refreshToken,
  });

  @override
  State<UsageAnalysisTab> createState() => _UsageAnalysisTabState();
}

class _UsageAnalysisTabState extends State<UsageAnalysisTab> {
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
    if (widget.refreshToken != oldWidget.refreshToken) {
      _cubit.load();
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
    final semantic = context.netScopeColors;
    final textStyles = context.netScopeTextStyles;
    final l10n = AppLocalizations.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final state = _cubit.state;
    final primarySegments = <(DateFilterType, String)>[
      (DateFilterType.today, l10n.analysisPeriodDaily),
      (DateFilterType.thisWeek, l10n.analysisPeriodWeekly),
      (DateFilterType.thisMonth, l10n.analysisPeriodMonthly),
      (DateFilterType.allTime, l10n.dateAllTime),
    ];

    final hasActiveFilter = state.networkFilter != null ||
        state.filter.type != DateFilterType.thisWeek;
    final isEmptyData = state.data.sessionCount == 0;

    final validNetworkValue = state.networkFilter == null ||
            state.networkFilter == UsageAnalysisState.unassignedNetworkValue ||
            widget.networks.any((n) => n.id == state.networkFilter)
        ? state.networkFilter
        : null;

    final fieldFill = isDark
        ? colorScheme.surfaceContainerLow
        : colorScheme.surfaceContainerLowest;

    return RefreshIndicator(
      onRefresh: _cubit.load,
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          NetScopeTokens.pageHorizontalMargin,
          12,
          NetScopeTokens.pageHorizontalMargin,
          24,
        ),
        children: [
          // ── 1. Segmented Period Bar: Daily | Weekly | Monthly | All Time ─
          _AnalysisPeriodSegmentedBar(
            selectedType: state.filter.type,
            segments: primarySegments,
            onSelected: (type) =>
                _cubit.changeDateFilter(DateFilterValue(type: type)),
          ),

          const SizedBox(height: 10),

          // ── 2. Network Filter Dropdown + Custom Date Range Picker ───────
          Row(
            children: [
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: fieldFill,
                    borderRadius: NetScopeTokens.inputBorderRadius,
                    border: Border.all(
                      color: colorScheme.outlineVariant,
                      width: NetScopeTokens.hairlineBorderWidth,
                    ),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: NetScopeTokens.minTouchTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: NetScopeTokens.spaceMd,
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int?>(
                          value: validNetworkValue,
                          isExpanded: true,
                          borderRadius: NetScopeTokens.inputBorderRadius,
                          dropdownColor: colorScheme.surfaceContainerLowest,
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                          items: [
                            DropdownMenuItem<int?>(
                              value: null,
                              child: Text(
                                l10n.filterAllNetworks,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            ...widget.networks.map(
                              (n) => DropdownMenuItem<int?>(
                                value: n.id,
                                child: Text(
                                  n.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            DropdownMenuItem<int?>(
                              value: UsageAnalysisState.unassignedNetworkValue,
                              child: Text(
                                l10n.unassigned,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          onChanged: _cubit.changeNetworkFilter,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: NetScopeTokens.spaceSm),
              Tooltip(
                message: l10n.analysisCustomDateRange,
                child: Material(
                  color: state.filter.type == DateFilterType.custom
                      ? colorScheme.primaryContainer
                      : fieldFill,
                  shape: RoundedRectangleBorder(
                    borderRadius: NetScopeTokens.inputBorderRadius,
                    side: BorderSide(
                      color: state.filter.type == DateFilterType.custom
                          ? colorScheme.primary
                          : colorScheme.outlineVariant,
                      width: NetScopeTokens.hairlineBorderWidth,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _pickCustomRange,
                    child: SizedBox(
                      width: NetScopeTokens.minTouchTarget,
                      height: NetScopeTokens.minTouchTarget,
                      child: Icon(
                        Icons.date_range_rounded,
                        size: 19,
                        color: state.filter.type == DateFilterType.custom
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          if (state.filter.type == DateFilterType.custom &&
              state.filter.customStart != null &&
              state.filter.customEnd != null) ...[
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: InkWell(
                onTap: _pickCustomRange,
                borderRadius: NetScopeTokens.smallBorderRadius,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Text(
                    state.filter.label(l10n),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.primary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          // ── Error Notice ────────────────────────────────────────────────
          if (state.errorMessage != null || state.errorCode != null) ...[
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.55),
                borderRadius: NetScopeTokens.innerCardBorderRadius,
                border: Border.all(
                  color: colorScheme.error.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 18,
                    color: colorScheme.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      localizeAppError(
                        l10n,
                        state.errorCode,
                        fallbackMessage:
                            state.errorMessage ?? l10n.usageAnalysisLoadFailed,
                      ),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _cubit.load,
                    child: Text(l10n.commonRetry),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // ── Loading / Empty / Main Analysis Card ────────────────────────
          if (state.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (isEmptyData)
            NetScopeCard(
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
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.65),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    hasActiveFilter
                        ? l10n.analysisNoMatchFilters
                        : l10n.analysisNoUsageYet,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    hasActiveFilter
                        ? l10n.analysisNoMatchDetail(
                            _networkLabel(l10n),
                            state.filter.label(l10n),
                          )
                        : l10n.analysisEmptyDetail,
                    style: theme.textTheme.bodyMedium?.copyWith(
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
            )
          else
            NetScopeCard(
              padding: const EdgeInsetsDirectional.all(NetScopeTokens.spaceLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Hero Row: Total Usage + Completed Session Count ─────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.analysisTotalUsageForPeriod(
                                state.filter.label(l10n),
                              ),
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                AppFormatters.formatBytes(
                                  state.data.totalBytes,
                                  locale: l10n.localeName,
                                ),
                                style: textStyles.displayLgMobile.copyWith(
                                  fontSize: 28,
                                  color: semantic.analytics,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: NetScopeTokens.spaceSm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            l10n.analysisCompletedLabel,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 118),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerEnd,
                              child: Text(
                                l10n.analysisCompletedSessionCount(
                                  state.data.sessionCount,
                                ),
                                style: theme.textTheme.titleMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: colorScheme.onSurface,
                                    )
                                    .withTabularFigures(),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // ── Download & Upload Inset Summary Pills ───────────────
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final dlTile = _DirectionSummaryPill(
                        label: l10n.metricDownload,
                        value: AppFormatters.formatBytes(
                          state.data.downloadBytes,
                          locale: l10n.localeName,
                        ),
                        valueColor: semantic.download,
                      );
                      final ulTile = _DirectionSummaryPill(
                        label: l10n.metricUpload,
                        value: AppFormatters.formatBytes(
                          state.data.uploadBytes,
                          locale: l10n.localeName,
                        ),
                        valueColor: semantic.upload,
                      );
                      if (constraints.maxWidth < 240) {
                        return Column(
                          children: [
                            dlTile,
                            const SizedBox(height: 8),
                            ulTile,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: dlTile),
                          const SizedBox(width: 10),
                          Expanded(child: ulTile),
                        ],
                      );
                    },
                  ),

                  // ── Record-Type Breakdown (MAN-04 / NFR-07) ─────────────
                  if (state.data.hasBreakdown) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (state.data.measuredBytes > 0)
                          NetScopeBadge(
                            label: l10n.analysisMeasuredBadge(
                              AppFormatters.formatBytes(
                                state.data.measuredBytes,
                                locale: l10n.localeName,
                              ),
                            ),
                            role: NetScopeSemanticRole.monitoring,
                          ),
                        if (state.data.recoveredBytes > 0)
                          NetScopeBadge(
                            label: l10n.analysisRecoveredBadge(
                              AppFormatters.formatBytes(
                                state.data.recoveredBytes,
                                locale: l10n.localeName,
                              ),
                            ),
                            role: NetScopeSemanticRole.download,
                          ),
                        if (state.data.manualBytes > 0)
                          NetScopeBadge(
                            label: l10n.analysisManualBadge(
                              AppFormatters.formatBytes(
                                state.data.manualBytes,
                                locale: l10n.localeName,
                              ),
                            ),
                            role: NetScopeSemanticRole.analytics,
                          ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 18),

                  // ── Daily Usage Stacked Chart Header + Legend ───────────
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: NetScopeTokens.spaceSm,
                    runSpacing: 4,
                    children: [
                      Text(
                        l10n.analysisDailyUsage,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _LegendDot(
                            color: semantic.download,
                            label: l10n.analysisLegendDown,
                          ),
                          const SizedBox(width: 12),
                          _LegendDot(
                            color: semantic.upload,
                            label: l10n.analysisLegendUp,
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  _DailyStackedUsageChart(
                    dailyUsage: state.data.dailyUsage,
                  ),

                  const SizedBox(height: 14),

                  // ── Reporting-Day Footnote ──────────────────────────────
                  Text(
                    l10n.analysisLocalMidnightFootnote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      height: 1.38,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AnalysisPeriodSegmentedBar extends StatelessWidget {
  final DateFilterType selectedType;
  final List<(DateFilterType, String)> segments;
  final ValueChanged<DateFilterType> onSelected;

  const _AnalysisPeriodSegmentedBar({
    required this.selectedType,
    required this.segments,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final activeFill = isDark
        ? colorScheme.surfaceContainerHigh
        : colorScheme.surfaceContainerLowest;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: NetScopeTokens.innerCardBorderRadius,
        border: Border.all(
          color: colorScheme.outlineVariant,
          width: NetScopeTokens.hairlineBorderWidth,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (final (type, label) in segments)
              Expanded(
                child: _PeriodSegmentItem(
                  label: label,
                  selected: selectedType == type,
                  activeFill: activeFill,
                  onTap: () => onSelected(type),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PeriodSegmentItem extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeFill;
  final VoidCallback onTap;

  const _PeriodSegmentItem({
    required this.label,
    required this.selected,
    required this.activeFill,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: NetScopeTokens.chipBorderRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: NetScopeTokens.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? activeFill : Colors.transparent,
                borderRadius: NetScopeTokens.chipBorderRadius,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: selected
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DirectionSummaryPill extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _DirectionSummaryPill({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textStyles = context.netScopeTextStyles;

    return NetScopeCard.inset(
      showBorder: true,
      borderColor: colorScheme.outlineVariant.withValues(alpha: 0.35),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      child: Row(
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  value,
                  style: textStyles.monoMd.copyWith(
                    fontWeight: FontWeight.w700,
                    color: valueColor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Stacked daily bar chart displaying real per-day Download (bottom series)
/// and Upload (top series) byte totals without fabricating ratios.
class _DailyStackedUsageChart extends StatelessWidget {
  final List<DailyUsage> dailyUsage;
  static const double _chartHeight = 148;
  static const double _maxBarWidth = 28;

  const _DailyStackedUsageChart({
    required this.dailyUsage,
  });

  static ({
    int maxScaleBytes,
    String topLabel,
    String midLabel,
    String zeroLabel,
  }) _resolveScale(int maxBytes, AppLocalizations l10n) {
    const kb = 1024;
    const mb = kb * 1024;
    const gb = mb * 1024;
    final locale = l10n.localeName;
    final isNonEn = !locale.startsWith('en');

    String fmtNumber(double v) {
      if (isNonEn) {
        return AppFormatters.formatPercentNumber(
          v,
          decimals: v % 1 == 0 ? 0 : 1,
          locale: locale,
        );
      }
      return (v % 1 == 0)
          ? v.toInt().toString()
          : v.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
    }

    if (maxBytes <= 0) {
      return (
        maxScaleBytes: gb,
        topLabel: '${fmtNumber(1)} ${l10n.unitGb}',
        midLabel: '${fmtNumber(0.5)} ${l10n.unitGb}',
        zeroLabel: '${fmtNumber(0)} ${l10n.unitGb}',
      );
    }

    int unitBytes;
    String unitName;
    if (maxBytes >= gb ~/ 2) {
      unitBytes = gb;
      unitName = l10n.unitGb;
    } else if (maxBytes >= mb ~/ 2) {
      unitBytes = mb;
      unitName = l10n.unitMb;
    } else if (maxBytes >= kb ~/ 2) {
      unitBytes = kb;
      unitName = l10n.unitKb;
    } else {
      unitBytes = 1;
      unitName = l10n.unitB;
    }

    final rawUnits = maxBytes / unitBytes;
    const steps = <double>[1, 2, 4, 6, 8, 10, 20, 40, 60, 100, 200, 500, 1000];
    double chosen = steps.last;
    for (final step in steps) {
      if (rawUnits <= step) {
        chosen = step;
        break;
      }
    }
    if (rawUnits > steps.last) {
      chosen = ((rawUnits / 100).ceil() * 100).toDouble();
    }

    String fmt(double v) {
      return '${fmtNumber(v)} $unitName';
    }

    return (
      maxScaleBytes: (chosen * unitBytes).round(),
      topLabel: fmt(chosen),
      midLabel: fmt(chosen / 2),
      zeroLabel: fmt(0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.netScopeColors;
    final textStyles = context.netScopeTextStyles;
    final l10n = AppLocalizations.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (dailyUsage.isEmpty) {
      return SizedBox(
        height: 96,
        child: Center(
          child: Text(
            l10n.analysisNoDailyBreakdown,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final maxBytes = dailyUsage
        .map((d) => max(d.totalBytes, d.downloadBytes + d.uploadBytes))
        .reduce(max);
    final scale = _resolveScale(maxBytes, l10n);
    final count = dailyUsage.length;
    final labelInterval = count > 10 ? (count > 20 ? 4 : 2) : 1;

    const xAxisHeight = 22.0;
    const plotHeight = _chartHeight - xAxisHeight;
    final axisStyle = textStyles.monoSm.copyWith(
      fontSize: 10.5,
      color: colorScheme.onSurfaceVariant,
    );

    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: _chartHeight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          SizedBox(
            width: 38,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(bottom: xAxisHeight),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(scale.topLabel, style: axisStyle),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(scale.midLabel, style: axisStyle),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(scale.zeroLabel, style: axisStyle),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              children: [
                SizedBox(
                  height: plotHeight,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _StackedGridPainter(
                            lineColor: colorScheme.outlineVariant.withValues(
                              alpha: isDark ? 0.55 : 0.7,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(count, (index) {
                          final day = dailyUsage[index];
                          final hasDirectionData =
                              (day.downloadBytes + day.uploadBytes) > 0;
                          final dlBytes = hasDirectionData
                              ? day.downloadBytes
                              : day.totalBytes;
                          final ulBytes =
                              hasDirectionData ? day.uploadBytes : 0;
                          final daySum = dlBytes + ulBytes;

                          if (daySum <= 0 || scale.maxScaleBytes <= 0) {
                            return const Expanded(child: SizedBox.shrink());
                          }

                          final totalPx = ((daySum / scale.maxScaleBytes)
                                      .clamp(0.06, 1.0)) *
                                  (plotHeight - 4);
                          final hasBoth = dlBytes > 0 && ulBytes > 0;
                          final gapPx = hasBoth && totalPx > 10 ? 2.0 : 0.0;
                          final usablePx = max(2.0, totalPx - gapPx);

                          final rawUlPx = usablePx * (ulBytes / daySum);
                          final double ulPx = ulBytes > 0
                              ? rawUlPx
                                  .clamp(min(4.0, usablePx * 0.5), usablePx)
                                  .toDouble()
                              : 0.0;
                          final double dlPx = dlBytes > 0
                              ? (usablePx - ulPx)
                                  .clamp(2.0, usablePx)
                                  .toDouble()
                              : 0.0;

                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 3),
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: _maxBarWidth,
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      if (ulPx > 0)
                                        Container(
                                          width: double.infinity,
                                          height: ulPx,
                                          decoration: BoxDecoration(
                                            color: semantic.upload,
                                            borderRadius: BorderRadius.circular(
                                              3.5,
                                            ),
                                          ),
                                        ),
                                      if (gapPx > 0) SizedBox(height: gapPx),
                                      if (dlPx > 0)
                                        Container(
                                          width: double.infinity,
                                          height: dlPx,
                                          decoration: BoxDecoration(
                                            color: semantic.download,
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: xAxisHeight,
                  child: Row(
                    children: List.generate(count, (index) {
                      final day = dailyUsage[index];
                      final isFirst = index == 0;
                      final isLast = index == count - 1;
                      final isStep = index % labelInterval == 0;
                      final showLabel = isFirst || isLast || isStep;
                      final label = AppFormatters.formatChartMonthDay(
                        day.date,
                        locale: l10n.localeName,
                      );

                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: showLabel
                              ? FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    style: axisStyle.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _StackedGridPainter extends CustomPainter {
  final Color lineColor;

  const _StackedGridPainter({required this.lineColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0;

    void drawDashed(double y) {
      const dash = 3.0;
      const gap = 3.0;
      double x = 0;
      while (x < size.width) {
        canvas.drawLine(Offset(x, y), Offset(min(x + dash, size.width), y), paint);
        x += dash + gap;
      }
    }

    drawDashed(0.5);
    drawDashed(size.height * 0.5);
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _StackedGridPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor;
}
