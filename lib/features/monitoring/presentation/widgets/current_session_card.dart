import 'package:flutter/material.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/services/wifi_traffic_service.dart';
import '../../../../core/theme/netscope_design_system.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/active_session_state.dart';
import '../cubit/monitoring_state.dart';

/// Unified primary Dashboard card presenting live monitoring status, Wi-Fi
/// connection identity, hero traffic totals (Total, Download, Upload),
/// elapsed duration, Session Network Label selector, honesty disclaimer, and
/// primary Start/Stop Monitoring action.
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
    this.networks,
    this.selectedNetworkId,
    this.onNetworkChanged,
    this.onAddNetworkPressed,
    this.locationPermission,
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

  /// Optional embedded Session Network Label selector configuration.
  final List<Network>? networks;
  final int? selectedNetworkId;
  final ValueChanged<int?>? onNetworkChanged;
  final VoidCallback? onAddNetworkPressed;
  final LocationPermissionStatus? locationPermission;
  final VoidCallback? onRequestLocationPermission;
  final VoidCallback? onOpenLocationSettings;

  static String _formatHhMmSs(Duration duration, {String? locale}) {
    final zero = AppFormatters.formatInt(0, locale: locale);
    String two(int value) {
      final s = AppFormatters.formatInt(value, locale: locale);
      return s.length < 2 ? '$zero$s' : s;
    }

    if (duration.isNegative) return '${two(0)}:${two(0)}:${two(0)}';
    final h = two(duration.inHours);
    final m = two(duration.inMinutes % 60);
    final s = two(duration.inSeconds % 60);
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.netScopeColors;
    final textStyles = context.netScopeTextStyles;
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;
    final isDark = theme.brightness == Brightness.dark;

    final isActive = status == MonitoringStatus.active ||
        status == MonitoringStatus.connectionLost;
    final isLost = status == MonitoringStatus.connectionLost;

    final (statusLabel, badgeRole, secondaryStatus) = switch (status) {
      MonitoringStatus.initial || MonitoringStatus.inactive => (
          l10n.statusIdle,
          NetScopeSemanticRole.neutral,
          wifiConnected ? l10n.currentReadyToMonitor : l10n.currentOffline,
        ),
      MonitoringStatus.active => (
          l10n.statusMonitoring,
          NetScopeSemanticRole.monitoring,
          l10n.currentBackgroundActive,
        ),
      MonitoringStatus.connectionLost => (
          l10n.statusConnectionLost,
          NetScopeSemanticRole.warning,
          l10n.currentWaitingForWifi,
        ),
      MonitoringStatus.error => (
          l10n.statusError,
          NetScopeSemanticRole.error,
          l10n.currentActionRequired,
        ),
    };

    final wifiLine = !wifiConnected
        ? l10n.wifiNotConnected
        : (ssid != null && ssid!.isNotEmpty)
            ? l10n.wifiConnectedWithSsid(ssid!)
            : l10n.wifiConnectedNoSsid;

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
        isActive ? _formatHhMmSs(elapsed, locale: locale) : '—';

    final savedNetworks = networks;
    final validSelectedNetworkId = (savedNetworks != null &&
            savedNetworks.any((n) => n.id == selectedNetworkId))
        ? selectedNetworkId
        : null;

    final resolvedTagLabel = isActive
        ? (isUnassigned ? null : assignedNetworkName)
        : (validSelectedNetworkId != null
            ? savedNetworks
                ?.where((n) => n.id == validSelectedNetworkId)
                .firstOrNull
                ?.name
            : null);

    return NetScopeCard(
      padding: const EdgeInsetsDirectional.all(NetScopeTokens.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Row 1: Monitoring Pill + Background Status + Duration ───────
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: NetScopeTokens.spaceSm,
                      runSpacing: NetScopeTokens.spaceXs,
                      children: [
                        NetScopeBadge.pill(
                          label: statusLabel,
                          role: badgeRole,
                        ),
                        Text(
                          secondaryStatus,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: NetScopeTokens.spaceSm),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsetsDirectional.only(top: 2),
                          child: Icon(
                            wifiConnected
                                ? Icons.wifi_rounded
                                : Icons.wifi_off_rounded,
                            size: 16,
                            color: wifiConnected
                                ? colorScheme.primary
                                : colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: NetScopeTokens.spaceSm),
                        Expanded(
                          child: Text(
                            wifiLine,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: NetScopeTokens.spaceMd),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    l10n.metricDuration,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 2),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 104),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        durationDisplay,
                        style: textStyles.monoLg.copyWith(
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          // ── Connection Lost Notice ──────────────────────────────────────
          if (isLost) ...[
            const SizedBox(height: NetScopeTokens.spaceMd),
            _StatusNoticeBanner(
              icon: Icons.wifi_off_rounded,
              message: l10n.connectionLostNotice,
              backgroundColor: semantic.warningContainer,
              foregroundColor: semantic.onWarningContainer,
              borderColor: semantic.warning.withValues(alpha: 0.4),
            ),
          ],

          // ── Measurement Unavailable Notice (REL-02) ─────────────────────
          if (isUnavailable) ...[
            const SizedBox(height: NetScopeTokens.spaceMd),
            _StatusNoticeBanner(
              icon: Icons.warning_amber_rounded,
              message: l10n.measurementUnavailable,
              backgroundColor: semantic.warningContainer,
              foregroundColor: semantic.onWarningContainer,
              borderColor: semantic.warning.withValues(alpha: 0.4),
            ),
          ],

          const SizedBox(height: 14),

          // ── Inset Traffic Summary Box (Total + Download + Upload) ───────
          NetScopeCard.inset(
            showBorder: true,
            borderColor: colorScheme.outlineVariant.withValues(alpha: 0.55),
            padding: const EdgeInsetsDirectional.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: NetScopeTokens.spaceSm,
                            runSpacing: NetScopeTokens.spaceXs,
                            children: [
                              Text(
                                l10n.totalTraffic,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              if (isLost ||
                                  (isUnavailable && hasMeasuredBytes))
                                NetScopeBadge(
                                  label: l10n.lastMeasured,
                                  role: NetScopeSemanticRole.warning,
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: Text(
                              totalDisplay,
                              style: textStyles.displayLgMobile.copyWith(
                                color: (!isActive || showUnavailableMetric)
                                    ? colorScheme.onSurfaceVariant
                                    : semantic.analytics,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (resolvedTagLabel != null &&
                        resolvedTagLabel.isNotEmpty) ...[
                      const SizedBox(width: NetScopeTokens.spaceSm),
                      _NetworkTagChip(label: resolvedTagLabel),
                    ],
                  ],
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(vertical: 12),
                  child: Divider(
                    height: 1,
                    color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: _DirectionalTrafficTile(
                        icon: Icons.arrow_downward_rounded,
                        label: l10n.metricDownload,
                        value: downloadDisplay,
                        accentColor: semantic.download,
                        badgeBackgroundColor: semantic.downloadContainer,
                        muted: !isActive || showUnavailableMetric,
                      ),
                    ),
                    const SizedBox(width: NetScopeTokens.spaceMd),
                    Expanded(
                      child: _DirectionalTrafficTile(
                        icon: Icons.arrow_upward_rounded,
                        label: l10n.metricUpload,
                        value: uploadDisplay,
                        accentColor: semantic.upload,
                        badgeBackgroundColor: semantic.uploadContainer,
                        muted: !isActive || showUnavailableMetric,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ── Embedded Session Network Label Section ──────────────────────
          if (savedNetworks != null) ...[
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: NetScopeTokens.spaceSm,
              runSpacing: 2,
              children: [
                Text(
                  l10n.sessionNetworkLabelTitle,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontSize: 13,
                    color: colorScheme.onSurface,
                  ),
                ),
                TextButton.icon(
                  onPressed: isBusy ? null : onAddNetworkPressed,
                  icon: const Icon(Icons.add_rounded, size: 16),
                  label: Text(l10n.addNetwork),
                  style: TextButton.styleFrom(
                    foregroundColor: colorScheme.primary,
                    minimumSize: NetScopeTokens.minTouchTargetSize,
                    tapTargetSize: MaterialTapTargetSize.padded,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: NetScopeTokens.spaceSm,
                    ),
                    textStyle: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: NetScopeTokens.inputBorderRadius,
                border: Border.all(
                  color: colorScheme.outlineVariant,
                  width: NetScopeTokens.hairlineBorderWidth,
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: NetScopeTokens.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: NetScopeTokens.spaceMd,
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<int?>(
                      value: validSelectedNetworkId,
                      isExpanded: true,
                      borderRadius: NetScopeTokens.inputBorderRadius,
                      dropdownColor: colorScheme.surfaceContainerLowest,
                      icon: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: colorScheme.onSurface,
                      ),
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(l10n.unassigned),
                        ),
                        ...savedNetworks.map(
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
                      onChanged: isBusy ? null : onNetworkChanged,
                    ),
                  ),
                ),
              ),
            ),
            if (savedNetworks.isEmpty) ...[
              const SizedBox(height: 6),
              Text(
                l10n.noSavedNetworksUnassigned,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: NetScopeTokens.spaceSm),
            Text(
              l10n.currentMeasureFootnote,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                height: 1.35,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],

          const SizedBox(height: 14),

          // ── Primary Action: Start / Stop Monitoring ─────────────────────
          if (!isActive) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: (isBusy || startBlockedOffline) ? null : onStart,
                icon: isStarting
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.onPrimary,
                        ),
                      )
                    : const Icon(Icons.play_arrow_rounded),
                label: Text(isStarting ? l10n.starting : l10n.startMonitoring),
              ),
            ),
            if (startBlockedOffline && !isBusy) ...[
              const SizedBox(height: NetScopeTokens.spaceSm),
              Center(
                child: Text(
                  l10n.connectToWifiToStart,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ] else ...[
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: isBusy ? null : onStop,
                style: OutlinedButton.styleFrom(
                  backgroundColor: isDark
                      ? colorScheme.errorContainer
                      : colorScheme.errorContainer.withValues(alpha: 0.72),
                  foregroundColor: isDark
                      ? colorScheme.onErrorContainer
                      : colorScheme.onErrorContainer,
                  disabledForegroundColor:
                      colorScheme.onSurface.withValues(alpha: 0.38),
                  minimumSize: NetScopeTokens.minTouchTargetSize,
                  side: BorderSide(
                    color: isDark
                        ? colorScheme.error.withValues(alpha: 0.5)
                        : colorScheme.error.withValues(alpha: 0.32),
                    width: NetScopeTokens.hairlineBorderWidth,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: NetScopeTokens.buttonBorderRadius,
                  ),
                ),
                icon: isStopping
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.onErrorContainer,
                        ),
                      )
                    : Icon(
                        Icons.stop_circle_outlined,
                        size: 20,
                        color: isDark
                            ? colorScheme.onErrorContainer
                            : colorScheme.error,
                      ),
                label: Text(
                  isStopping ? l10n.stopping : l10n.stopMonitoring,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: isDark
                        ? colorScheme.onErrorContainer
                        : colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NetworkTagChip extends StatelessWidget {
  final String label;

  const _NetworkTagChip({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 136),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isDark
              ? colorScheme.surfaceContainer
              : colorScheme.surfaceContainerLowest,
          borderRadius: NetScopeTokens.chipBorderRadius,
          border: Border.all(
            color: colorScheme.outlineVariant,
            width: NetScopeTokens.hairlineBorderWidth,
          ),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 9,
            vertical: 5,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.label_outline_rounded,
                size: 14,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DirectionalTrafficTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color accentColor;
  final Color badgeBackgroundColor;
  final bool muted;

  const _DirectionalTrafficTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    required this.badgeBackgroundColor,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textStyles = context.netScopeTextStyles;

    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: badgeBackgroundColor,
            borderRadius: NetScopeTokens.chipBorderRadius,
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 16,
            color: accentColor,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  value,
                  style: textStyles.monoMd.copyWith(
                    fontWeight: FontWeight.w600,
                    color: muted ? colorScheme.onSurfaceVariant : accentColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusNoticeBanner extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;

  const _StatusNoticeBanner({
    required this.icon,
    required this.message,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: NetScopeTokens.chipBorderRadius,
        border: Border.all(
          color: borderColor,
          width: NetScopeTokens.hairlineBorderWidth,
        ),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: NetScopeTokens.spaceMd,
          vertical: NetScopeTokens.spaceSm,
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: foregroundColor),
            const SizedBox(width: NetScopeTokens.spaceSm),
            Expanded(
              child: Text(
                message,
                style: textTheme.labelMedium?.copyWith(
                  color: foregroundColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
