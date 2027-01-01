import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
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
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        child: Column(
          children: [
            // Row 1: Network Filter
            Row(
              children: [
                const Icon(Icons.wifi_rounded, size: 18, color: Colors.indigo),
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
                      value: selectedNetworkId,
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
                        ...networks.map(
                          (net) => DropdownMenuItem<int?>(
                            value: net.id,
                            child: Text(net.name),
                          ),
                        ),
                        DropdownMenuItem<int?>(
                          value: SessionsState.unassignedNetworkValue,
                          child: Text(l10n.unassigned),
                        ),
                      ],
                      onChanged: onNetworkChanged,
                    ),
                  ),
                ),
              ],
            ),

            const Divider(height: 12),

            // Row 2: Date Filter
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
                      value: dateFilter.type,
                      isExpanded: true,
                      isDense: true,
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: DateFilterType.allTime,
                          child: Text(l10n.dateAllTime),
                        ),
                        DropdownMenuItem(
                          value: DateFilterType.today,
                          child: Text(l10n.dateToday),
                        ),
                        DropdownMenuItem(
                          value: DateFilterType.yesterday,
                          child: Text(l10n.dateYesterday),
                        ),
                        DropdownMenuItem(
                          value: DateFilterType.thisWeek,
                          child: Text(l10n.dateThisWeek),
                        ),
                        DropdownMenuItem(
                          value: DateFilterType.last7Days,
                          child: Text(l10n.dateLast7Days),
                        ),
                        DropdownMenuItem(
                          value: DateFilterType.last30Days,
                          child: Text(l10n.dateLast30Days),
                        ),
                        DropdownMenuItem(
                          value: DateFilterType.thisMonth,
                          child: Text(l10n.dateThisMonth),
                        ),
                        DropdownMenuItem(
                          value: DateFilterType.custom,
                          child: Text('${l10n.dateCustomRange}...'),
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
              ],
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
                  child: Text(
                    dateFilter.label(l10n),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.teal,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
