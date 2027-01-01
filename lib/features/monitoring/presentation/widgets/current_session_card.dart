import 'package:flutter/material.dart';

import '../../../../core/services/wifi_traffic_service.dart';
import '../../../../core/utils/formatters.dart';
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
    this.locationPermission = LocationPermissionStatus.unknown,
    this.onRequestLocationPermission,
    this.onOpenLocationSettings,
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
  final LocationPermissionStatus locationPermission;
  final VoidCallback? onRequestLocationPermission;
  final VoidCallback? onOpenLocationSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final isActive = status == MonitoringStatus.active ||
        status == MonitoringStatus.connectionLost;
    final isLost = status == MonitoringStatus.connectionLost;

    final (statusLabel, statusColor) = switch (status) {
      MonitoringStatus.initial ||
      MonitoringStatus.inactive =>
        ('Idle', Colors.grey),
      MonitoringStatus.active => ('Monitoring', Colors.green),
      // Full message is shown in the Connection Lost notice below.
      MonitoringStatus.connectionLost => ('Connection lost', Colors.amber.shade800),
      MonitoringStatus.error => ('Error', Colors.red),
    };

    final ssidUnavailable =
        wifiConnected && (ssid == null || ssid!.isEmpty);

    final wifiStateLabel = !wifiConnected
        ? 'Wi-Fi: Not connected'
        : (ssidUnavailable
            ? 'Wi-Fi: Connected — Network name unavailable'
            : 'Wi-Fi: Connected');

    final assignmentLine = !isActive
        ? 'Session network: —'
        : isUnassigned
            ? 'Session network: Unassigned'
            : 'Session network: ${assignedNetworkName ?? 'Unassigned'}';

    final startBlockedOffline = !isActive && !wifiConnected;

    final isUnavailable = isActive && !measurementAvailable;
    final hasMeasuredBytes = (activeSession?.totalBytes ?? 0) > 0;
    final showUnavailableMetric = isUnavailable && !hasMeasuredBytes;

    // Metric values:
    // - Idle / stopped: dash `—`
    // - Active + unavailable with no confirmed bytes: `Unavailable` (never `0 B`)
    // - Active + valid zero bytes: `0 B`
    final totalDisplay = !isActive
        ? '—'
        : showUnavailableMetric
            ? 'Unavailable'
            : AppFormatters.formatBytes(activeSession?.totalBytes ?? 0);
    final downloadDisplay = !isActive
        ? '—'
        : showUnavailableMetric
            ? 'Unavailable'
            : AppFormatters.formatBytes(activeSession?.accumulatedDownload ?? 0);
    final uploadDisplay = !isActive
        ? '—'
        : showUnavailableMetric
            ? 'Unavailable'
            : AppFormatters.formatBytes(activeSession?.accumulatedUpload ?? 0);
    final durationDisplay =
        isActive ? AppFormatters.formatDuration(elapsed) : '—';

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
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
                const Expanded(
                  child: Text(
                    'Current Session',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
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
                        'Connection lost — measurement stopped',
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
                        'Traffic measurement unavailable on this device or Android version',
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
                          'SSID: "$ssid"',
                          style: TextStyle(
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ] else if (ssidUnavailable) ...[
                        const SizedBox(height: 4),
                        _buildSsidUnavailableNotice(context),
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
                          'Total Traffic',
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
                            'Last measured',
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
                    label: 'Download',
                    value: downloadDisplay,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SecondaryMetricTile(
                    icon: Icons.upload_rounded,
                    color: Colors.orange,
                    label: 'Upload',
                    value: uploadDisplay,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SecondaryMetricTile(
                    icon: Icons.timer_outlined,
                    color: Colors.teal,
                    label: 'Duration',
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
                  label: Text(isStarting ? 'Starting...' : 'Start Monitoring'),
                ),
              ),
              if (startBlockedOffline && !isBusy) ...[
                const SizedBox(height: 8),
                Text(
                  'Connect to Wi-Fi to start monitoring',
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
                  label: Text(isStopping ? 'Stopping...' : 'Stop Monitoring'),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Monitoring continues in the background — you can close the app.',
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

  Widget _buildSsidUnavailableNotice(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final readiness = locationPermission.readiness;

    final String explanation = switch (readiness) {
      SsidPermissionReadiness.permanentlyDenied =>
        'Android location permission is blocked in settings, so the Wi-Fi network name cannot be read. Monitoring and manual network labels still work.',
      SsidPermissionReadiness.locationServicesDisabled =>
        'Device Location is turned off in Android settings, so Android hides the Wi-Fi network name. Monitoring and manual network labels still work.',
      SsidPermissionReadiness.denied ||
      SsidPermissionReadiness.notRequested =>
        'Android location permission is required to read the Wi-Fi network name. Monitoring and manual network labels still work.',
      _ =>
        'Android permission may be required to read the Wi-Fi network name. Monitoring and manual network labels still work.',
    };

    final bool canPrompt = locationPermission.canRequestInApp;
    final VoidCallback? action = canPrompt
        ? (onRequestLocationPermission ?? onOpenLocationSettings)
        : (locationPermission.requiresSystemSettings
            ? (onOpenLocationSettings ?? onRequestLocationPermission)
            : (onRequestLocationPermission ?? onOpenLocationSettings));

    final String actionLabel = switch (readiness) {
      SsidPermissionReadiness.permanentlyDenied => 'Open App Settings',
      SsidPermissionReadiness.locationServicesDisabled =>
        'Open Location Settings',
      SsidPermissionReadiness.denied ||
      SsidPermissionReadiness.notRequested =>
        'Allow Permission',
      _ => onRequestLocationPermission != null
          ? 'Allow Permission'
          : 'Open Settings',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          explanation,
          style: TextStyle(
            fontSize: 11.5,
            color: colorScheme.onSurfaceVariant,
            height: 1.3,
          ),
        ),
        if (action != null) ...[
          const SizedBox(height: 2),
          TextButton.icon(
            onPressed: isBusy ? null : action,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: Icon(
              canPrompt
                  ? Icons.location_on_outlined
                  : Icons.settings_outlined,
              size: 14,
            ),
            label: Text(
              actionLabel,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ],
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
