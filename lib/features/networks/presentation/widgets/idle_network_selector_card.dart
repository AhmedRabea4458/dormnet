import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';

/// Idle-state card for choosing the network that will label the NEXT session.
///
/// Separated from [CurrentSessionCard] so the monitoring card stays focused
/// on status and metrics. Shown only while monitoring is idle; while a
/// session is running the active `NetworkAssignmentCard` takes over.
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
    final validSelection =
        networks.any((n) => n.id == selectedNetworkId) ? selectedNetworkId : null;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.label_outline_rounded,
                    size: 18, color: colorScheme.primary),
                const SizedBox(width: 8),
                const Text(
                  'Network for next session',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: isBusy ? null : onAddPressed,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: const Text('Add Network'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (networks.isEmpty)
              Text(
                'No saved networks. Sessions will start as Unassigned.',
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              )
            else
              InputDecorator(
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Unassigned'),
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
              'Labels sessions for reporting. Does not connect device to Wi-Fi.',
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
