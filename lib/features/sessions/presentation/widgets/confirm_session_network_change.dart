import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';

/// Asks the user to confirm a *mid-session* network change.
Future<bool> confirmSessionNetworkChange(
  BuildContext context, {
  required String currentLabel,
  required String nextLabel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final l10n = AppLocalizations.of(ctx);
      return AlertDialog(
        title: Text(l10n.confirmNetworkTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.confirmNetworkCurrent(currentLabel),
              style: const TextStyle(height: 1.4),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.confirmNetworkNext(nextLabel),
              style: const TextStyle(height: 1.4),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.confirmNetworkNote,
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
