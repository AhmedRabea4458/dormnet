import 'package:flutter/material.dart';

import '../../domain/entities/wifi_detection.dart';

class NetworkConfirmationCard extends StatelessWidget {
  const NetworkConfirmationCard({
    super.key,
    required this.detection,
    required this.isBusy,
    required this.onConfirm,
    required this.onKeepUnassigned,
  });

  final WifiDetection detection;
  final bool isBusy;
  final VoidCallback onConfirm;
  final VoidCallback onKeepUnassigned;

  @override
  Widget build(BuildContext context) {
    final matched = detection.matchedNetwork;
    final title = matched != null
        ? 'Saved network detected'
        : 'New network detected';

    final description = matched != null
        ? '“${detection.ssid}” matches your saved profile “${matched.name}”. '
            'Use it for this session? Traffic measured so far stays Unassigned.'
        : '“${detection.ssid}” is not saved yet. Add it and use it for this '
            'session? Traffic measured so far stays Unassigned.';

    return Card(
      elevation: 1,
      color: Colors.amber.withValues(alpha: 0.10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.amber.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.notification_important_rounded,
                  size: 20,
                  color: Colors.orange,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(fontSize: 13, height: 1.35),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: isBusy ? null : onKeepUnassigned,
                  child: const Text('Keep unassigned'),
                ),
                const SizedBox(width: 4),
                FilledButton(
                  onPressed: isBusy ? null : onConfirm,
                  child: Text(
                    matched != null ? 'Use “${matched.name}”' : 'Add & use',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
