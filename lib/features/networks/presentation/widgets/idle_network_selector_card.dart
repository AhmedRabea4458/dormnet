import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../l10n/generated/app_localizations.dart';

/// Idle-state card for choosing the network that will label the NEXT session.
class IdleNetworkSelectorCard extends StatelessWidget {
  const IdleNetworkSelectorCard({
    super.key,
    required this.networks,
    required this.selectedNetworkId,
    required this.isBusy,
    required this.onChanged,
    required this.onAddPressed,
  });

  final List<Network> networks;
  final int? selectedNetworkId;
  final bool isBusy;
  final ValueChanged<int?>? onChanged;
  final VoidCallback? onAddPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final validSelection =
        networks.any((n) => n.id == selectedNetworkId) ? selectedNetworkId : null;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.label_outline_rounded,
                    size: 18, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.nextSessionNetworkTitle,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                TextButton.icon(
                  onPressed: isBusy ? null : onAddPressed,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(l10n.addNetwork),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding:
                        const EdgeInsetsDirectional.symmetric(horizontal: 8),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (networks.isEmpty)
              Text(
                l10n.noSavedNetworksUnassigned,
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              )
            else
              InputDecorator(
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int?>(
                    value: validSelection,
                    isExpanded: true,
                    isDense: true,
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.onSurface,
                    ),
                    items: [
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text(l10n.unassigned),
                      ),
                      ...networks.map(
                        (net) => DropdownMenuItem<int?>(
                          value: net.id,
                          child: Text(net.name),
                        ),
                      ),
                    ],
                    onChanged: isBusy ? null : onChanged,
                  ),
                ),
              ),
            const SizedBox(height: 6),
            Text(
              l10n.labelsNote,
              style: TextStyle(
                fontSize: 11,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
