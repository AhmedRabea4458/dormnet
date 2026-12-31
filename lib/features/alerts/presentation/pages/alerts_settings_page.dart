import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/service_locator.dart';
import '../../../../core/utils/formatters.dart';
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
      _cubit.load(referenceTime: widget.referenceTime);
    }
  }

  void _syncFormFromSettings(DailyUsageAlertSettings settings) {
    _enabled = settings.enabled;
    _selectedThresholds = settings.thresholds.toSet();
    if (settings.dailyLimitBytes != null && settings.dailyLimitBytes! > 0) {
      final gb = settings.dailyLimitBytes! / DailyUsageAlertSettings.bytesPerGb;
      _limitController.text = gb.toStringAsFixed(gb % 1 == 0 ? 0 : 2);
    } else {
      _limitController.clear();
    }
    _initializedForm = true;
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
        _localValidationError = 'Enter a positive daily limit in GB to enable alerts.';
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
                                'One global limit across all networks (Africa/Cairo day)',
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
                              decoration: const InputDecoration(
                                labelText: 'Daily limit (GB)',
                                hintText: 'e.g. 2 or 1.5',
                                suffixText: 'GB',
                                border: OutlineInputBorder(),
                              ),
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
                              children: DailyUsageAlertSettings.defaultThresholds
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
                            Text(
                              'Counts Measured + Recovered usage only. Manual entries are excluded.',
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
                                  state.isSaving ? 'Saving...' : 'Save Settings',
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
        detail = 'Limit reached (${pct.toStringAsFixed(0)}%) • $remaining remaining';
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
              "Today's Usage Summary",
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
            if (status != null &&
                status.state != DailyUsageStatusState.unavailable &&
                (status.recoveredBytes ?? 0) > 0) ...[
              const SizedBox(height: 10),
              Text(
                'Includes ${AppFormatters.formatBytes(status.measuredBytes ?? 0)} measured '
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

    if (perm.enabled) {
      return Card(
        elevation: 0,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: const ListTile(
          leading: Icon(Icons.notifications_active_outlined, color: Colors.green),
          title: Text('Notifications enabled'),
          subtitle: Text('Daily usage alerts can be delivered on this device.'),
        ),
      );
    }

    final message = switch (perm.reason) {
      'permission_denied' =>
        'Notification permission is denied. Enable it in Android settings to receive alerts.',
      'notifications_disabled' =>
        'App notifications are turned off in Android system settings.',
      'channel_disabled' =>
        'The Daily Usage Alerts channel is disabled in Android system settings.',
      _ =>
        'Notification permission status could not be verified on this platform.',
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
                    'Notifications disabled',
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
            TextButton.icon(
              onPressed: () => _cubit.openNotificationSettings(),
              icon: const Icon(Icons.settings_outlined, size: 18),
              label: const Text('Open Notification Settings'),
            ),
          ],
        ),
      ),
    );
  }
}
