import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/database/app_database.dart';
import '../../core/services/usage_sync_coordinator.dart';
import '../../core/services/wifi_traffic_service.dart';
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
import '../service_locator.dart';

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

  UsageSyncCoordinator? _syncCoordinator;
  bool _pendingExternalRefresh = false;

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
    if (getIt.isRegistered<UsageSyncCoordinator>()) {
      _syncCoordinator = getIt<UsageSyncCoordinator>();
      _syncCoordinator!.addListener(_onUsageDataInvalidated);
    }
    WidgetsBinding.instance.addObserver(this);

    _monitoring.initialize();
    _networks.load();
    _usageOverview.load();
  }

  void _onUsageDataInvalidated() {
    if (!mounted) return;
    if (widget.isActive) {
      _refreshSummariesSilently();
    } else {
      _pendingExternalRefresh = true;
    }
  }

  void _refreshSummariesSilently() {
    _pendingExternalRefresh = false;
    _usageOverview.load(silent: true);
    _dailyAlerts?.load(silent: true);
    _networks.load();
  }

  @override
  void didUpdateWidget(covariant DashboardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      _refreshSummariesSilently();
    } else if (widget.isActive && _pendingExternalRefresh) {
      _refreshSummariesSilently();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _monitoring.refresh();
      _usageOverview.load(silent: true);
      _dailyAlerts?.load(silent: true);
    }
  }

  void _onMonitoringUpdate(MonitoringState state) {
    if (!mounted) return;
    _detectNetworkTransition();
    setState(() {});

    if (!state.isMonitoring && !state.isBusy) {
      _usageOverview.load(silent: true);
      _dailyAlerts?.load(silent: true);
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
    _syncCoordinator?.removeListener(_onUsageDataInvalidated);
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
    _syncCoordinator?.notifyUsageChanged();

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          assigned
              ? 'Network "${created.name}" saved and assigned.'
              : 'Network "${created.name}" saved.',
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

    final confirmed = await confirmSessionNetworkChange(
      context,
      currentLabel: _activeNetwork?.name ?? 'Unassigned',
      nextLabel: selected?.name ?? 'Unassigned',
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
              'Session network changed to ${selected?.name ?? "Unassigned"}.',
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
      _dailyAlerts?.load(silent: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final monitoring = _monitoring.state;
    final overview = _usageOverview.state;
    final isBusy = monitoring.isBusy;
    final detection = _pendingDetection;

    return Scaffold(
      appBar: AppBar(
        title: const Text('NetScope'),
        centerTitle: true,
        actions: [
          if (_dailyAlerts != null)
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              tooltip: 'Daily Usage Alerts',
              onPressed: _openAlertsSettings,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
                locationPermission: monitoring.locationPermission,
                onRequestLocationPermission:
                    _monitoring.requestLocationPermission,
                onOpenLocationSettings: () => _monitoring.openLocationSettings(
                  locationServices: monitoring.locationPermission.readiness ==
                      SsidPermissionReadiness.locationServicesDisabled,
                ),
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
                  monitoring.errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                          monitoring.errorMessage!,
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
                        child: const Text('Dismiss'),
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

              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Traffic is measured for the entire Wi-Fi interface — not per SSID. '
                  'Saved networks only organize and classify sessions; they do not '
                  'isolate usage.',
                  style: TextStyle(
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
                onFilterChanged: _usageOverview.changeDateFilter,
                onRetry: () => _usageOverview.load(),
              ),

              if (_dailyAlerts != null) ...[
                const SizedBox(height: 16),
                DailyUsageAlertCard(
                  settings: _dailyAlerts!.state.settings,
                  status: _dailyAlerts!.state.usageStatus,
                  permissionStatus: _dailyAlerts!.state.permissionStatus,
                  isLoading: _dailyAlerts!.state.isLoading,
                  onTap: _openAlertsSettings,
                  onRequestPermission: () =>
                      _dailyAlerts!.requestNotificationPermission(),
                  onOpenSettings: () => _dailyAlerts!.openNotificationSettings(),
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
