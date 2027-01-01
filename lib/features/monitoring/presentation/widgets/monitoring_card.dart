import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../cubit/monitoring_state.dart';

class MonitoringCard extends StatelessWidget {
  const MonitoringCard({
    super.key,
    required this.status,
    required this.isBusy,
    required this.wifiConnected,
    required this.ssid,
    required this.assignedNetworkName,
    required this.isUnassigned,
    required this.onStart,
  });

  final MonitoringStatus status;
  final bool isBusy;
  final bool wifiConnected;
  final String? ssid;
  final String? assignedNetworkName;
  final bool isUnassigned;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isActive = status == MonitoringStatus.active ||
        status == MonitoringStatus.connectionLost;
    final (statusLabel, statusColor) = switch (status) {
      MonitoringStatus.initial ||
      MonitoringStatus.inactive =>
        (l10n.monitoringNotMonitoring, Colors.grey),
      MonitoringStatus.active => (l10n.statusMonitoring, Colors.green),
      MonitoringStatus.connectionLost =>
        (l10n.monitoringConnectionLostBadge, Colors.amber),
      MonitoringStatus.error => (l10n.statusError, Colors.red),
    };

    final wifiLine = !wifiConnected
        ? l10n.wifiNotConnected
        : (ssid != null && ssid!.isNotEmpty)
        ? l10n.wifiConnectedWithSsid(ssid!)
        : l10n.wifiConnectedNoSsid;

    final assignmentLine = !isActive
        ? l10n.sessionNetworkNone
        : isUnassigned
        ? l10n.sessionNetworkUnassigned
        : l10n.sessionNetworkNamed(assignedNetworkName ?? l10n.unassigned);

    // Starting requires an active Wi-Fi connection; an already running monitor
    // is never disabled by a temporary disconnect.
    final startBlockedOffline = !isActive && !wifiConnected;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isActive ? Icons.sensors_rounded : Icons.sensors_off_rounded,
                  size: 22,
                  color: statusColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.monitoringCardTitle,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 9, color: statusColor),
                      const SizedBox(width: 6),
                      Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  wifiConnected ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  size: 16,
                  color: wifiConnected ? Colors.indigo : Colors.grey,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(wifiLine, style: const TextStyle(fontSize: 13)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  isUnassigned
                      ? Icons.help_outline_rounded
                      : Icons.bookmark_outline_rounded,
                  size: 16,
                  color: Colors.teal,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    assignmentLine,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (!isActive) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: (isBusy || startBlockedOffline) ? null : onStart,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(l10n.start),
                ),
              ),
              if (startBlockedOffline && !isBusy) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.connectToWifiToStart,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ] else
              Text(
                l10n.monitoringBackgroundNoteMenu,
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.grey.shade600,
                  height: 1.3,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
