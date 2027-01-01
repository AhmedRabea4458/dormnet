import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/repositories/sessions_repository.dart';

class SessionCard extends StatelessWidget {
  final SessionWithNetwork item;
  final VoidCallback onTap;

  /// When [onSelectionChanged] is provided the card shows a checkbox, so
  /// Unassigned sessions can be selected for reassignment.
  final bool selected;
  final ValueChanged<bool>? onSelectionChanged;

  const SessionCard({
    super.key,
    required this.item,
    required this.onTap,
    this.selected = false,
    this.onSelectionChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final s = item.session;
    final duration = Duration(seconds: s.durationSeconds);
    final isDateOnly = !item.hasExactTimestamps;
    final startTimeStr = AppFormatters.formatTime(s.startTime, locale: locale);
    final endTimeStr = AppFormatters.formatTime(s.endTime, locale: locale);
    final isUnassigned = s.networkId == null;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 10),
      color: selected
          ? colorScheme.primaryContainer.withValues(alpha: 0.25)
          : colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected
              ? colorScheme.primary
              : colorScheme.outlineVariant.withValues(alpha: 0.4),
          width: selected ? 1.5 : 1.0,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Checkbox (if unassigned) + Network Name + Duration Pill
              Row(
                children: [
                  if (onSelectionChanged != null) ...[
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: selected,
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        onChanged: (value) =>
                            onSelectionChanged!(value ?? false),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Icon(
                    isUnassigned
                        ? Icons.help_outline_rounded
                        : Icons.wifi_rounded,
                    size: 16,
                    color: isUnassigned
                        ? colorScheme.onSurfaceVariant
                        : Colors.indigo,
                  ),
                  if (item.isManual) ...[
                    const SizedBox(width: 6),
                    _RecordTypeBadge(
                      label: l10n.manual,
                      color: Colors.teal,
                    ),
                  ] else if (item.isRecovered) ...[
                    const SizedBox(width: 6),
                    _RecordTypeBadge(
                      label: l10n.recovered,
                      color: Colors.purple,
                    ),
                  ] else ...[
                    const SizedBox(width: 6),
                    _RecordTypeBadge(
                      label: l10n.measured,
                      color: Colors.indigo,
                    ),
                  ],
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.localizedNetworkName(l10n),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isUnassigned
                            ? colorScheme.onSurfaceVariant
                            : colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Duration pill
                  Container(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.teal.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isDateOnly
                              ? Icons.event_note_outlined
                              : Icons.timer_outlined,
                          size: 12,
                          color: Colors.teal,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isDateOnly
                              ? l10n.dateOnly
                              : (s.durationSeconds == 0 && !item.isManual)
                                  ? l10n.unknown
                                  : AppFormatters.formatDuration(duration),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.teal,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // Row 2: Prominent Total Metric & Time Range
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.swap_vert_rounded,
                        size: 18,
                        color: Colors.purple,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        AppFormatters.formatBytes(s.totalBytes, locale: locale),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    isDateOnly
                        ? l10n.notRecorded
                        : '$startTimeStr – $endTimeStr',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Row 3: Secondary Down / Up metrics in a subtle container
              Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    // Download
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.arrow_downward_rounded,
                            size: 14,
                            color: Colors.blue,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              l10n.downPrefix(
                                AppFormatters.formatBytes(
                                  s.downloadBytes,
                                  locale: locale,
                                ),
                              ),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Upload
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.arrow_upward_rounded,
                            size: 14,
                            color: Colors.orange,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              l10n.upPrefix(
                                AppFormatters.formatBytes(
                                  s.uploadBytes,
                                  locale: locale,
                                ),
                              ),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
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
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordTypeBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _RecordTypeBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 6,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}
