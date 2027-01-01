import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/service_locator.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/services/daily_usage_alert_notifier.dart';
import '../../domain/entities/daily_usage_alert_settings.dart';
import '../../domain/entities/daily_usage_status.dart';
import '../cubit/daily_alerts_cubit.dart';
import '../cubit/daily_alerts_state.dart';

class AlertsSettingsPage extends StatefulWidget {
  final DailyAlertsCubit? cubit;
  final DateTime? referenceTime;

  const AlertsSettingsPage({
    super.key,
    this.cubit,
    this.referenceTime,
  });

  @override
  State<AlertsSettingsPage> createState() => _AlertsSettingsPageState();
}

class _AlertsSettingsPageState extends State<AlertsSettingsPage>
    with WidgetsBindingObserver {
  static const List<int> _presetLimitsGb = [2, 5, 10];

  late final DailyAlertsCubit _cubit;
  late final bool _ownsCubit;
  StreamSubscription<DailyAlertsState>? _subscription;

  final _limitController = TextEditingController();
  bool _enabled = false;
  Set<int> _selectedThresholds = {50, 80, 100};
  bool _initializedForm = false;
  String? _localValidationError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ownsCubit = widget.cubit == null;
    _cubit = widget.cubit ?? getIt<DailyAlertsCubit>();
    _subscription = _cubit.stream.listen((state) {
      if (!_initializedForm && !state.isLoading) {
        _syncFormFromSettings(state.settings);
      }
      if (mounted) setState(() {});
    });
    _cubit.load(referenceTime: widget.referenceTime);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _cubit.load(referenceTime: widget.referenceTime, silent: true);
    }
  }

  void _syncFormFromSettings(DailyUsageAlertSettings settings) {
    _enabled = settings.enabled;
    _selectedThresholds = settings.thresholds.toSet();
    if (settings.dailyLimitBytes != null && settings.dailyLimitBytes! > 0) {
      final gb = settings.dailyLimitBytes! / DailyUsageAlertSettings.bytesPerGb;
      _limitController.text = _trimTrailingZeros(gb);
    } else {
      _limitController.clear();
    }
    _initializedForm = true;
  }

  static String _trimTrailingZeros(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    final fixed = value.toStringAsFixed(2);
    if (fixed.endsWith('0')) {
      return fixed.substring(0, fixed.length - 1);
    }
    return fixed;
  }

  /// Parses the live candidate limit in bytes for instant threshold GB previews
  /// (UX-09). Returns `null` when empty or invalid.
  int? _previewLimitBytes() {
    final raw = _limitController.text.trim();
    if (raw.isEmpty) return null;
    final parsed = double.tryParse(raw);
    if (parsed == null) return null;
    try {
      return DailyUsageAlertSettings.gbToBytes(parsed);
    } on AlertSettingsValidationException {
      return null;
    }
  }

  static String _formatThresholdAmount(int limitBytes, int thresholdPercent) {
    final thresholdBytes =
        ((limitBytes.toDouble() * thresholdPercent) / 100.0).round();
    final gb = thresholdBytes / DailyUsageAlertSettings.bytesPerGb;
    if (gb >= 0.1) {
      return '${_trimTrailingZeros(gb)} GB';
    }
    return AppFormatters.formatBytes(thresholdBytes);
  }

  void _selectPresetGb(int gb) {
    setState(() {
      _limitController.text = gb.toString();
      _localValidationError = null;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    _limitController.dispose();
    if (_ownsCubit) {
      _cubit.close();
    }
    super.dispose();
  }

  Future<void> _onSave() async {
    setState(() {
      _localValidationError = null;
    });
    _cubit.clearMessages();

    final rawText = _limitController.text.trim();
    int? limitBytes;

    if (rawText.isNotEmpty) {
      final parsedGb = double.tryParse(rawText);
      if (parsedGb == null) {
        setState(() {
          _localValidationError = 'Enter a valid numeric limit in GB.';
        });
        return;
      }
      try {
        limitBytes = DailyUsageAlertSettings.gbToBytes(parsedGb);
      } on AlertSettingsValidationException catch (e) {
        setState(() {
          _localValidationError = e.message;
        });
        return;
      }
    }

    if (_enabled && limitBytes == null) {
      setState(() {
        _localValidationError =
            'Enter a positive daily limit in GB to enable alerts.';
      });
      return;
    }

    if (_selectedThresholds.isEmpty) {
      setState(() {
        _localValidationError = 'Select at least one alert threshold.';
      });
      return;
    }

    final ok = await _cubit.save(
      enabled: _enabled,
      dailyLimitBytes: limitBytes,
      thresholds: _selectedThresholds.toList()..sort(),
      referenceTime: widget.referenceTime,
    );

    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Daily usage alert settings saved.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = _cubit.state;
    final colorScheme = Theme.of(context).colorScheme;
    final errorText = _localValidationError ?? state.errorMessage;
    final previewLimitBytes = _previewLimitBytes();
    final activePresetGb = _matchedPresetGb(previewLimitBytes);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Usage Alerts'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: state.isLoading && state.usageStatus == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSummaryCard(context, state),
                    const SizedBox(height: 16),
                    _buildPermissionCard(context, state),
                    const SizedBox(height: 12),
                    _buildTimingDisclosureCard(context),
                    const SizedBox(height: 16),
                    Card(
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: const Text(
                                'Enable Daily Alerts',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                              subtitle: const Text(
                                'One global limit across all networks (Africa/Cairo reporting day)',
                              ),
                              value: _enabled,
                              onChanged: state.isSaving
                                  ? null
                                  : (value) {
                                      setState(() {
                                        _enabled = value;
                                        _localValidationError = null;
                                      });
                                    },
                            ),
                            const Divider(height: 24),
                            TextField(
                              controller: _limitController,
                              enabled: !state.isSaving,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              onChanged: (_) {
                                setState(() {
                                  _localValidationError = null;
                                });
                              },
                              decoration: const InputDecoration(
                                labelText: 'Daily limit (GB)',
                                hintText: 'e.g. 2, 5, or 1.5',
                                suffixText: 'GB',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Quick presets:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                for (final presetGb in _presetLimitsGb)
                                  ChoiceChip(
                                    label: Text('$presetGb GB'),
                                    selected: activePresetGb == presetGb,
                                    onSelected: state.isSaving
                                        ? null
                                        : (_) => _selectPresetGb(presetGb),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Alert thresholds',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: DailyUsageAlertSettings
                                  .defaultThresholds
                                  .map((threshold) {
                                final selected =
                                    _selectedThresholds.contains(threshold);
                                return FilterChip(
                                  label: Text('$threshold%'),
                                  selected: selected,
                                  onSelected: state.isSaving
                                      ? null
                                      : (isSelected) {
                                          setState(() {
                                            if (isSelected) {
                                              _selectedThresholds.add(threshold);
                                            } else {
                                              _selectedThresholds
                                                  .remove(threshold);
                                            }
                                            _localValidationError = null;
                                          });
                                        },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            _buildThresholdPreviewList(
                              context: context,
                              state: state,
                              previewLimitBytes: previewLimitBytes,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Each enabled threshold sends at most one alert per Africa/Cairo reporting day.',
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (errorText != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: colorScheme.errorContainer
                                      .withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  errorText,
                                  style: TextStyle(
                                    color: colorScheme.onErrorContainer,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: state.isSaving ? null : _onSave,
                                child: Text(
                                  state.isSaving
                                      ? 'Saving...'
                                      : 'Save Settings',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  int? _matchedPresetGb(int? limitBytes) {
    if (limitBytes == null) return null;
    for (final gb in _presetLimitsGb) {
      if (limitBytes == gb * DailyUsageAlertSettings.bytesPerGb) {
        return gb;
      }
    }
    return null;
  }

  Widget _buildThresholdPreviewList({
    required BuildContext context,
    required DailyAlertsState state,
    required int? previewLimitBytes,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final enabledSorted = _selectedThresholds.toList()..sort();

    if (enabledSorted.isEmpty) {
      return Text(
        'Select at least one threshold above to preview alert levels.',
        style: TextStyle(
          fontSize: 12,
          color: colorScheme.onSurfaceVariant,
        ),
      );
    }

    if (previewLimitBytes == null) {
      return Text(
        'Enter a daily limit in GB to preview the exact GB amount for each threshold.',
        style: TextStyle(
          fontSize: 12,
          color: colorScheme.onSurfaceVariant,
        ),
      );
    }

    final status = state.usageStatus;
    final usedBytes =
        (status != null && !status.isUnavailable) ? status.usedBytes : null;
    final limitBig = BigInt.from(previewLimitBytes);
    final usedBig = usedBytes != null ? BigInt.from(usedBytes) : null;
    final hundred = BigInt.from(100);

    int? nextThreshold;
    if (usedBig != null) {
      for (final t in enabledSorted) {
        final reached = usedBig * hundred >= BigInt.from(t) * limitBig;
        if (!reached) {
          nextThreshold = t;
          break;
        }
      }
    }

    final limitMatchesSaved =
        previewLimitBytes == state.settings.dailyLimitBytes;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < enabledSorted.length; i++) ...[
            if (i > 0) const Divider(height: 12),
            _buildThresholdPreviewRow(
              context: context,
              threshold: enabledSorted[i],
              amountLabel:
                  _formatThresholdAmount(previewLimitBytes, enabledSorted[i]),
              usedBig: usedBig,
              limitBig: limitBig,
              nextThreshold: nextThreshold,
              deliveredAt: limitMatchesSaved
                  ? state.deliveredThresholdTimes[enabledSorted[i]]
                  : null,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildThresholdPreviewRow({
    required BuildContext context,
    required int threshold,
    required String amountLabel,
    required BigInt? usedBig,
    required BigInt limitBig,
    required int? nextThreshold,
    required DateTime? deliveredAt,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final String statusText;
    final Color statusColor;

    if (usedBig == null) {
      statusText = 'Usage unavailable';
      statusColor = Colors.amber.shade800;
    } else if (usedBig * BigInt.from(100) >=
        BigInt.from(threshold) * limitBig) {
      statusText = deliveredAt != null
          ? 'Reached today • Notified ${AppFormatters.formatTime(deliveredAt)}'
          : 'Reached today';
      statusColor =
          threshold >= 100 ? colorScheme.error : Colors.green.shade700;
    } else if (threshold == nextThreshold) {
      statusText = 'Next';
      statusColor = colorScheme.primary;
    } else {
      statusText = 'Not reached';
      statusColor = colorScheme.onSurfaceVariant;
    }

    return Row(
      children: [
        Expanded(
          child: Text(
            '$threshold% = $amountLabel',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            statusText,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: statusColor,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(BuildContext context, DailyAlertsState state) {
    final colorScheme = Theme.of(context).colorScheme;
    final status = state.usageStatus;

    String headline;
    String detail;
    double? progress;
    Color accent = colorScheme.primary;

    if (status == null || status.isUnavailable) {
      headline = 'Usage unavailable';
      detail = status?.errorMessage ??
          'Unable to read confirmed usage right now.';
      accent = Colors.amber.shade800;
    } else if (!status.hasLimit) {
      headline = AppFormatters.formatBytes(status.usedBytes ?? 0);
      detail = 'No daily limit configured yet.';
      accent = colorScheme.onSurfaceVariant;
    } else {
      final used = AppFormatters.formatBytes(status.usedBytes ?? 0);
      final limit = AppFormatters.formatBytes(status.limitBytes!);
      final remaining = AppFormatters.formatBytes(status.remainingBytes ?? 0);
      final pct = status.usagePercentage ?? 0.0;
      progress = (pct / 100.0).clamp(0.0, 1.0);

      headline = '$used / $limit';
      if (status.limitReached) {
        detail =
            'Limit reached (${pct.toStringAsFixed(0)}%) • $remaining remaining';
        accent = colorScheme.error;
      } else {
        detail = '${pct.toStringAsFixed(0)}% used • $remaining remaining';
        accent = pct >= 80.0 ? Colors.amber.shade800 : colorScheme.primary;
      }
    }

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Today's Counted Usage",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              headline,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              detail,
              style: TextStyle(
                fontSize: 13,
                color: accent,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (progress != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  color: accent,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              'Counted toward alerts: Measured + Recovered Wi-Fi usage. Manual entries are excluded.',
              style: TextStyle(
                fontSize: 12,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (status != null &&
                status.state != DailyUsageStatusState.unavailable &&
                (status.recoveredBytes ?? 0) > 0) ...[
              const SizedBox(height: 6),
              Text(
                'Breakdown today: ${AppFormatters.formatBytes(status.measuredBytes ?? 0)} measured '
                'and ${AppFormatters.formatBytes(status.recoveredBytes ?? 0)} recovered.',
                style: TextStyle(
                  fontSize: 11.5,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionCard(BuildContext context, DailyAlertsState state) {
    final colorScheme = Theme.of(context).colorScheme;
    final perm = state.permissionStatus;
    final readiness = perm.readiness;

    if (readiness == NotificationReadiness.allowed) {
      return Card(
        elevation: 0,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: const ListTile(
          leading:
              Icon(Icons.notifications_active_outlined, color: Colors.green),
          title: Text('Notifications allowed'),
          subtitle: Text(
            'Needed to send local alerts when counted usage reaches your thresholds.',
          ),
        ),
      );
    }

    final (String title, String message) = switch (readiness) {
      NotificationReadiness.notRequested => (
          'Notifications not turned on yet',
          'Notification permission has not been requested yet. Notifications are needed to alert you when today’s counted Wi-Fi usage reaches your thresholds.',
        ),
      NotificationReadiness.denied => (
          'Notification permission denied',
          'Allow notifications so NetScope can send local alerts when counted Wi-Fi usage crosses your thresholds.',
        ),
      NotificationReadiness.permanentlyDenied => (
          'Notifications blocked in settings',
          'Notification permission is blocked for NetScope. Enable notifications in Android settings to receive daily limit alerts.',
        ),
      NotificationReadiness.notificationsDisabled => (
          'Notifications turned off in Android settings',
          'App notifications are turned off in Android system settings. Turn them on to receive daily limit alerts.',
        ),
      NotificationReadiness.channelDisabled => (
          'Daily Usage Alerts channel turned off',
          'The Daily Usage Alerts notification channel is turned off in Android settings. Re-enable it to receive threshold alerts.',
        ),
      NotificationReadiness.unknown || NotificationReadiness.allowed => (
          'Notification readiness unavailable',
          'Notification permission status could not be verified on this platform.',
        ),
    };

    return Card(
      elevation: 0,
      color: Colors.amber.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.amber.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.notifications_off_outlined,
                    color: Colors.amber.shade900),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.amber.shade900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: TextStyle(fontSize: 12.5, color: Colors.amber.shade900),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                if (perm.canRequestInApp)
                  FilledButton.tonalIcon(
                    onPressed: () => _cubit.requestNotificationPermission(
                      referenceTime: widget.referenceTime,
                    ),
                    icon: const Icon(Icons.notifications_outlined, size: 18),
                    label: const Text('Turn on Notifications'),
                  ),
                if (perm.requiresSystemSettings ||
                    readiness == NotificationReadiness.denied)
                  TextButton.icon(
                    onPressed: () => _cubit.openNotificationSettings(
                      openChannel:
                          readiness == NotificationReadiness.channelDisabled,
                    ),
                    icon: const Icon(Icons.settings_outlined, size: 18),
                    label: Text(
                      readiness == NotificationReadiness.channelDisabled
                          ? 'Open Channel Settings'
                          : 'Open Notification Settings',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimingDisclosureCard(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Alerts are evaluated when NetScope opens, resumes, or synchronizes usage. '
              'If Android stops the app in the background, an alert cannot be sent until NetScope runs again.',
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
