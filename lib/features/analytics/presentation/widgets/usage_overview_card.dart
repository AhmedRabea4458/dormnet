import 'package:flutter/material.dart';

import '../../../../core/theme/netscope_design_system.dart';
import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/date_filter.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/localized_errors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../core/widgets/usage_bar_chart.dart';
import '../../domain/entities/usage_data.dart';

class UsageOverviewCard extends StatelessWidget {
  final UsageOverviewData overviewData;
  final List<DailyUsage> dailyUsage;
  final DateFilterValue filter;
  final bool isLoading;
  final String? errorMessage;
  final AppErrorCode? errorCode;
  final ValueChanged<DateFilterValue> onFilterChanged;
  final VoidCallback? onRetry;

  const UsageOverviewCard({
    super.key,
    required this.overviewData,
    required this.dailyUsage,
    required this.filter,
    required this.isLoading,
    this.errorMessage,
    this.errorCode,
    required this.onFilterChanged,
    this.onRetry,
  });

  Future<void> _pickCustomRange(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 5),
      initialDateRange:
          (filter.customStart != null && filter.customEnd != null)
              ? DateTimeRange(
                  start: filter.customStart!,
                  end: filter.customEnd!,
                )
              : DateTimeRange(
                  start: now.subtract(const Duration(days: 7)),
                  end: now,
                ),
    );
    if (picked != null) {
      onFilterChanged(
        DateFilterValue(
          type: DateFilterType.custom,
          customStart: picked.start,
          customEnd: picked.end,
        ),
      );
    }
  }

  /// Zero-fills [dailyUsage] across the selected period so the chart renders
  /// one consistent slot per day.
  List<DailyUsage> _paddedDailyUsage() {
    final (start, end) = filter.toDateRange();
    if (start == null || end == null) return dailyUsage;

    final startDay = DateTime(start.year, start.month, start.day);
    final endDay = DateTime(end.year, end.month, end.day);
    final dayCount = endDay.difference(startDay).inDays + 1;
    if (dayCount <= 0 || dayCount > 62) return dailyUsage;

    final byDay = {
      for (final d in dailyUsage)
        DateTime(d.date.year, d.date.month, d.date.day): d.totalBytes,
    };
    return [
      for (var i = 0; i < dayCount; i++)
        DailyUsage(
          date: startDay.add(Duration(days: i)),
          totalBytes: byDay[startDay.add(Duration(days: i))] ?? 0,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.netScopeColors;
    final l10n = AppLocalizations.of(context);

    return NetScopeCard(
      padding: const EdgeInsetsDirectional.all(NetScopeTokens.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header + Segmented Period Control ───────────────────────────
          LayoutBuilder(
            builder: (context, constraints) {
              final titleBlock = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.overviewTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.overviewRecordedNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (filter.type == DateFilterType.custom &&
                      filter.customStart != null &&
                      filter.customEnd != null) ...[
                    const SizedBox(height: 4),
                    InkWell(
                      onTap: () => _pickCustomRange(context),
                      borderRadius: NetScopeTokens.smallBorderRadius,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(
                          filter.label(AppLocalizations.of(context)),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.primary,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              );

              final periodControl = _PeriodSegmentedControl(
                currentType: filter.type,
                onSelect: (type) {
                  if (type == DateFilterType.custom) {
                    _pickCustomRange(context);
                  } else {
                    onFilterChanged(DateFilterValue(type: type));
                  }
                },
              );

              if (constraints.maxWidth < 290) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    titleBlock,
                    const SizedBox(height: NetScopeTokens.spaceSm),
                    periodControl,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: titleBlock),
                  const SizedBox(width: NetScopeTokens.spaceSm),
                  periodControl,
                ],
              );
            },
          ),

          const SizedBox(height: 14),

          if (isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: CircularProgressIndicator(),
              ),
            )
          else if (errorMessage != null || errorCode != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: 16,
                horizontal: 12,
              ),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.45),
                borderRadius: NetScopeTokens.innerCardBorderRadius,
                border: Border.all(
                  color: colorScheme.error.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 28,
                    color: colorScheme.error,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    localizeAppError(
                      l10n,
                      errorCode,
                      fallbackMessage:
                          errorMessage ?? l10n.usageOverviewLoadFailed,
                    ),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (onRetry != null) ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: Text(AppLocalizations.of(context).commonRetry),
                    ),
                  ],
                ],
              ),
            )
          else ...[
            // ── Three Horizontal Summary Tiles: Total | Download | Upload ─
            Row(
              children: [
                Expanded(
                  child: _OverviewMetricTile(
                    label: l10n.metricTotal,
                    value: AppFormatters.formatBytes(
                      overviewData.totalBytes,
                      locale: l10n.localeName,
                    ),
                    valueColor: semantic.analytics,
                  ),
                ),
                const SizedBox(width: NetScopeTokens.spaceSm),
                Expanded(
                  child: _OverviewMetricTile(
                    label: l10n.metricDownload,
                    value: AppFormatters.formatBytes(
                      overviewData.downloadBytes,
                      locale: l10n.localeName,
                    ),
                    valueColor: semantic.download,
                  ),
                ),
                const SizedBox(width: NetScopeTokens.spaceSm),
                Expanded(
                  child: _OverviewMetricTile(
                    label: l10n.metricUpload,
                    value: AppFormatters.formatBytes(
                      overviewData.uploadBytes,
                      locale: l10n.localeName,
                    ),
                    valueColor: semantic.upload,
                  ),
                ),
              ],
            ),

            const SizedBox(height: NetScopeTokens.spaceLg),

            if (overviewData.totalBytes == 0)
              NetScopeCard.inset(
                showBorder: true,
                borderColor: colorScheme.outlineVariant.withValues(alpha: 0.45),
                padding: const EdgeInsetsDirectional.symmetric(
                  vertical: 20,
                  horizontal: 12,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    children: [
                      Icon(
                        Icons.history_toggle_off_rounded,
                        size: 28,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: NetScopeTokens.spaceSm),
                      Text(
                        l10n.overviewNoSessionsTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontSize: 13.5,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.overviewNoSessionsSubtitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              UsageBarChart(dailyUsage: _paddedDailyUsage()),
          ],
        ],
      ),
    );
  }
}

class _OverviewMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _OverviewMetricTile({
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
        horizontal: 10,
        vertical: 10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              value,
              style: textStyles.monoMd.copyWith(
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodSegmentedControl extends StatelessWidget {
  final DateFilterType currentType;
  final ValueChanged<DateFilterType> onSelect;

  const _PeriodSegmentedControl({
    required this.currentType,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final is7d = currentType == DateFilterType.last7Days;
    final is30d = currentType == DateFilterType.last30Days;
    final isOther = !is7d && !is30d;

    final otherLabel = switch (currentType) {
      DateFilterType.today => l10n.periodShortToday,
      DateFilterType.yesterday => l10n.periodShortYesterday,
      DateFilterType.thisMonth => l10n.periodShortThisMonth,
      DateFilterType.custom => '•••',
      _ => null,
    };

    final activeFill = isDark
        ? colorScheme.surfaceContainerHigh
        : colorScheme.surfaceContainerLowest;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: colorScheme.outlineVariant,
          width: NetScopeTokens.hairlineBorderWidth,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _SegmentButton(
              label: l10n.periodShort7Days,
              tooltip: l10n.dateLast7Days,
              selected: is7d,
              activeFill: activeFill,
              onTap: () => onSelect(DateFilterType.last7Days),
            ),
            _SegmentButton(
              label: l10n.periodShort30Days,
              tooltip: l10n.dateLast30Days,
              selected: is30d,
              activeFill: activeFill,
              onTap: () => onSelect(DateFilterType.last30Days),
            ),
            PopupMenuButton<DateFilterType>(
              tooltip: l10n.periodMoreOptions,
              initialValue: currentType,
              onSelected: onSelect,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 168),
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: DateFilterType.today,
                  child: Text(AppLocalizations.of(ctx).dateToday),
                ),
                PopupMenuItem(
                  value: DateFilterType.yesterday,
                  child: Text(AppLocalizations.of(ctx).dateYesterday),
                ),
                PopupMenuItem(
                  value: DateFilterType.last7Days,
                  child: Text(AppLocalizations.of(ctx).dateLast7Days),
                ),
                PopupMenuItem(
                  value: DateFilterType.last30Days,
                  child: Text(AppLocalizations.of(ctx).dateLast30Days),
                ),
                PopupMenuItem(
                  value: DateFilterType.thisMonth,
                  child: Text(AppLocalizations.of(ctx).dateThisMonth),
                ),
                PopupMenuItem(
                  value: DateFilterType.custom,
                  child: Text(AppLocalizations.of(ctx).dateCustomRange),
                ),
              ],
              child: SizedBox(
                width: NetScopeTokens.minTouchTarget,
                height: NetScopeTokens.minTouchTarget,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 7,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isOther ? activeFill : Colors.transparent,
                      borderRadius: NetScopeTokens.smallBorderRadius,
                    ),
                    child: Center(
                      child: otherLabel != null
                          ? Text(
                              otherLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            )
                          : Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: colorScheme.onSurfaceVariant,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final String tooltip;
  final bool selected;
  final Color activeFill;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.tooltip,
    required this.selected,
    required this.activeFill,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: NetScopeTokens.smallBorderRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: NetScopeTokens.minTouchTarget,
            minHeight: NetScopeTokens.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? activeFill : Colors.transparent,
                borderRadius: NetScopeTokens.smallBorderRadius,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: selected
                          ? colorScheme.primary
                          : colorScheme.onSurfaceVariant,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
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
