import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../l10n/generated/app_localizations.dart';

class NetworkAssignmentCard extends StatelessWidget {
  const NetworkAssignmentCard({
    super.key,
    required this.networks,
    required this.isActive,
    required this.isBusy,
    required this.selectedNetworkId,
    required this.onChanged,
    required this.onAddPressed,
  });

  final List<Network> networks;
  final bool isActive;
  final bool isBusy;
  final int? selectedNetworkId;
  final ValueChanged<int?> onChanged;
  final VoidCallback? onAddPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final validSelection =
        networks.any((n) => n.id == selectedNetworkId) ? selectedNetworkId : null;

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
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
                const Icon(Icons.wifi_rounded, size: 20, color: Colors.indigo),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.sessionNetworkTitle,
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
              Container(
                width: double.infinity,
                padding: const EdgeInsetsDirectional.symmetric(
                  vertical: 16,
                  horizontal: 12,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.25),
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.wifi_off_rounded,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                      size: 26,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.noSavedNetworksYet,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.saveNetworkToClassify,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FilledButton.tonalIcon(
                      onPressed: isBusy ? null : onAddPressed,
                      icon: const Icon(Icons.add, size: 16),
                      label: Text(l10n.addNetwork),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              InputDecorator(
                decoration: InputDecoration(
                  contentPadding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  isDense: true,
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int?>(
                    value: validSelection,
                    isExpanded: true,
                    isDense: true,
                    items: [
                      DropdownMenuItem<int?>(
                        value: null,
                        child: Text(l10n.unassigned),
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
                    ],
                    onChanged: isBusy ? null : onChanged,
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
