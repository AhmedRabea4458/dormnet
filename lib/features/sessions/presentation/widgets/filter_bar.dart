import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/netscope_design_system.dart';
import '../../../../core/utils/date_filter.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../cubit/sessions_state.dart';

class HistoryFilterBar extends StatelessWidget {
  final List<Network> networks;
  final int? selectedNetworkId;
  final DateFilterValue dateFilter;
  final ValueChanged<int?> onNetworkChanged;
  final ValueChanged<DateFilterValue> onDateFilterChanged;

  const HistoryFilterBar({
    super.key,
    required this.networks,
    required this.selectedNetworkId,
    required this.dateFilter,
    required this.onNetworkChanged,
    required this.onDateFilterChanged,
  });

  Future<void> _handleDateSelection(
    BuildContext context,
    DateFilterType type,
  ) async {
    if (type == DateFilterType.custom) {
      final now = DateTime.now();
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime(now.year + 5),
        initialDateRange:
            (dateFilter.customStart != null && dateFilter.customEnd != null)
                ? DateTimeRange(
                    start: dateFilter.customStart!,
                    end: dateFilter.customEnd!,
                  )
                : DateTimeRange(
                    start: now.subtract(const Duration(days: 7)),
                    end: now,
                  ),
      );

      if (picked != null) {
        onDateFilterChanged(
          DateFilterValue(
            type: DateFilterType.custom,
            customStart: picked.start,
            customEnd: picked.end,
          ),
        );
      }
    } else {
      onDateFilterChanged(DateFilterValue(type: type));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final validNetworkValue = selectedNetworkId == null ||
            selectedNetworkId == SessionsState.unassignedNetworkValue ||
            networks.any((n) => n.id == selectedNetworkId)
        ? selectedNetworkId
        : null;

    final fieldFill = isDark
        ? colorScheme.surfaceContainerLow
        : colorScheme.surfaceContainerLowest;

    Widget buildNetworkColumn() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.filterNetworkField,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          DecoratedBox(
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
                      ...networks.map(
                        (net) => DropdownMenuItem<int?>(
                          value: net.id,
                          child: Text(
                            net.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      DropdownMenuItem<int?>(
                        value: SessionsState.unassignedNetworkValue,
                        child: Text(
                          l10n.unassigned,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    onChanged: onNetworkChanged,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    Widget buildPeriodColumn() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.filterPeriodField,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          DecoratedBox(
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
                  child: DropdownButton<DateFilterType>(
                    value: dateFilter.type,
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
                      DropdownMenuItem(
                        value: DateFilterType.allTime,
                        child: Text(
                          l10n.dateAllTime,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: DateFilterType.today,
                        child: Text(
                          l10n.dateToday,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: DateFilterType.yesterday,
                        child: Text(
                          l10n.dateYesterday,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: DateFilterType.thisWeek,
                        child: Text(
                          l10n.dateThisWeek,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: DateFilterType.last7Days,
                        child: Text(
                          l10n.dateLast7Days,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: DateFilterType.last30Days,
                        child: Text(
                          l10n.dateLast30Days,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: DateFilterType.thisMonth,
                        child: Text(
                          l10n.dateThisMonth,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      DropdownMenuItem(
                        value: DateFilterType.custom,
                        child: Text(
                          l10n.dateCustomRangeEllipsis,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    onChanged: (newType) {
                      if (newType != null) {
                        _handleDateSelection(context, newType);
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 250) {
              return Column(
                children: [
                  buildNetworkColumn(),
                  const SizedBox(height: NetScopeTokens.spaceSm),
                  buildPeriodColumn(),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: buildNetworkColumn()),
                const SizedBox(width: 10),
                Expanded(child: buildPeriodColumn()),
              ],
            );
          },
        ),
        if (dateFilter.type == DateFilterType.custom &&
            dateFilter.customStart != null &&
            dateFilter.customEnd != null) ...[
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: InkWell(
              onTap: () =>
                  _handleDateSelection(context, DateFilterType.custom),
              borderRadius: NetScopeTokens.smallBorderRadius,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  dateFilter.label(l10n),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
