import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../features/sessions/data/repositories/reassignment_repository.dart';

/// Local audit trail of network reassignments (newest first).
///
/// Every row is one user action; a multi-session change is a single row, and an
/// undone change stays visible with an "Undone" badge instead of disappearing.
class ClassificationChangesSheet extends StatelessWidget {
  final ReassignmentRepository repository;

  const ClassificationChangesSheet({super.key, required this.repository});

  static Future<void> show(
    BuildContext context,
    ReassignmentRepository repository,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => ClassificationChangesSheet(repository: repository),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.history_rounded, color: Colors.indigo),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Classification changes',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              'Local record of reassignments. It never leaves this device.',
              style: TextStyle(fontSize: 12, color: theme.hintColor),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: FutureBuilder<List<ReassignmentHistoryEntry>>(
                future: repository.getHistory(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'Could not load the change history.',
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    );
                  }

                  final entries = snapshot.data ?? const [];
                  if (entries.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'No classification changes yet.',
                          style: TextStyle(fontSize: 13, color: theme.hintColor),
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    itemCount: entries.length,
                    separatorBuilder: (_, _) => const Divider(height: 18),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            entry.isUndone
                                ? Icons.undo_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 18,
                            color: entry.isUndone ? Colors.grey : Colors.teal,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${entry.sessionCount} '
                                  '${entry.sessionCount == 1 ? 'session' : 'sessions'}'
                                  ' → ${entry.targetNetworkName}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${AppFormatters.formatDate(entry.createdAt)} '
                                  '• ${AppFormatters.formatTime(entry.createdAt)}'
                                  '${entry.isUndone ? ' • Undone' : ''}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: theme.hintColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
