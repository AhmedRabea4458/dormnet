import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/database/app_database.dart';
import '../../core/theme/netscope_design_system.dart';
import '../../core/utils/localized_errors.dart';
import '../../features/alerts/presentation/cubit/daily_alerts_cubit.dart';
import '../../features/alerts/presentation/cubit/daily_alerts_state.dart';
import '../../features/alerts/presentation/pages/alerts_settings_page.dart';
import '../../features/alerts/presentation/widgets/daily_usage_alert_card.dart';
import '../../features/analytics/presentation/cubit/usage_overview_cubit.dart';
import '../../features/analytics/presentation/cubit/usage_overview_state.dart';
import '../../features/analytics/presentation/widgets/usage_overview_card.dart';
import '../../features/monitoring/presentation/cubit/monitoring_cubit.dart';
import '../../features/monitoring/presentation/cubit/monitoring_state.dart';
import '../../features/monitoring/presentation/widgets/current_session_card.dart';
import '../../features/networks/data/repositories/networks_repository.dart';
import '../../features/networks/domain/entities/wifi_detection.dart';
import '../../features/networks/presentation/cubit/networks_cubit.dart';
import '../../features/networks/presentation/cubit/networks_state.dart';
import '../../features/networks/presentation/widgets/add_network_dialog.dart';
import '../../features/networks/presentation/widgets/choose_network_sheet.dart';
import '../../features/networks/presentation/widgets/network_confirmation_card.dart';
import '../../features/sessions/data/repositories/sessions_repository.dart';
import '../../features/sessions/presentation/widgets/confirm_session_network_change.dart';
import '../../l10n/generated/app_localizations.dart';
import '../service_locator.dart';
import '../settings/app_settings_controller.dart';
import '../settings/app_settings_scope.dart';
import 'onboarding_card.dart';

class DashboardPage extends StatefulWidget {
  final NetworksRepository? networksRepository;
  final SessionsRepository? sessionsRepository;
  final MonitoringCubit? monitoringCubit;
  final bool isActive;

  const DashboardPage({
    super.key,
    this.networksRepository,
    this.sessionsRepository,
    this.monitoringCubit,
    this.isActive = true,
  });

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with WidgetsBindingObserver {
  late final MonitoringCubit _monitoring;
  late final NetworksCubit _networks;
  StreamSubscription<MonitoringState>? _monitoringSubscription;
  StreamSubscription<NetworksState>? _networksSubscription;

  late final UsageOverviewCubit _usageOverview;
  StreamSubscription<UsageOverviewState>? _usageOverviewSubscription;

  DailyAlertsCubit? _dailyAlerts;
  StreamSubscription<DailyAlertsState>? _dailyAlertsSubscription;

  ThemeModeController? _themeController;

  WifiDetection? _pendingDetection;
  String? _handledSsid;

  @override
  void initState() {
    super.initState();
    _networks = widget.networksRepository != null
        ? NetworksCubit(repository: widget.networksRepository!)
        : getIt<NetworksCubit>();
    _usageOverview = getIt<UsageOverviewCubit>();
    _monitoring = widget.monitoringCubit ?? getIt<MonitoringCubit>();

    if (getIt.isRegistered<ThemeModeController>()) {
      _themeController = getIt<ThemeModeController>();
    }

    _monitoringSubscription = _monitoring.stream.listen(_onMonitoringUpdate);
    _networksSubscription = _networks.stream.listen((state) {
      if (mounted) setState(() {});
    });
    _usageOverviewSubscription = _usageOverview.stream.listen((state) {
      if (mounted) setState(() {});
    });
    if (getIt.isRegistered<DailyAlertsCubit>()) {
      _dailyAlerts = getIt<DailyAlertsCubit>();
      _dailyAlertsSubscription = _dailyAlerts!.stream.listen((_) {
        if (mounted) setState(() {});
      });
      _dailyAlerts!.load();
    }
    WidgetsBinding.instance.addObserver(this);

    _monitoring.initialize();
    _networks.load();
    _usageOverview.load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _monitoring.refresh();
      _usageOverview.load();
      _dailyAlerts?.load();
    }
  }

  void _onMonitoringUpdate(MonitoringState state) {
    if (!mounted) return;
    _detectNetworkTransition();
    setState(() {});

    if (!state.isMonitoring && !state.isBusy) {
      _usageOverview.load();
      _dailyAlerts?.load();
    }

    final pendingSsid = state.pendingAddNetworkSsid;
    if (pendingSsid != null && !_networks.state.isAddDialogOpen) {
      _monitoring.clearPendingAddNetwork();
      _openAddFromNotification(pendingSsid);
    }

    if (state.pendingChooseNetwork && !_networks.state.isChooseSheetOpen) {
      _monitoring.clearPendingChooseNetwork();
      _openChooseNetworkSheet();
    }
  }

  void _detectNetworkTransition() {
    final wifi = _monitoring.state.wifiState;
    final ssid = wifi.ssid;

    if (!wifi.connected || ssid == null || ssid.isEmpty) {
      _pendingDetection = null;
      _handledSsid = null;
      return;
    }

    if (!_monitoring.state.isMonitoring) {
      _pendingDetection = null;
      _handledSsid = null;
      return;
    }

    final activeSession = _monitoring.state.activeSession;
    if (activeSession == null) return;

    if (activeSession.networkId != null && activeSession.ssid == ssid) {
      _handledSsid = ssid;
      _pendingDetection = null;
      return;
    }

    if (_handledSsid == ssid) return;

    _handledSsid = ssid;
    _pendingDetection = WifiDetection(
      ssid: ssid,
      matchedNetwork: _findNetworkBySsid(ssid),
    );
  }

  Network? _findNetworkBySsid(String ssid) {
    final target = ssid.trim().toLowerCase();
    for (final n in _networks.state.networks) {
      if (n.name.trim().toLowerCase() == target) return n;
    }
    return null;
  }

  Future<void> _openAddFromNotification(String ssid) async {
    if (!_networks.beginAddDialog()) return;
    final periodStillCurrent =
        _monitoring.state.notificationPeriodId == null ||
            _monitoring.state.activeSession?.connectionPeriodId ==
                _monitoring.state.notificationPeriodId;
    try {
      await _showAddNetworkDialog(
        initialName: ssid.isEmpty ? null : ssid,
        assignToActiveSession: periodStillCurrent,
      );
    } finally {
      _networks.endAddDialog();
    }
  }

  Future<void> _openChooseNetworkSheet() async {
    if (!mounted || !_networks.beginChooseSheet()) return;
    try {
      final selected = await showModalBottomSheet<Network>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: NetScopeTokens.sheetTopBorderRadius,
        ),
        builder: (ctx) => ChooseNetworkSheet(
          networks: _networks.state.networks,
        ),
      );
      if (selected == null || !mounted) return;
      if (!_monitoring.state.isMonitoring) return;
      final periodStillCurrent =
          _monitoring.state.notificationPeriodId == null ||
              _monitoring.state.activeSession?.connectionPeriodId ==
                  _monitoring.state.notificationPeriodId;
      if (periodStillCurrent) {
        final applied = await _monitoring.assignNetwork(selected.id);
        if (applied) {
          _handledSsid = _monitoring.state.detectedSsid;
          _pendingDetection = null;
        }
        if (mounted) setState(() {});
      }
    } finally {
      _networks.endChooseSheet();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _monitoringSubscription?.cancel();
    _networksSubscription?.cancel();
    _usageOverviewSubscription?.cancel();
    _dailyAlertsSubscription?.cancel();
    _monitoring.close();
    _networks.close();
    _usageOverview.close();
    _dailyAlerts?.close();
    super.dispose();
  }

  Future<void> _startMonitoring() async {
    final pendingId = _networks.state.pendingStartNetworkId;
    final started = await _monitoring.startMonitoring(
      networkId: pendingId,
    );
    if (started && pendingId != null) {
      _handledSsid = _monitoring.state.detectedSsid;
    }
  }

  Future<void> _stopMonitoring() async {
    await _monitoring.stopMonitoring();
    _pendingDetection = null;
    _handledSsid = null;
    if (mounted) setState(() {});
  }

  Future<void> _showAddNetworkDialog({
    String? initialName,
    bool assignToActiveSession = false,
  }) async {
    final created = await showDialog<Network>(
      context: context,
      builder: (ctx) => AddNetworkDialog(
        networksCubit: _networks,
        initialName: initialName,
      ),
    );

    if (created == null || !mounted) return;

    var assigned = false;
    if (assignToActiveSession && _monitoring.state.isMonitoring) {
      assigned = await _monitoring.assignNetwork(created.id);
      if (assigned) {
        _handledSsid = _monitoring.state.detectedSsid;
        _pendingDetection = null;
      }
    } else if (!_monitoring.state.isMonitoring) {
      _networks.selectForStart(created.id);
    }

    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          assigned
              ? l10n.dashboardNetworkSavedAssigned(created.name)
              : l10n.dashboardNetworkSaved(created.name),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleAddFromDetection(WifiDetection detection) async {
    await _showAddNetworkDialog(
      initialName: detection.ssid,
      assignToActiveSession: true,
    );
  }

  Future<void> _handleNetworkSelectionChanged(int? newId) async {
    final monitoring = _monitoring.state;

    if (!monitoring.isMonitoring) {
      _networks.selectForStart(newId);
      return;
    }

    if (newId == monitoring.activeSession?.networkId) {
      return;
    }
    if (monitoring.isBusy) return;

    final selected = newId == null
        ? null
        : _networks.state.networks.where((n) => n.id == newId).firstOrNull;
    final l10n = AppLocalizations.of(context);

    final confirmed = await confirmSessionNetworkChange(
      context,
      currentLabel: _activeNetwork?.name ?? l10n.unassigned,
      nextLabel: selected?.name ?? l10n.unassigned,
    );
    if (!confirmed || !mounted) return;

    final applied = await _monitoring.assignNetwork(selected?.id);
    if (applied) {
      _handledSsid = _monitoring.state.detectedSsid;
      _pendingDetection = null;
      if (mounted) {
        ScaffoldMessenger.of(context).removeCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.dashboardNetworkChanged(selected?.name ?? l10n.unassigned),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
    if (mounted) setState(() {});
  }

  Network? get _activeNetwork {
    final id = _monitoring.state.activeSession?.networkId;
    if (id == null) return null;
    for (final n in _networks.state.networks) {
      if (n.id == id) return n;
    }
    return null;
  }

  Future<void> _openAlertsSettings() async {
    if (_dailyAlerts == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AlertsSettingsPage(),
      ),
    );
    if (mounted) {
      _dailyAlerts?.load();
    }
  }

  bool get _hasAlertAttentionIndicator {
    final alerts = _dailyAlerts?.state;
    if (alerts == null) return false;
    final settings = alerts.settings;
    final status = alerts.usageStatus;
    if (!settings.enabled || status == null) return false;
    if (!alerts.permissionStatus.enabled) return true;
    final pct = status.usagePercentage ?? 0.0;
    return status.limitReached || pct >= 50.0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);
    final monitoring = _monitoring.state;
    final overview = _usageOverview.state;
    final isBusy = monitoring.isBusy;
    final detection = _pendingDetection;
    final monitoringError = monitoring.errorMessage == null
        ? null
        : localizeAppError(
            l10n,
            monitoring.errorCode,
            fallbackMessage: monitoring.errorMessage,
          );

    final selectedNetworkId = monitoring.isMonitoring
        ? monitoring.activeSession?.networkId
        : _networks.state.pendingStartNetworkId;
    final settingsController = AppSettingsScope.maybeOf(context) ??
        (getIt.isRegistered<AppSettingsController>()
            ? getIt<AppSettingsController>()
            : null);

    return Scaffold(
      appBar: _NetScopeDashboardAppBar(
        showAlertIndicator: _hasAlertAttentionIndicator,
        onAlertsPressed: _dailyAlerts != null ? _openAlertsSettings : null,
        themeController: _themeController,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: NetScopeTokens.pagePadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (settingsController != null &&
                  !settingsController.onboardingCompleted) ...[
                OnboardingCard(controller: settingsController),
                const SizedBox(height: NetScopeTokens.spaceMd),
              ],
              // ── 1 & 2. Current Session + Session Network Label ──────────
              CurrentSessionCard(
                status: monitoring.status,
                isBusy: isBusy,
                isStarting: monitoring.isStarting,
                isStopping: monitoring.isStopping,
                wifiConnected: monitoring.wifiConnected,
                ssid: monitoring.detectedSsid,
                assignedNetworkName:
                    monitoring.isMonitoring ? _activeNetwork?.name : null,
                isUnassigned: monitoring.isMonitoring &&
                    monitoring.activeSession?.networkId == null,
                activeSession: monitoring.activeSession,
                elapsed: monitoring.elapsed,
                measurementAvailable: !monitoring.isMeasurementUnavailable,
                networks: _networks.state.networks,
                selectedNetworkId: selectedNetworkId,
                onNetworkChanged: _handleNetworkSelectionChanged,
                onAddNetworkPressed:
                    isBusy ? null : () => _showAddNetworkDialog(),
                onStart: _startMonitoring,
                onStop: _stopMonitoring,
              ),

              if (detection != null) ...[
                const SizedBox(height: NetScopeTokens.spaceMd),
                NetworkConfirmationCard(
                  detection: detection,
                  isBusy: isBusy,
                  onConfirm: detection.isSaved
                      ? () async {
                          final applied = await _monitoring.assignNetwork(
                            detection.matchedNetwork!.id,
                          );
                          if (applied) {
                            _handledSsid = _monitoring.state.detectedSsid;
                            _pendingDetection = null;
                          }
                          if (mounted) setState(() {});
                        }
                      : () => _handleAddFromDetection(detection),
                  onKeepUnassigned: () {
                    setState(() {
                      _pendingDetection = null;
                    });
                  },
                ),
              ],

              if (monitoring.status == MonitoringStatus.error &&
                  monitoringError != null) ...[
                const SizedBox(height: NetScopeTokens.spaceMd),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer.withValues(alpha: 0.6),
                    borderRadius: NetScopeTokens.innerCardBorderRadius,
                    border: Border.all(
                      color: colorScheme.error.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 20,
                        color: colorScheme.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          monitoringError,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed:
                            isBusy ? null : () => _monitoring.clearError(),
                        child: Text(AppLocalizations.of(context).commonDismiss),
                      ),
                    ],
                  ),
                ),
              ],

              // ── 3. Daily Usage Alert ────────────────────────────────────
              if (_dailyAlerts != null) ...[
                const SizedBox(height: 14),
                DailyUsageAlertCard(
                  settings: _dailyAlerts!.state.settings,
                  status: _dailyAlerts!.state.usageStatus,
                  isLoading: _dailyAlerts!.state.isLoading,
                  onTap: _openAlertsSettings,
                ),
              ],

              // ── 4. Usage Overview ───────────────────────────────────────
              const SizedBox(height: 14),
              UsageOverviewCard(
                overviewData: overview.overviewData,
                dailyUsage: overview.dailyUsage,
                filter: overview.filter,
                isLoading: overview.isLoading,
                errorMessage: overview.errorMessage,
                errorCode: overview.errorCode,
                onFilterChanged: _usageOverview.changeDateFilter,
                onRetry: () => _usageOverview.load(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NetScopeDashboardAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final bool showAlertIndicator;
  final VoidCallback? onAlertsPressed;
  final ThemeModeController? themeController;

  const _NetScopeDashboardAppBar({
    required this.showAlertIndicator,
    required this.onAlertsPressed,
    required this.themeController,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final semantic = context.netScopeColors;
    final l10n = AppLocalizations.of(context);

    return AppBar(
      toolbarHeight: 60,
      centerTitle: false,
      titleSpacing: NetScopeTokens.pageHorizontalMargin,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(
          height: 1,
          thickness: NetScopeTokens.hairlineBorderWidth,
          color: colorScheme.outlineVariant.withValues(alpha: 0.7),
        ),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: colorScheme.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.wifi_tethering_rounded,
              size: 20,
              color: colorScheme.onPrimary,
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              l10n.appTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
      actions: [
        if (onAlertsPressed != null)
          _CircularHeaderIconButton(
            tooltip: l10n.dashboardAlertsTooltip,
            onPressed: onAlertsPressed,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  size: 20,
                  color: colorScheme.onSurface,
                ),
                if (showAlertIndicator)
                  PositionedDirectional(
                    top: -1,
                    end: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: semantic.warning,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colorScheme.surfaceContainerLow,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (themeController != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              end: NetScopeTokens.spaceSm,
            ),
            child: _ThemePreferenceMenuButton(controller: themeController!),
          )
        else
          const SizedBox(width: NetScopeTokens.spaceSm),
      ],
    );
  }
}

class _CircularHeaderIconButton extends StatelessWidget {
  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;

  const _CircularHeaderIconButton({
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: InkResponse(
          onTap: onPressed,
          radius: 22,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: NetScopeTokens.minTouchTarget,
              minHeight: NetScopeTokens.minTouchTarget,
            ),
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
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemePreferenceMenuButton extends StatelessWidget {
  final ThemeModeController controller;

  const _ThemePreferenceMenuButton({required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);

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
          tooltip: l10n.themeAppearance,
          initialValue: controller.themeMode,
          onSelected: controller.setThemeMode,
          padding: EdgeInsets.zero,
          position: PopupMenuPosition.under,
          itemBuilder: (ctx) => [
            buildItem(
              ThemeMode.system,
              l10n.themeSystemDefault,
              Icons.brightness_auto_rounded,
            ),
            buildItem(
              ThemeMode.light,
              l10n.themeLight,
              Icons.light_mode_outlined,
            ),
            buildItem(
              ThemeMode.dark,
              l10n.themeDark,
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
