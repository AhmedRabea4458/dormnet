import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/service_locator.dart';
import '../../../../core/theme/netscope_design_system.dart';
import '../../../../l10n/generated/app_localizations.dart';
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
  static const List<int> _presetLimitsGb = <int>[2, 5, 10];

  late final DailyAlertsCubit _cubit;
  late final bool _ownsCubit;
  StreamSubscription<DailyAlertsState>? _subscription;
  ThemeModeController? _themeController;

  final _limitController = TextEditingController();
  bool _enabled = false;
  Set<int> _selectedThresholds = {50, 80, 100};
  bool _initializedForm = false;
  String? _localValidationError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (getIt.isRegistered<ThemeModeController>()) {
      _themeController = getIt<ThemeModeController>();
    }
    _ownsCubit = widget.cubit == null;
    _cubit = widget.cubit ?? getIt<DailyAlertsCubit>();
    _limitController.addListener(_onLimitTextChanged);
    _subscription = _cubit.stream.listen((state) {
      if (!_initializedForm && !state.isLoading) {
        _syncFormFromSettings(state.settings);
      }
      if (mounted) setState(() {});
    });
    _cubit.load(referenceTime: widget.referenceTime);
  }

  void _onLimitTextChanged() {
    if (mounted) setState(() {});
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
      _limitController.text =
          gb == gb.roundToDouble() ? gb.toStringAsFixed(1) : gb.toStringAsFixed(2);
    } else {
      _limitController.clear();
    }
    _initializedForm = true;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _limitController.removeListener(_onLimitTextChanged);
    _subscription?.cancel();
    _limitController.dispose();
    if (_ownsCubit) {
      _cubit.close();
    }
    super.dispose();
  }

  int? get _draftOrSavedLimitBytes {
    final rawText = _limitController.text.trim();
    if (rawText.isNotEmpty) {
      final parsed = double.tryParse(rawText);
      if (parsed != null && parsed > 0) {
        try {
          return DailyUsageAlertSettings.gbToBytes(parsed);
        } catch (_) {
          return _cubit.state.settings.dailyLimitBytes;
        }
      }
    }
    return _cubit.state.settings.dailyLimitBytes;
  }

  int? get _activePresetGb {
    final rawText = _limitController.text.trim();
    if (rawText.isEmpty) return null;
    final parsed = double.tryParse(rawText);
    if (parsed == null) return null;
    for (final preset in _presetLimitsGb) {
      if ((parsed - preset).abs() < 0.001) return preset;
    }
    return null;
  }

  String _formatThresholdSubtitle() {
    final sorted = _selectedThresholds.toList()..sort();
    if (sorted.isEmpty) {
      return 'Select at least one threshold below';
    }
    final labels = sorted.map((t) => '$t%').toList();
    if (labels.length == 1) {
      return 'Local notification at ${labels.single}';
    }
    if (labels.length == 2) {
      return 'Local notifications at ${labels[0]} and ${labels[1]}';
    }
    final head = labels.sublist(0, labels.length - 1).join(', ');
    return 'Local notifications at $head, and ${labels.last}';
  }

  void _selectPresetGb(int presetGb) {
    setState(() {
      _limitController.text = presetGb.toStringAsFixed(1);
      _localValidationError = null;
    });
    _cubit.clearMessages();
  }

  void _toggleThreshold(int threshold) {
    setState(() {
      if (_selectedThresholds.contains(threshold)) {
        _selectedThresholds.remove(threshold);
      } else {
        _selectedThresholds.add(threshold);
      }
      _localValidationError = null;
    });
    _cubit.clearMessages();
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
        SnackBar(content: Text(AppLocalizations.of(context).alertsSaved)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final state = _cubit.state;
    final errorText = _localValidationError ?? state.errorMessage;
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        titleSpacing: canPop ? 4 : NetScopeTokens.pageHorizontalMargin,
        leadingWidth: canPop ? 56 : 0,
        leading: canPop
            ? Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: _AlertsCircularIconButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              )
            : null,
        title: Text(AppLocalizations.of(context).alertsTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: NetScopeTokens.hairlineBorderWidth,
            color: colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        actions: [
          if (_themeController != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                end: NetScopeTokens.spaceSm,
              ),
              child: _AlertsThemeMenuButton(controller: _themeController!),
            )
          else
            const SizedBox(width: NetScopeTokens.spaceSm),
        ],
      ),
      body: SafeArea(
        child: state.isLoading && state.usageStatus == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: NetScopeTokens.pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ── 1. Enable Daily Alerts Switch Card ────────────────
                    _buildEnableCard(context, state),

                    const SizedBox(height: 12),

                    // ── 2. Today's Counted Usage + Progress + Thresholds ──
                    _buildUsageAndThresholdsCard(context, state),

                    const SizedBox(height: 12),

                    // ── 3. Global Daily Limit (GB) + Quick Presets + Save ─
                    _buildLimitConfigCard(context, state, errorText),

                    const SizedBox(height: 12),

                    // ── 4. Notification Permission + Attribution Rules ────
                    _buildPermissionAndRulesCard(context, state),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildEnableCard(BuildContext context, DailyAlertsState state) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return NetScopeCard(
      backgroundColor: isDark
          ? colorScheme.surfaceContainerLow
          : colorScheme.surfaceContainerLowest,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: NetScopeTokens.spaceLg,
        vertical: 12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Enable Daily Alerts',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _formatThresholdSubtitle(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: NetScopeTokens.spaceMd),
          Switch(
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
        ],
      ),
    );
  }

  Widget _buildUsageAndThresholdsCard(
    BuildContext context,
    DailyAlertsState state,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.netScopeColors;
    final textStyles = context.netScopeTextStyles;
    final isDark = theme.brightness == Brightness.dark;

    final status = state.usageStatus;
    final isUnavailable = status == null || status.isUnavailable;
    final effectiveLimitBytes = _draftOrSavedLimitBytes;
    final hasLimit = effectiveLimitBytes != null && effectiveLimitBytes > 0;

    final usedBytes = status?.usedBytes ?? 0;
    final remainingBytes = hasLimit
        ? (effectiveLimitBytes - usedBytes).clamp(0, effectiveLimitBytes)
        : null;
    final pct = (!isUnavailable && hasLimit)
        ? (usedBytes / effectiveLimitBytes) * 100.0
        : null;
    final progress = pct != null ? (pct / 100.0).clamp(0.0, 1.0) : 0.0;
    final limitReached = pct != null && pct >= 100.0;

    final String usedHeadline = isUnavailable
        ? 'Unavailable'
        : AppFormatters.formatBytes(usedBytes);

    final String remainingDisplay = isUnavailable
        ? '—'
        : !hasLimit
            ? 'No limit'
            : limitReached
                ? '0 B'
                : AppFormatters.formatBytes(remainingBytes ?? 0);

    final Color barColor;
    if (isUnavailable || !hasLimit) {
      barColor = colorScheme.outlineVariant;
    } else if (!_enabled) {
      barColor = colorScheme.outline;
    } else if (limitReached) {
      barColor = colorScheme.error;
    } else if ((pct ?? 0) >= 50.0) {
      barColor = semantic.warning;
    } else {
      barColor = colorScheme.primary;
    }

    // Determine the next upcoming selected threshold (strictly above current %).
    int? nextSelectedThreshold;
    if (!isUnavailable && hasLimit && pct != null) {
      final sortedSelected = _selectedThresholds.toList()..sort();
      for (final t in sortedSelected) {
        if (pct < t) {
          nextSelectedThreshold = t;
          break;
        }
      }
    }

    return NetScopeCard(
      backgroundColor: isDark
          ? colorScheme.surfaceContainerLow
          : colorScheme.surfaceContainerLowest,
      padding: const EdgeInsetsDirectional.all(NetScopeTokens.spaceLg),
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
                    Text(
                      "Today's Counted Usage",
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        usedHeadline,
                        style: textStyles.displayLgMobile.copyWith(
                          fontSize: 28,
                          color: isUnavailable
                              ? semantic.warning
                              : semantic.analytics,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: NetScopeTokens.spaceSm),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Remaining',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 118),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        remainingDisplay,
                        style: textStyles.monoLg.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: limitReached
                              ? colorScheme.error
                              : colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),

          if (isUnavailable && status?.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              status!.errorMessage!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: semantic.warning,
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Progress bar
          SizedBox(
            height: 10,
            child: ClipRRect(
              borderRadius: NetScopeTokens.pillBorderRadius,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(color: colorScheme.surfaceContainerHigh),
                  ),
                  if (!isUnavailable && hasLimit && progress > 0)
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: progress,
                        heightFactor: 1.0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: barColor,
                            borderRadius: NetScopeTokens.pillBorderRadius,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // 3 Interactive Threshold Tiles: 50%, 80%, 100%
          Row(
            children: [
              for (int i = 0;
                  i < DailyUsageAlertSettings.defaultThresholds.length;
                  i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _buildThresholdTile(
                    context: context,
                    threshold: DailyUsageAlertSettings.defaultThresholds[i],
                    selected: _selectedThresholds.contains(
                      DailyUsageAlertSettings.defaultThresholds[i],
                    ),
                    limitBytes: hasLimit ? effectiveLimitBytes : null,
                    currentPct: pct,
                    isNext: nextSelectedThreshold ==
                        DailyUsageAlertSettings.defaultThresholds[i],
                    disabled: state.isSaving,
                  ),
                ),
              ],
            ],
          ),

          if (!isUnavailable &&
              status.state != DailyUsageStatusState.unavailable &&
              (status.recoveredBytes ?? 0) > 0) ...[
            const SizedBox(height: 12),
            Text(
              'Includes ${AppFormatters.formatBytes(status.measuredBytes ?? 0)} measured '
              'and ${AppFormatters.formatBytes(status.recoveredBytes ?? 0)} recovered.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildThresholdTile({
    required BuildContext context,
    required int threshold,
    required bool selected,
    required int? limitBytes,
    required double? currentPct,
    required bool isNext,
    required bool disabled,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.netScopeColors;
    final textStyles = context.netScopeTextStyles;
    final isDark = theme.brightness == Brightness.dark;

    final thresholdBytes = limitBytes != null
        ? ((limitBytes * threshold) / 100.0).round()
        : null;
    final amountStr = thresholdBytes != null
        ? AppFormatters.formatBytes(thresholdBytes)
        : null;

    final isHit = currentPct != null && currentPct >= threshold;

    Color bgColor;
    Color fgColor;
    Color borderColor;
    String subLabel;

    if (!selected) {
      bgColor = isDark
          ? colorScheme.surfaceContainer.withValues(alpha: 0.45)
          : colorScheme.surfaceContainerLow.withValues(alpha: 0.6);
      fgColor = colorScheme.onSurfaceVariant.withValues(alpha: 0.75);
      borderColor = colorScheme.outlineVariant.withValues(alpha: 0.5);
      subLabel = amountStr != null ? '$amountStr • Off' : 'Off';
    } else if (isHit && threshold >= 100) {
      bgColor = colorScheme.errorContainer;
      fgColor = colorScheme.onErrorContainer;
      borderColor = colorScheme.error.withValues(alpha: 0.55);
      subLabel = amountStr != null ? '$amountStr • Hit' : 'Limit hit';
    } else if (isHit) {
      bgColor = semantic.monitoringContainer;
      fgColor = semantic.onMonitoringContainer;
      borderColor = semantic.monitoring.withValues(alpha: 0.5);
      subLabel = amountStr != null ? '$amountStr • Hit' : 'Hit';
    } else if (isNext) {
      bgColor = semantic.warningContainer;
      fgColor = semantic.onWarningContainer;
      borderColor = semantic.warning.withValues(alpha: 0.55);
      subLabel = amountStr != null ? '$amountStr • Next' : 'Next';
    } else {
      bgColor = isDark
          ? colorScheme.surfaceContainer
          : colorScheme.surfaceContainerLow;
      fgColor = colorScheme.onSurface;
      borderColor = colorScheme.primary.withValues(alpha: 0.35);
      subLabel = amountStr ?? 'Selected';
    }

    return Semantics(
      button: true,
      selected: selected,
      label: '$threshold% alert threshold',
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: NetScopeTokens.innerCardBorderRadius,
          side: BorderSide(
            color: borderColor,
            width: selected ? 1.2 : NetScopeTokens.hairlineBorderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: disabled ? null : () => _toggleThreshold(threshold),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: 58,
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 8,
                vertical: 10,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$threshold%',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: fgColor,
                    ).withTabularFigures(),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      subLabel,
                      maxLines: 1,
                      style: textStyles.monoSm.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: fgColor.withValues(alpha: selected ? 0.92 : 0.8),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLimitConfigCard(
    BuildContext context,
    DailyAlertsState state,
    String? errorText,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textStyles = context.netScopeTextStyles;
    final isDark = theme.brightness == Brightness.dark;
    final activePreset = _activePresetGb;

    return NetScopeCard(
      backgroundColor: isDark
          ? colorScheme.surfaceContainerLow
          : colorScheme.surfaceContainerLowest,
      padding: const EdgeInsetsDirectional.all(NetScopeTokens.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Global Daily Limit (GB)',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final textField = TextField(
                controller: _limitController,
                enabled: !state.isSaving,
                style: textStyles.monoLg.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                ],
                decoration: InputDecoration(
                  hintText: 'e.g. 5.0',
                  filled: true,
                  fillColor: isDark
                      ? colorScheme.surfaceContainer
                      : colorScheme.surfaceContainerLow,
                ),
              );

              final presetsRow = Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int i = 0; i < _presetLimitsGb.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    _LimitPresetButton(
                      gbValue: _presetLimitsGb[i],
                      selected: activePreset == _presetLimitsGb[i],
                      enabled: !state.isSaving,
                      onTap: () => _selectPresetGb(_presetLimitsGb[i]),
                    ),
                  ],
                ],
              );

              if (constraints.maxWidth < 275) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    textField,
                    const SizedBox(height: 10),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: presetsRow,
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: textField),
                  const SizedBox(width: 10),
                  presetsRow,
                ],
              );
            },
          ),
          if (errorText != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsetsDirectional.all(10),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer.withValues(alpha: 0.6),
                borderRadius: NetScopeTokens.chipBorderRadius,
                border: Border.all(
                  color: colorScheme.error.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    size: 17,
                    color: colorScheme.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      errorText,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onErrorContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: state.isSaving ? null : _onSave,
              child: Text(state.isSaving ? 'Saving...' : 'Save Settings'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionAndRulesCard(
    BuildContext context,
    DailyAlertsState state,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.netScopeColors;
    final isDark = theme.brightness == Brightness.dark;
    final perm = state.permissionStatus;

    final (
      IconData icon,
      Color iconColor,
      String badgeLabel,
      NetScopeSemanticRole badgeRole,
      String? warningTitle,
      String? warningBody,
    ) = perm.enabled
        ? (
            Icons.check_circle_outline_rounded,
            semantic.monitoring,
            'Allowed',
            NetScopeSemanticRole.monitoring,
            null,
            null,
          )
        : switch (perm.reason) {
            'not_requested' => (
                Icons.notifications_none_outlined,
                semantic.warning,
                'Not Set',
                NetScopeSemanticRole.warning,
                'Notifications not turned on yet',
                'Allow notifications so NetScope can alert you when daily usage crosses your thresholds.',
              ),
            'permission_denied' => (
                Icons.notifications_off_outlined,
                semantic.warning,
                'Denied',
                NetScopeSemanticRole.warning,
                'Notifications blocked in settings',
                'Notification permission is denied. Enable it in Android settings to receive alerts.',
              ),
            'permanently_denied' => (
                Icons.notifications_off_outlined,
                semantic.warning,
                'Blocked',
                NetScopeSemanticRole.warning,
                'Notifications blocked in settings',
                'Notification permission is blocked in Android settings. Open settings to allow alerts.',
              ),
            'notifications_disabled' => (
                Icons.notifications_off_outlined,
                semantic.warning,
                'Turned Off',
                NetScopeSemanticRole.warning,
                'Notifications blocked in settings',
                'App notifications are turned off in Android system settings.',
              ),
            'channel_disabled' => (
                Icons.notifications_paused_outlined,
                semantic.warning,
                'Channel Muted',
                NetScopeSemanticRole.warning,
                'Notifications disabled',
                'The Daily Usage Alerts channel is disabled in Android system settings.',
              ),
            _ => (
                Icons.info_outline_rounded,
                colorScheme.onSurfaceVariant,
                'Unavailable',
                NetScopeSemanticRole.neutral,
                'Notifications disabled',
                'Notification permission status could not be verified on this platform.',
              ),
          };

    final boldSpanStyle = theme.textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurface,
      fontWeight: FontWeight.w700,
      height: 1.4,
    );
    final regularSpanStyle = theme.textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
      height: 1.4,
    );

    return NetScopeCard(
      backgroundColor: isDark
          ? colorScheme.surfaceContainerLow
          : colorScheme.surfaceContainerLowest,
      borderColor: perm.enabled
          ? null
          : semantic.warning.withValues(alpha: 0.45),
      padding: const EdgeInsetsDirectional.all(NetScopeTokens.spaceLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 19, color: iconColor),
              const SizedBox(width: NetScopeTokens.spaceSm),
              Expanded(
                child: Text(
                  'Notification Permission',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: NetScopeTokens.spaceSm),
              NetScopeBadge(
                label: badgeLabel,
                role: badgeRole,
                shape: NetScopeBadgeShape.pill,
                tabularFigures: false,
              ),
            ],
          ),

          if (!perm.enabled && warningTitle != null && warningBody != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsetsDirectional.all(10),
              decoration: BoxDecoration(
                color: semantic.warningContainer.withValues(alpha: 0.65),
                borderRadius: NetScopeTokens.chipBorderRadius,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    warningTitle,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: semantic.onWarningContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    warningBody,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: semantic.onWarningContainer,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => _cubit.openNotificationSettings(),
                    icon: const Icon(Icons.settings_outlined, size: 17),
                    label: Text(AppLocalizations.of(context).alertsOpenSettings),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              style: regularSpanStyle,
              children: [
                const TextSpan(text: 'Daily limit progress includes '),
                TextSpan(text: 'Measured', style: boldSpanStyle),
                const TextSpan(text: ' and '),
                TextSpan(text: 'Recovered', style: boldSpanStyle),
                const TextSpan(text: ' Wi-Fi traffic for today. '),
                TextSpan(text: 'Manual', style: boldSpanStyle),
                const TextSpan(text: ' records are excluded.'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LimitPresetButton extends StatelessWidget {
  final int gbValue;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _LimitPresetButton({
    required this.gbValue,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final bgColor = selected
        ? colorScheme.primaryContainer
        : (isDark
            ? colorScheme.surfaceContainer
            : colorScheme.surfaceContainerLow);

    final fgColor = selected
        ? (isDark ? colorScheme.onPrimaryContainer : colorScheme.primary)
        : colorScheme.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      label: '$gbValue GB preset',
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: NetScopeTokens.innerCardBorderRadius,
          side: BorderSide(
            color: selected
                ? colorScheme.primary.withValues(alpha: 0.6)
                : colorScheme.outlineVariant,
            width: selected ? 1.2 : NetScopeTokens.hairlineBorderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: NetScopeTokens.minTouchTarget,
              minHeight: 52,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$gbValue',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: fgColor,
                      height: 1.15,
                    ).withTabularFigures(),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'GB',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: fgColor.withValues(alpha: 0.85),
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AlertsCircularIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _AlertsCircularIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onPressed,
        radius: 22,
        child: SizedBox(
          width: NetScopeTokens.minTouchTarget,
          height: NetScopeTokens.minTouchTarget,
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                shape: BoxShape.circle,
                border: Border.all(
                  color: colorScheme.outlineVariant,
                  width: NetScopeTokens.hairlineBorderWidth,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 18, color: colorScheme.onSurface),
            ),
          ),
        ),
      ),
    );
  }
}

class _AlertsThemeMenuButton extends StatelessWidget {
  final ThemeModeController controller;

  const _AlertsThemeMenuButton({required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    PopupMenuItem<ThemeMode> buildItem(
      ThemeMode mode,
      String label,
      IconData icon,
    ) {
      final selected = controller.themeMode == mode;
      return PopupMenuItem<ThemeMode>(
        value: mode,
        child: Row(
          children: [
            Icon(
              icon,
              size: 18,
              color:
                  selected ? colorScheme.primary : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color:
                      selected ? colorScheme.primary : colorScheme.onSurface,
                ),
              ),
            ),
            if (selected)
              Icon(
                Icons.check_rounded,
                size: 18,
                color: colorScheme.primary,
              ),
          ],
        ),
      );
    }

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return PopupMenuButton<ThemeMode>(
          tooltip: 'Theme appearance',
          initialValue: controller.themeMode,
          onSelected: controller.setThemeMode,
          padding: EdgeInsets.zero,
          position: PopupMenuPosition.under,
          itemBuilder: (ctx) => [
            buildItem(
              ThemeMode.system,
              'System default',
              Icons.brightness_auto_rounded,
            ),
            buildItem(
              ThemeMode.light,
              'Light',
              Icons.light_mode_outlined,
            ),
            buildItem(
              ThemeMode.dark,
              'Dark',
              Icons.dark_mode_outlined,
            ),
          ],
          child: SizedBox(
            width: NetScopeTokens.minTouchTarget,
            height: NetScopeTokens.minTouchTarget,
            child: Center(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: colorScheme.outlineVariant,
                    width: NetScopeTokens.hairlineBorderWidth,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.contrast_rounded,
                  size: 19,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
