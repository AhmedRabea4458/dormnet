import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/service_locator.dart';
import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/localized_errors.dart';
import '../../../../l10n/generated/app_localizations.dart';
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
  AppErrorCode? _localValidationCode;
  String? _localValidationDetail;
  String? _localValidationFallback;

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

  void _clearLocalValidation() {
    _localValidationCode = null;
    _localValidationDetail = null;
    _localValidationFallback = null;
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
    setState(_clearLocalValidation);
    _cubit.clearMessages();

    final rawText = _limitController.text.trim();
    int? limitBytes;

    if (rawText.isNotEmpty) {
      final parsedGb = double.tryParse(rawText);
      if (parsedGb == null) {
        setState(() {
          _localValidationCode = AppErrorCode.alertsValidationInvalidNumber;
        });
        return;
      }
      try {
        limitBytes = DailyUsageAlertSettings.gbToBytes(parsedGb);
      } on AlertSettingsValidationException catch (e) {
        setState(() {
          _localValidationCode = e.code;
          _localValidationDetail = e.detail;
          _localValidationFallback = e.message;
        });
        return;
      }
    }

    if (_enabled && limitBytes == null) {
      setState(() {
        _localValidationCode = AppErrorCode.alertsValidationLimitRequired;
      });
      return;
    }

    if (_selectedThresholds.isEmpty) {
      setState(() {
        _localValidationCode = AppErrorCode.alertsValidationSelectThreshold;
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
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.alertsSaved)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = _cubit.state;
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final locale = l10n.localeName;

    String? errorText;
    if (_localValidationCode != null || _localValidationFallback != null) {
      errorText = localizeAppError(
        l10n,
        _localValidationCode,
        detail: _localValidationDetail,
        fallbackMessage: _localValidationFallback,
      );
    } else if (state.errorCode != null || state.errorMessage != null) {
      errorText = localizeAppError(
        l10n,
        state.errorCode,
        detail: state.errorDetail,
        fallbackMessage: state.errorMessage,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.alertsTitle),
        centerTitle: true,
      ),
      body: SafeArea(
        child: state.isLoading && state.usageStatus == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsetsDirectional.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSummaryCard(context, state, l10n),
                    const SizedBox(height: 16),
                    _buildPermissionCard(context, state, l10n),
                    const SizedBox(height: 16),
                    Card(
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                l10n.alertsEnableTitle,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(l10n.alertsEnableSubtitle),
                              value: _enabled,
                              onChanged: state.isSaving
                                  ? null
                                  : (value) {
                                      setState(() {
                                        _enabled = value;
                                        _clearLocalValidation();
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
                              decoration: InputDecoration(
                                labelText: l10n.alertsLimitLabel,
                                hintText: l10n.alertsLimitHint,
                                suffixText: l10n.unitGb,
                                border: const OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              l10n.alertsThresholdsTitle,
                              style: const TextStyle(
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
                                final thresholdLabel = l10n.percentLabel(
                                  AppFormatters.formatInt(
                                    threshold,
                                    locale: locale,
                                  ),
                                );
                                return FilterChip(
                                  label: Text(thresholdLabel),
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
                                            _clearLocalValidation();
                                          });
                                        },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.alertsCountsNote,
                              style: TextStyle(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (errorText != null && errorText.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsetsDirectional.all(10),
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
                                      ? l10n.alertsSaving
                                      : l10n.alertsSaveSettings,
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

  Widget _buildSummaryCard(
    BuildContext context,
    DailyAlertsState state,
    AppLocalizations l10n,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final locale = l10n.localeName;
    final status = state.usageStatus;

    String headline;
    String detail;
    double? progress;
    Color accent = colorScheme.primary;

    if (status == null || status.isUnavailable) {
      headline = l10n.alertsUsageUnavailable;
      detail = l10n.alertsUnableReadUsage;
      accent = Colors.amber.shade800;
    } else if (!status.hasLimit) {
      headline = AppFormatters.formatBytes(
        status.usedBytes ?? 0,
        locale: locale,
      );
      detail = l10n.alertsNoLimitConfigured;
      accent = colorScheme.onSurfaceVariant;
    } else {
      final used = AppFormatters.formatBytes(
        status.usedBytes ?? 0,
        locale: locale,
      );
      final limit = AppFormatters.formatBytes(
        status.limitBytes!,
        locale: locale,
      );
      final remaining = AppFormatters.formatBytes(
        status.remainingBytes ?? 0,
        locale: locale,
      );
      final pct = status.usagePercentage ?? 0.0;
      final pctStr = AppFormatters.formatPercentNumber(pct, locale: locale);
      progress = (pct / 100.0).clamp(0.0, 1.0);

      headline = '$used / $limit';
      if (status.limitReached) {
        detail = l10n.alertsLimitReachedSummary(pctStr, remaining);
        accent = colorScheme.error;
      } else {
        detail = l10n.alertsUsedSummary(pctStr, remaining);
        accent = pct >= 80.0 ? Colors.amber.shade800 : colorScheme.primary;
      }
    }

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.alertsSummaryTitle,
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
                l10n.alertsIncludesRecovered(
                  AppFormatters.formatBytes(
                    status.measuredBytes ?? 0,
                    locale: locale,
                  ),
                  AppFormatters.formatBytes(
                    status.recoveredBytes ?? 0,
                    locale: locale,
                  ),
                ),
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

  Widget _buildPermissionCard(
    BuildContext context,
    DailyAlertsState state,
    AppLocalizations l10n,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final perm = state.permissionStatus;

    if (perm.enabled) {
      return Card(
        elevation: 0,
        color: colorScheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: ListTile(
          leading: const Icon(
            Icons.notifications_active_outlined,
            color: Colors.green,
          ),
          title: Text(l10n.alertsNotificationsEnabledTitle),
          subtitle: Text(l10n.alertsNotificationsEnabledSubtitle),
        ),
      );
    }

    final message = switch (perm.reason) {
      'permission_denied' => l10n.alertsPermissionDenied,
      'notifications_disabled' => l10n.alertsAppNotificationsOff,
      'channel_disabled' => l10n.alertsChannelDisabled,
      _ => l10n.alertsPermissionUnknown,
    };

    return Card(
      elevation: 0,
      color: Colors.amber.withValues(alpha: 0.12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.amber.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(12),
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
                    l10n.alertsNotificationsDisabled,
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
              label: Text(l10n.alertsOpenSettings),
            ),
          ],
        ),
      ),
    );
  }
}
