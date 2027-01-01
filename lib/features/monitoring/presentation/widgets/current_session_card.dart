import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/entities/active_session_state.dart';
import '../cubit/monitoring_state.dart';

/// Consolidated card displaying status, Wi-Fi identity, session classification,
/// hero Live Usage metrics, and primary Start/Stop actions.
class CurrentSessionCard extends StatelessWidget {
  const CurrentSessionCard({
    super.key,
    required this.status,
    required this.isBusy,
    required this.isStarting,
    required this.isStopping,
    required this.wifiConnected,
    required this.ssid,
    required this.assignedNetworkName,
    required this.isUnassigned,
    required this.activeSession,
    required this.elapsed,
    required this.onStart,
    required this.onStop,
    this.measurementAvailable = true,
  });

  final MonitoringStatus status;
  final bool isBusy;
  final bool isStarting;
  final bool isStopping;
  final bool wifiConnected;
  final String? ssid;
  final String? assignedNetworkName;
  final bool isUnassigned;
  final ActiveSessionState? activeSession;
  final Duration elapsed;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final bool measurementAvailable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;

    final isActive = status == MonitoringStatus.active ||
        status == MonitoringStatus.connectionLost;
    final isLost = status == MonitoringStatus.connectionLost;

    final (statusLabel, statusColor) = switch (status) {
      MonitoringStatus.initial ||
      MonitoringStatus.inactive =>
        (l10n.statusIdle, Colors.grey),
      MonitoringStatus.active => (l10n.statusMonitoring, Colors.green),
      // Full message is shown in the Connection Lost notice below.
      MonitoringStatus.connectionLost =>
        (l10n.statusConnectionLost, Colors.amber.shade800),
      MonitoringStatus.error => (l10n.statusError, Colors.red),
    };

    final wifiStateLabel = !wifiConnected
        ? l10n.wifiNotConnected
        : ((ssid != null && ssid!.isNotEmpty)
            ? l10n.wifiConnected
            : l10n.wifiConnectedNoSsid);

    final assignmentLine = !isActive
        ? l10n.sessionNetworkNone
        : isUnassigned
            ? l10n.sessionNetworkUnassigned
            : l10n.sessionNetworkNamed(assignedNetworkName ?? l10n.unassigned);

    final startBlockedOffline = !isActive && !wifiConnected;

    final isUnavailable = isActive && !measurementAvailable;
    final hasMeasuredBytes = (activeSession?.totalBytes ?? 0) > 0;
    final showUnavailableMetric = isUnavailable && !hasMeasuredBytes;

    final totalDisplay = !isActive
        ? '—'
        : showUnavailableMetric
            ? l10n.unavailableValue
            : AppFormatters.formatBytes(
                activeSession?.totalBytes ?? 0,
                locale: locale,
              );
    final downloadDisplay = !isActive
        ? '—'
        : showUnavailableMetric
            ? l10n.unavailableValue
            : AppFormatters.formatBytes(
                activeSession?.accumulatedDownload ?? 0,
                locale: locale,
              );
    final uploadDisplay = !isActive
        ? '—'
        : showUnavailableMetric
            ? l10n.unavailableValue
            : AppFormatters.formatBytes(
                activeSession?.accumulatedUpload ?? 0,
                locale: locale,
              );
    final durationDisplay =
        isActive ? AppFormatters.formatDuration(elapsed) : '—';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header: Title & Status Badge ──────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  isActive ? Icons.sensors_rounded : Icons.sensors_off_rounded,
                  size: 22,
                  color: statusColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.currentSessionTitle,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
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
                      Icon(Icons.circle, size: 8, color: statusColor),
                      const SizedBox(width: 5),
                      Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ── Connection Lost Notice (Slice 3) ───────────────────────────
            if (isLost) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.wifi_off_rounded,
                      size: 16,
                      color: Colors.amber.shade900,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.connectionLostNotice,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ── Measurement Unavailable Notice (REL-02) ──────────────────
            if (isUnavailable) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.amber.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: Colors.amber.shade900,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.measurementUnavailable,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.amber.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // ── Wi-Fi & Network Classification details ─────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  wifiConnected ? Icons.wifi_rounded : Icons.wifi_off_rounded,
                  size: 16,
                  color: wifiConnected ? Colors.indigo : Colors.grey,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wifiStateLabel,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: wifiConnected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                      if (wifiConnected &&
                          ssid != null &&
                          ssid!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          l10n.ssidLine(ssid!),
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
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
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Primary Hero Metric: Total Traffic ─────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.swap_vert_rounded,
                        size: 18,
                        color: Colors.purple.shade600,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          l10n.totalTraffic,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isLost || (isUnavailable && hasMeasuredBytes)) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            l10n.lastMeasured,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      totalDisplay,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Secondary Metrics: Download, Upload, Duration ───────────────
            Row(
              children: [
                Expanded(
                  child: _SecondaryMetricTile(
                    icon: Icons.download_rounded,
                    color: Colors.blue,
                    label: l10n.metricDownload,
                    value: downloadDisplay,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SecondaryMetricTile(
                    icon: Icons.upload_rounded,
                    color: Colors.orange,
                    label: l10n.metricUpload,
                    value: uploadDisplay,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SecondaryMetricTile(
                    icon: Icons.timer_outlined,
                    color: Colors.teal,
                    label: l10n.metricDuration,
                    value: durationDisplay,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── Primary Actions: Start / Stop ──────────────────────────────
            if (!isActive) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed:
                      (isBusy || startBlockedOffline) ? null : onStart,
                  icon: isStarting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.play_arrow_rounded),
                  label: Text(isStarting ? l10n.starting : l10n.startMonitoring),
                ),
              ),
              if (startBlockedOffline && !isBusy) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.connectToWifiToStart,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ] else ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isBusy ? null : onStop,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(
                      color: colorScheme.error.withValues(alpha: 0.5),
                    ),
                  ),
                  icon: isStopping
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.error,
                          ),
                        )
                      : const Icon(Icons.stop_rounded),
                  label: Text(isStopping ? l10n.stopping : l10n.stopMonitoring),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.monitoringBackgroundNote,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                  height: 1.3,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SecondaryMetricTile extends StatelessWidget {
  const _SecondaryMetricTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          // Icon + label scale down together on narrow tiles instead of
          // truncating the label.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
