import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../features/sessions/data/repositories/reassignment_repository.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// Local audit trail of network reassignments (newest first).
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

  String _localizedTargetName(
    ReassignmentHistoryEntry entry,
    AppLocalizations l10n,
  ) {
    if (entry.targetNetworkId == null ||
        entry.targetNetworkName == 'Unknown Network') {
      return l10n.unknownNetwork;
    }
    if (entry.targetNetworkName == 'Deleted network') {
      return l10n.deletedNetwork;
    }
    return entry.targetNetworkName;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.history_rounded, color: Colors.indigo),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.classificationChangesTitle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  tooltip: l10n.commonClose,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Text(
              l10n.classificationChangesSubtitle,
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
                        l10n.classificationChangesLoadError,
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
                          l10n.classificationChangesEmpty,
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
                      final targetName = _localizedTargetName(entry, l10n);
                      final dateStr = AppFormatters.formatDate(
                        entry.createdAt,
                        locale: locale,
                      );
                      final timeStr = AppFormatters.formatTime(
                        entry.createdAt,
                        locale: locale,
                      );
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
                                  l10n.classificationChangesEntry(
                                    entry.sessionCount,
                                    targetName,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$dateStr • $timeStr'
                                  '${entry.isUndone ? ' • ${l10n.undone}' : ''}',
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
