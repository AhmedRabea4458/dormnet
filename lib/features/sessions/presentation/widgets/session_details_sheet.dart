import 'package:flutter/material.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/database/app_database.dart';
import '../../data/repositories/sessions_repository.dart';
import 'manual_entry_sheet.dart';

class SessionDetailsSheet extends StatelessWidget {
  final SessionWithNetwork item;
  final SessionsRepository? sessionsRepository;
  final List<Network> networks;

  const SessionDetailsSheet({
    super.key,
    required this.item,
    this.sessionsRepository,
    this.networks = const [],
  });

  static Future<bool> show(
    BuildContext context,
    SessionWithNetwork item, {
    SessionsRepository? sessionsRepository,
    List<Network> networks = const [],
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SessionDetailsSheet(
        item: item,
        sessionsRepository: sessionsRepository,
        networks: networks,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final s = item.session;
    final duration = Duration(seconds: s.durationSeconds);
    final isUnassigned = s.networkId == null;
    final isDateOnly = !item.hasExactTimestamps;
    final showTimes = item.hasExactTimestamps && s.durationSeconds > 0;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header: network title, icon, session ID, type badge
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isUnassigned
                        ? colorScheme.surfaceContainerHighest
                        : Colors.indigo.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    isUnassigned
                        ? Icons.help_outline_rounded
                        : Icons.wifi_rounded,
                    color: isUnassigned
                        ? colorScheme.onSurfaceVariant
                        : Colors.indigo,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.networkName,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Text(
                            'Session #${s.id}',
                            style: TextStyle(
                              fontSize: 12,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          if (isUnassigned) ...[
                            const SizedBox(width: 6),
                            _Chip(
                              label: 'Unassigned',
                              color: Colors.deepOrange,
                              background: Colors.orange.withValues(alpha: 0.15),
                            ),
                          ],
                          if (item.isManual) ...[
                            const SizedBox(width: 6),
                            _Chip(
                              label: 'Manual',
                              color: Colors.teal,
                              background: Colors.teal.withValues(alpha: 0.12),
                            ),
                          ] else if (item.isRecovered) ...[
                            const SizedBox(width: 6),
                            _Chip(
                              label: 'Recovered',
                              color: Colors.purple,
                              background:
                                  Colors.purple.withValues(alpha: 0.12),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // ── Recovered Interruption Notice (REL-05) ────────────────────
            if (item.isRecovered) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: Colors.amber.shade900,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Recovered across an unexpected monitoring interruption. '
                        'Kept Unassigned and read-only for network reassignment because '
                        'the exact network during the gap cannot be verified.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.amber.shade900,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ── Hero Total Traffic Metric Card ─────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.swap_vert_rounded,
                        size: 18,
                        color: Colors.purple,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Total Traffic',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      AppFormatters.formatBytes(s.totalBytes),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${s.totalBytes} bytes',
                    style: TextStyle(
                      fontSize: 11,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Secondary Breakdown: Download & Upload ─────────────────────
            Card(
              elevation: 0,
              color: colorScheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  children: [
                    _DetailRow(
                      icon: Icons.arrow_downward_rounded,
                      color: Colors.blue,
                      label: 'Download',
                      formatted: AppFormatters.formatBytes(s.downloadBytes),
                      raw: '${s.downloadBytes} bytes',
                    ),
                    const Divider(height: 16),
                    _DetailRow(
                      icon: Icons.arrow_upward_rounded,
                      color: Colors.orange,
                      label: 'Upload',
                      formatted: AppFormatters.formatBytes(s.uploadBytes),
                      raw: '${s.uploadBytes} bytes',
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // ── Time & Duration Details ────────────────────────────────────
            Card(
              elevation: 0,
              color: colorScheme.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  children: [
                    if (isDateOnly) ...[
                      _TimeRow(
                        icon: Icons.calendar_today_outlined,
                        color: Colors.teal,
                        label: 'Date',
                        value: AppFormatters.formatDate(s.startTime),
                      ),
                      const Divider(height: 16),
                      _TimeRow(
                        icon: Icons.access_time_rounded,
                        color: colorScheme.onSurfaceVariant,
                        label: 'Time range',
                        value: 'Time not recorded (Date only)',
                      ),
                    ] else if (!showTimes) ...[
                      const _TimeRow(
                        icon: Icons.timer_off_outlined,
                        color: Colors.grey,
                        label: 'Duration',
                        value: 'Unknown duration',
                      ),
                      const Divider(height: 16),
                      _TimeRow(
                        icon: Icons.calendar_today_outlined,
                        color: Colors.teal,
                        label: 'Date',
                        value: AppFormatters.formatDate(s.startTime),
                      ),
                      const Divider(height: 16),
                      _TimeRow(
                        icon: Icons.access_time_rounded,
                        color: colorScheme.onSurfaceVariant,
                        label: 'Time range',
                        value: 'Time not recorded',
                      ),
                    ] else ...[
                      _TimeRow(
                        icon: Icons.timer_outlined,
                        color: Colors.teal,
                        label: 'Duration',
                        value: AppFormatters.formatDuration(duration),
                      ),
                      const Divider(height: 16),
                      _TimeRow(
                        icon: Icons.play_arrow_outlined,
                        color: Colors.green,
                        label: 'Started',
                        value: AppFormatters.formatDateTime(s.startTime),
                      ),
                      const Divider(height: 16),
                      _TimeRow(
                        icon: Icons.stop_circle_outlined,
                        color: Colors.red,
                        label: 'Ended',
                        value: AppFormatters.formatDateTime(s.endTime),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // ── Notes (manual only) ────────────────────────────────────────
            if (item.notes != null && item.notes!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                elevation: 0,
                color: colorScheme.surfaceContainerLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.notes_rounded,
                          size: 16,
                          color: colorScheme.onSurfaceVariant),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item.notes!,
                          style: TextStyle(
                            fontSize: 13,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 20),

            // ── Actions ────────────────────────────────────────────────────
            if (item.isManual && sessionsRepository != null) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final nav = Navigator.of(context);
                        final edited = await ManualEntrySheet.showEdit(
                          context,
                          sessionsRepository: sessionsRepository!,
                          networks: networks,
                          editSession: s,
                        );
                        if (edited) nav.pop(true);
                      },
                      icon: const Icon(Icons.edit_rounded, size: 16),
                      label: const Text('Edit'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _confirmDelete(context, sessionsRepository!),
                      icon: Icon(Icons.delete_outline_rounded,
                          size: 16, color: colorScheme.error),
                      label: Text('Delete',
                          style: TextStyle(color: colorScheme.error)),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: colorScheme.error),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],

            FilledButton.tonal(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    SessionsRepository repo,
  ) async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Entry'),
        content: const Text(
            'This will permanently delete this manual usage entry. This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await repo.deleteManualEntry(item.session.id);
      nav.pop(true);
      messenger.showSnackBar(
        const SnackBar(content: Text('Entry deleted.')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Delete failed: $e')),
      );
    }
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String formatted;
  final String raw;

  const _DetailRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.formatted,
    required this.raw,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
        const Spacer(),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatted,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: color,
              ),
            ),
            Text(
              raw,
              style: TextStyle(
                fontSize: 10,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TimeRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _TimeRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
        ),
        const Spacer(),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  final Color background;

  const _Chip({
    required this.label,
    required this.color,
    required this.background,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
