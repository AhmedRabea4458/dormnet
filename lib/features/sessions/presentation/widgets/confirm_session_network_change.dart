import 'package:flutter/material.dart';

/// Asks the user to confirm a *mid-session* network change.
///
/// Changing the classification while monitoring splits the running session, so
/// it is a deliberate decision: traffic measured so far keeps the previous
/// classification and only new traffic is recorded under [nextLabel].
///
/// Returns true only when the user explicitly confirmed the change.
Future<bool> confirmSessionNetworkChange(
  BuildContext context, {
  required String currentLabel,
  required String nextLabel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      return AlertDialog(
        title: const Text('Change session network?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Traffic measured so far stays recorded as “$currentLabel”.',
              style: const TextStyle(height: 1.4),
            ),
            const SizedBox(height: 10),
            Text(
              'New traffic is recorded as “$nextLabel”. Monitoring keeps '
              'running.',
              style: const TextStyle(height: 1.4),
            ),
            const SizedBox(height: 12),
            Text(
              'Only one network can be active at a time, so history gets a '
              'separate entry for each part.',
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: theme.hintColor,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Change'),
          ),
        ],
      );
    },
  );

  return confirmed ?? false;
}
