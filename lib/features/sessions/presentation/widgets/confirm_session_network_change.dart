import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';

/// Asks the user to confirm a *mid-session* network change.
///
/// Changing the classification while monitoring splits the running session, so
/// it is a deliberate decision: traffic measured so far keeps the previous
/// classification and only new traffic is recorded under [nextLabel].
Future<bool> confirmSessionNetworkChange(
  BuildContext context, {
  required String currentLabel,
  required String nextLabel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final colorScheme = theme.colorScheme;
      final l10n = AppLocalizations.of(ctx);
      return AlertDialog(
        scrollable: true,
        title: Text(l10n.confirmNetworkTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.confirmNetworkCurrent(currentLabel),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.confirmNetworkNext(nextLabel),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.confirmNetworkNote,
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.35,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.change),
          ),
        ],
      );
    },
  );

  return confirmed ?? false;
}
