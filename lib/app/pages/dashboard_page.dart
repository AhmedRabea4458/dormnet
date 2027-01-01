import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/database/app_database.dart';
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
import '../../features/networks/presentation/widgets/idle_network_selector_card.dart';
import '../../features/networks/presentation/widgets/network_assignment_card.dart';
import '../../features/networks/presentation/widgets/network_confirmation_card.dart';
import '../../features/sessions/presentation/widgets/confirm_session_network_change.dart';
import '../../features/sessions/data/repositories/sessions_repository.dart';
import '../../l10n/generated/app_localizations.dart';
import '../service_locator.dart';
import '../settings/app_settings_scope.dart';
import 'onboarding_card.dart';

class DashboardPage extends StatefulWidget {
  final NetworksRepository? networksRepository;
  final SessionsRepository? sessionsRepository;
  final MonitoringCubit? monitoringCubit;

  const DashboardPage({
    super.key,
    this.networksRepository,
    this.sessionsRepository,
    this.monitoringCubit,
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
    final periodStillCurrent = _monitoring.state.notificationPeriodId == null ||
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
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => ChooseNetworkSheet(
          networks: _networks.state.networks,
        ),
      );
      if (selected == null || !mounted) return;
      if (!_monitoring.state.isMonitoring) return;
      final periodStillCurrent = _monitoring.state.notificationPeriodId == null ||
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

    final l10n = AppLocalizations.of(context);
    final selected = newId == null
        ? null
        : _networks.state.networks.where((n) => n.id == newId).firstOrNull;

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
        final currentL10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).removeCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              currentL10n.dashboardNetworkChanged(
                selected?.name ?? currentL10n.unassigned,
              ),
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
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AlertsSettingsPage(),
      ),
    );
    if (mounted) {
      _dailyAlerts?.load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final monitoring = _monitoring.state;
    final overview = _usageOverview.state;
    final isBusy = monitoring.isBusy;
    final detection = _pendingDetection;
    final l10n = AppLocalizations.of(context);
    final settingsController = AppSettingsScope.maybeOf(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        centerTitle: true,
        actions: [
          if (_dailyAlerts != null)
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              tooltip: l10n.dashboardAlertsTooltip,
              onPressed: _openAlertsSettings,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 24,
            vertical: 20,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (settingsController != null &&
                  !settingsController.onboardingCompleted) ...[
                OnboardingCard(controller: settingsController),
                const SizedBox(height: 12),
              ],
              CurrentSessionCard(
                status: monitoring.status,
                isBusy: isBusy,
                isStarting: monitoring.isStarting,
                isStopping: monitoring.isStopping,
                wifiConnected: monitoring.wifiConnected,
                ssid: monitoring.detectedSsid,
                assignedNetworkName:
                    monitoring.isMonitoring ? _activeNetwork?.name : null,
                isUnassigned:
                    monitoring.isMonitoring &&
                    monitoring.activeSession?.networkId == null,
                activeSession: monitoring.activeSession,
                elapsed: monitoring.elapsed,
                measurementAvailable: !monitoring.isMeasurementUnavailable,
                onStart: _startMonitoring,
                onStop: _stopMonitoring,
              ),

              // Idle-only setup: network classification for the next session.
              // Kept visible even while Wi-Fi is disconnected — selecting a
              // network only labels the session, it does not require Wi-Fi.
              if (!monitoring.isMonitoring) ...[
                const SizedBox(height: 12),
                IdleNetworkSelectorCard(
                  networks: _networks.state.networks,
                  selectedNetworkId: _networks.state.pendingStartNetworkId,
                  isBusy: isBusy,
                  onChanged: (newId) => _networks.selectForStart(newId),
                  onAddPressed:
                      isBusy ? null : () => _showAddNetworkDialog(),
                ),
              ],

              if (detection != null) ...[
                const SizedBox(height: 12),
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
                  (monitoring.errorCode != null ||
                      monitoring.errorMessage != null)) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.error.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 20,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          localizeAppError(
                            l10n,
                            monitoring.errorCode,
                            fallbackMessage: monitoring.errorMessage,
                          ),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onErrorContainer,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: isBusy
                            ? null
                            : () => _monitoring.clearError(),
                        child: Text(l10n.commonDismiss),
                      ),
                    ],
                  ),
                ),
              ],

              if (monitoring.isMonitoring) ...[
                const SizedBox(height: 16),
                NetworkAssignmentCard(
                  networks: _networks.state.networks,
                  isActive: true,
                  isBusy: isBusy,
                  selectedNetworkId: monitoring.activeSession?.networkId,
                  onChanged: _handleNetworkSelectionChanged,
                  onAddPressed: isBusy ? null : () => _showAddNetworkDialog(),
                ),
              ],

              const SizedBox(height: 10),

              Padding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
                child: Text(
                  l10n.dashboardMeasureNote,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    height: 1.3,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 24),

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

              if (_dailyAlerts != null) ...[
                const SizedBox(height: 16),
                DailyUsageAlertCard(
                  settings: _dailyAlerts!.state.settings,
                  status: _dailyAlerts!.state.usageStatus,
                  isLoading: _dailyAlerts!.state.isLoading,
                  onTap: _openAlertsSettings,
                ),
              ],

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
