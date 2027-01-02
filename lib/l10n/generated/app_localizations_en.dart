// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'NetScope';

  @override
  String get navDashboard => 'Dashboard';

  @override
  String get navHistory => 'History';

  @override
  String get navSettings => 'Settings';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonSave => 'Save';

  @override
  String get commonClose => 'Close';

  @override
  String get commonDelete => 'Delete';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonDismiss => 'Dismiss';

  @override
  String get commonClear => 'Clear';

  @override
  String get unassigned => 'Unassigned';

  @override
  String get unassignedManual => 'Unassigned (Manual)';

  @override
  String get unassignedRecovered => 'Unassigned (Recovered)';

  @override
  String get unknownNetwork => 'Unknown Network';

  @override
  String get unknown => 'Unknown';

  @override
  String get unknownDuration => 'Unknown duration';

  @override
  String get notRecorded => 'Not recorded';

  @override
  String percentLabel(String percent) {
    return '$percent%';
  }

  @override
  String get onboardingTitle => 'Before you start';

  @override
  String get onboardingPoint1 =>
      'NetScope measures your whole Wi-Fi interface — not per saved network or SSID.';

  @override
  String get onboardingPoint2 =>
      'Labels only organize your history. Choosing a label does not connect your device to Wi-Fi.';

  @override
  String get onboardingPoint3 =>
      'Manual entries are separate from measured usage and are not counted in daily limit alerts.';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingFinish => 'Finish';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguageSection => 'Language';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsLanguageSystemSubtitle => 'Follow your device language';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageArabic => 'العربية';

  @override
  String get settingsHelpEntry => 'How NetScope Works';

  @override
  String get settingsHelpSubtitle =>
      'How measurement, labels, record types, and alerts work';

  @override
  String get settingsOnboardingReplay => 'Show onboarding again';

  @override
  String get settingsOnboardingReplaySubtitle =>
      'Review the measurement and label basics on the Dashboard';

  @override
  String get helpTitle => 'How NetScope Works';

  @override
  String get helpIntro =>
      'NetScope is a local traffic monitor for your Android device. Here is how its numbers and labels fit together.';

  @override
  String get helpMeasurementTitle => 'How usage is measured';

  @override
  String get helpMeasurementBody =>
      'NetScope measures the traffic of the entire Wi-Fi interface on your device. It records total download and upload traffic, not bytes per saved network or per SSID. Saving or choosing a network label never connects your device to Wi-Fi.';

  @override
  String get helpLabelsTitle => 'What network labels do';

  @override
  String get helpLabelsBody =>
      'Saved network names only organize and classify your session history. Selecting a label on the Dashboard tells NetScope how to name the next session; it does not connect to Wi-Fi, switch networks, or isolate traffic.';

  @override
  String get helpRecordTypesTitle => 'Measured, Recovered, and Manual records';

  @override
  String get helpRecordTypesBody =>
      'Measured records show usage recorded while monitoring was active. Recovered records show usage recovered after an unexpected interruption, subject to available evidence and system limitations, and stay Unassigned when the network cannot be verified. Manual entries are historical usage added manually by you and are never treated as measured sessions.';

  @override
  String get helpUnassignedTitle => 'Unassigned sessions';

  @override
  String get helpUnassignedBody =>
      'Unassigned sessions are real records that do not yet have a network label. You can select Unassigned sessions in History and reassign them to a saved network later; only the label changes, while the measured bytes and timestamps stay the same.';

  @override
  String get helpAlertsTitle => 'Daily usage alerts';

  @override
  String get helpAlertsBody =>
      'A daily limit counts Measured + Recovered usage for the current Africa/Cairo reporting day. Manual entries are excluded from daily limit alerts. Alerts are evaluated at 50%, 80%, and 100% of your limit (or the thresholds you choose), and each threshold notifies at most once per reporting day.';

  @override
  String get helpAlertsBackgroundTitle =>
      'Alert evaluation and background limits';

  @override
  String get helpAlertsBackgroundBody =>
      'Daily usage alerts are evaluated while NetScope is running and when monitoring updates. Android may delay or stop background work, so alerts are not guaranteed to arrive at the exact moment a limit is crossed or while the app is fully closed.';

  @override
  String get helpMonitoringTitle => 'Starting and stopping monitoring';

  @override
  String get helpMonitoringBody =>
      'Monitoring starts on the Dashboard when Wi-Fi is connected. It continues in the background after you leave the app and can be stopped from the Dashboard or the ongoing notification. Only one network can label the active session at a time; changing the network while monitoring splits the session so earlier traffic keeps its previous label.';

  @override
  String get helpManualTitle => 'Adding historical usage';

  @override
  String get helpManualBody =>
      'Use Add Usage in History to record usage from before monitoring started. Manual entries can include a date, optional start and end times, download and upload amounts, a network label, and notes. They are separate from measured records and never count toward daily limit alerts.';

  @override
  String get helpOverviewTitle => 'Reading Usage Overview and Analysis';

  @override
  String get helpOverviewBody =>
      'Usage Overview on the Dashboard summarizes completed records for the selected period and excludes the live session. Usage Analysis in History aggregates completed records by period and network, shows a source breakdown when Recovered or Manual data exists, and rotates active monitoring sessions at midnight (Africa/Cairo) so daily totals stay accurate. Only completed records appear in charts.';

  @override
  String get helpPrivacyTitle => 'Permissions & Local Privacy';

  @override
  String get helpPrivacyBody =>
      'NetScope operates offline and stores all usage records, labels, notes, and settings locally on your device. Android Auto Backup is disabled. Device-to-device transfer behavior may vary depending on Android version and device manufacturer. Location permission is requested only so Android can expose the current Wi-Fi network name (SSID); geographic coordinates are never collected or stored, and monitoring works without it. Clearing app storage or uninstalling deletes all local data.';

  @override
  String get dashboardAlertsTooltip => 'Daily Usage Alerts';

  @override
  String dashboardNetworkSavedAssigned(String name) {
    return 'Network \"$name\" saved and assigned.';
  }

  @override
  String dashboardNetworkSaved(String name) {
    return 'Network \"$name\" saved.';
  }

  @override
  String dashboardNetworkChanged(String name) {
    return 'Session network changed to $name.';
  }

  @override
  String get dashboardMeasureNote =>
      'Traffic is measured for the entire Wi-Fi interface — not per SSID. Saved networks only organize and classify sessions; they do not isolate usage.';

  @override
  String get currentSessionTitle => 'Current Session';

  @override
  String get statusIdle => 'Idle';

  @override
  String get statusMonitoring => 'Monitoring';

  @override
  String get statusConnectionLost => 'Connection lost';

  @override
  String get statusError => 'Error';

  @override
  String get wifiNotConnected => 'Wi-Fi: Not connected';

  @override
  String get wifiConnected => 'Wi-Fi: Connected';

  @override
  String get sessionNetworkNone => 'Session network: —';

  @override
  String get sessionNetworkUnassigned => 'Session network: Unassigned';

  @override
  String sessionNetworkNamed(String name) {
    return 'Session network: $name';
  }

  @override
  String get connectionLostNotice => 'Connection lost — measurement stopped';

  @override
  String get measurementUnavailable =>
      'Traffic measurement unavailable on this device or Android version';

  @override
  String ssidLine(String ssid) {
    return 'SSID: \"$ssid\"';
  }

  @override
  String get unavailableValue => 'Unavailable';

  @override
  String get totalTraffic => 'Total Traffic';

  @override
  String get lastMeasured => 'Last measured';

  @override
  String get metricDownload => 'Download';

  @override
  String get metricUpload => 'Upload';

  @override
  String get metricDuration => 'Duration';

  @override
  String get startMonitoring => 'Start Monitoring';

  @override
  String get starting => 'Starting...';

  @override
  String get connectToWifiToStart => 'Connect to Wi-Fi to start monitoring';

  @override
  String get stopMonitoring => 'Stop Monitoring';

  @override
  String get stopping => 'Stopping...';

  @override
  String get monitoringBackgroundNote =>
      'Monitoring continues in the background — you can close the app.';

  @override
  String get monitoringCardTitle => 'Monitoring';

  @override
  String get monitoringNotMonitoring => 'Not monitoring';

  @override
  String get monitoringConnectionLostBadge => 'Connection Lost';

  @override
  String wifiConnectedWithSsid(String ssid) {
    return 'Wi-Fi: Connected — \"$ssid\"';
  }

  @override
  String get wifiConnectedNoSsid =>
      'Wi-Fi: Connected — Network name unavailable';

  @override
  String get start => 'Start';

  @override
  String get monitoringBackgroundNoteMenu =>
      'Monitoring continues in the background — you can close the app. Stop it from the notification or the menu.';

  @override
  String get alertCardTitle => 'Daily Usage Alert';

  @override
  String get alertLoading => 'Loading';

  @override
  String get alertLoadingSubtitle => 'Loading daily usage...';

  @override
  String get alertUnavailableSubtitle =>
      'Usage unavailable — cannot read confirmed data';

  @override
  String get alertNoLimit => 'No limit';

  @override
  String alertNoLimitSubtitle(String used) {
    return '$used used today • No limit set';
  }

  @override
  String alertSubtitleRemaining(String used, String limit, String remaining) {
    return '$used / $limit • $remaining remaining';
  }

  @override
  String alertSubtitleLimitReached(String used, String limit) {
    return '$used / $limit • Limit reached';
  }

  @override
  String get alertDisabled => 'Disabled';

  @override
  String get alertApproaching => 'Approaching';

  @override
  String get alertLimitReached => 'Limit reached';

  @override
  String get alertsTitle => 'Daily Usage Alerts';

  @override
  String get alertsValidationInvalidNumber =>
      'Enter a valid numeric limit in GB.';

  @override
  String get alertsValidationLimitRequired =>
      'Enter a positive daily limit in GB to enable alerts.';

  @override
  String get alertsValidationSelectThreshold =>
      'Select at least one alert threshold.';

  @override
  String get alertsSaved => 'Daily usage alert settings saved.';

  @override
  String get alertsEnableTitle => 'Enable Daily Alerts';

  @override
  String get alertsEnableSubtitle =>
      'One global limit across all networks (Africa/Cairo day)';

  @override
  String get alertsLimitLabel => 'Daily limit (GB)';

  @override
  String get alertsLimitHint => 'e.g. 2 or 1.5';

  @override
  String get alertsThresholdsTitle => 'Alert thresholds';

  @override
  String get alertsCountsNote =>
      'Counts Measured + Recovered usage only. Manual entries are excluded.';

  @override
  String get alertsSaving => 'Saving...';

  @override
  String get alertsSaveSettings => 'Save Settings';

  @override
  String get alertsSummaryTitle => 'Today\'s Usage Summary';

  @override
  String get alertsUsageUnavailable => 'Usage unavailable';

  @override
  String get alertsUnableReadUsage =>
      'Unable to read confirmed usage right now.';

  @override
  String get alertsNoLimitConfigured => 'No daily limit configured yet.';

  @override
  String alertsLimitReachedSummary(String percent, String remaining) {
    return 'Limit reached ($percent%) • $remaining remaining';
  }

  @override
  String alertsUsedSummary(String percent, String remaining) {
    return '$percent% used • $remaining remaining';
  }

  @override
  String alertsIncludesRecovered(String measured, String recovered) {
    return 'Includes $measured measured and $recovered recovered.';
  }

  @override
  String get alertsNotificationsEnabledTitle => 'Notifications enabled';

  @override
  String get alertsNotificationsEnabledSubtitle =>
      'Alerts are checked while NetScope runs or updates; background delivery is subject to Android limits.';

  @override
  String get alertsPermissionDenied =>
      'Notification permission is denied. Enable it in Android settings to receive alerts.';

  @override
  String get alertsAppNotificationsOff =>
      'App notifications are turned off in Android system settings.';

  @override
  String get alertsChannelDisabled =>
      'The Daily Usage Alerts channel is disabled in Android system settings.';

  @override
  String get alertsPermissionUnknown =>
      'Notification permission status could not be verified on this platform.';

  @override
  String get alertsNotificationsDisabled => 'Notifications disabled';

  @override
  String get alertsOpenSettings => 'Open Notification Settings';

  @override
  String get alertsLoadFailed =>
      'Could not load alert settings. Please try again.';

  @override
  String get alertsSaveFailed =>
      'Could not save alert settings. Please try again.';

  @override
  String get overviewTitle => 'Usage Overview';

  @override
  String get overviewCompletedOnly =>
      'Completed sessions only • excludes live session';

  @override
  String get overviewNoSessionsTitle => 'No completed sessions in this period';

  @override
  String get overviewNoSessionsSubtitle =>
      'Sessions appear here after monitoring stops or Wi-Fi rotates.';

  @override
  String get metricTotal => 'Total';

  @override
  String get overviewAllSessionsNetworks => 'All sessions · all networks';

  @override
  String get usageOverviewLoadFailed =>
      'Unable to load usage data. Please try again.';

  @override
  String get dateToday => 'Today';

  @override
  String get dateYesterday => 'Yesterday';

  @override
  String get dateThisWeek => 'This Week';

  @override
  String get dateLast7Days => 'Last 7 Days';

  @override
  String get dateLast30Days => 'Last 30 Days';

  @override
  String get dateThisMonth => 'This Month';

  @override
  String get dateAllTime => 'All Time';

  @override
  String get dateCustomRange => 'Custom Range';

  @override
  String get filterNetworkLabel => 'Network:';

  @override
  String get filterPeriodLabel => 'Period:';

  @override
  String get filterAllNetworks => 'All Networks';

  @override
  String get deletedNetwork => 'Deleted network';

  @override
  String get analysisNoMatchFilters => 'No usage matches these filters';

  @override
  String get analysisNoUsageYet => 'No usage recorded yet';

  @override
  String analysisNoMatchDetail(String network, String period) {
    return 'No completed sessions match \"$network\" in $period.';
  }

  @override
  String get analysisEmptyDetail =>
      'Completed sessions will appear here as daily traffic analysis.';

  @override
  String get resetFilters => 'Reset Filters';

  @override
  String get analysisTitle => 'Usage Analysis';

  @override
  String get totalUsage => 'Total Usage';

  @override
  String get completedSessions => 'Completed Sessions';

  @override
  String get breakdownBySource => 'Breakdown by source';

  @override
  String get measured => 'Measured';

  @override
  String get recovered => 'Recovered';

  @override
  String get manual => 'Manual';

  @override
  String get analysisFootnote =>
      'Includes completed sessions only. Sessions are automatically rotated at midnight (Africa/Cairo) to keep daily totals accurate.';

  @override
  String get usageAnalysisDateError =>
      'The start date must be before the end date.';

  @override
  String get usageAnalysisLoadFailed => 'Could not load usage analysis.';

  @override
  String get noUsageDataPeriod => 'No usage data for this period';

  @override
  String get manualEntryEditTitle => 'Edit Manual Entry';

  @override
  String get manualEntryAddTitle => 'Add Manual Usage';

  @override
  String get manualEntrySubtitle =>
      'Record historical usage from before monitoring started.';

  @override
  String get fieldDate => 'Date';

  @override
  String get fieldTimeRangeOptional => 'Time Range (optional)';

  @override
  String get timeStart => 'Start';

  @override
  String get timeEnd => 'End';

  @override
  String get manualEntryProvideBothTimesHelp =>
      'Provide both times or leave both empty.';

  @override
  String get fieldDownload => 'Download';

  @override
  String get fieldUpload => 'Upload';

  @override
  String get fieldNetwork => 'Network';

  @override
  String get fieldNotesOptional => 'Notes (optional)';

  @override
  String get manualEntryNotesHint => 'e.g. \"Morning usage before install\"';

  @override
  String get manualEntrySaveChanges => 'Save Changes';

  @override
  String get manualEntrySaveEntry => 'Save Entry';

  @override
  String get manualEntryErrorBothTimes =>
      'Provide both start and end times, or leave both empty.';

  @override
  String get manualEntryErrorEndAfterStart =>
      'End time must be after start time.';

  @override
  String get manualEntryErrorAtLeastOne =>
      'At least one of download or upload must be non-zero.';

  @override
  String get manualEntryErrorInvalidNumber =>
      'Enter a valid non-negative number';

  @override
  String get manualEntryErrorSaveFailed =>
      'Could not save entry. Please try again.';

  @override
  String get datePickerUsageDateHelp => 'Select usage date';

  @override
  String get timePickerStartHelp => 'Start time';

  @override
  String get timePickerEndHelp => 'End time';

  @override
  String get manualEntrySaved => 'Manual entry saved.';

  @override
  String sessionNumber(String id) {
    return 'Session #$id';
  }

  @override
  String get recoveredNotice =>
      'Recovered across an unexpected monitoring interruption. Kept Unassigned because the exact network during the gap cannot be verified.';

  @override
  String bytesValue(String bytes) {
    return '$bytes bytes';
  }

  @override
  String get started => 'Started';

  @override
  String get ended => 'Ended';

  @override
  String get timeRange => 'Time range';

  @override
  String get deleteEntryTitle => 'Delete Entry';

  @override
  String get deleteEntryBody =>
      'This will permanently delete this manual usage entry. This cannot be undone.';

  @override
  String get entryDeleted => 'Entry deleted.';

  @override
  String get deleteEntryFailed => 'Could not delete entry. Please try again.';

  @override
  String downPrefix(String value) {
    return 'Down: $value';
  }

  @override
  String upPrefix(String value) {
    return 'Up: $value';
  }

  @override
  String reassignTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reassign $count sessions',
      one: 'Reassign 1 session',
    );
    return '$_temp0';
  }

  @override
  String get reassignSubtitle =>
      'Only the network label changes. Download, upload, total usage and timestamps stay exactly as measured.';

  @override
  String get reassignCreateNetwork => 'Create a network';

  @override
  String get reassignNewNetwork => 'New network…';

  @override
  String get reassignNetworkNameLabel => 'Network name';

  @override
  String get reassignNetworkNameHint => 'e.g. Hostel WiFi';

  @override
  String get reassignApplying => 'Applying…';

  @override
  String get reassignConfirm => 'Confirm reassignment';

  @override
  String get reassignErrorNameRequired => 'Enter a name for the new network.';

  @override
  String get reassignErrorSelectSaved => 'Select a saved network.';

  @override
  String get reassignErrorDuplicate =>
      'A network with this name already exists.';

  @override
  String get classificationChangesTitle => 'Classification changes';

  @override
  String get classificationChangesSubtitle =>
      'Local record of reassignments. It never leaves this device.';

  @override
  String get classificationChangesLoadError =>
      'Could not load the change history.';

  @override
  String get classificationChangesEmpty => 'No classification changes yet.';

  @override
  String classificationChangesEntry(int count, String network) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
    );
    return '$_temp0 → $network';
  }

  @override
  String get undone => 'Undone';

  @override
  String get confirmNetworkTitle => 'Change session network?';

  @override
  String confirmNetworkCurrent(String currentLabel) {
    return 'Traffic measured so far stays recorded as “$currentLabel”.';
  }

  @override
  String confirmNetworkNext(String nextLabel) {
    return 'New traffic is recorded as “$nextLabel”. Monitoring keeps running.';
  }

  @override
  String get confirmNetworkNote =>
      'Only one network can be active at a time, so history gets a separate entry for each part.';

  @override
  String get change => 'Change';

  @override
  String get addNetworkTitle => 'Add Wi-Fi Network';

  @override
  String get addNetworkDescription =>
      'Enter a name to identify this network profile (e.g. Dorm WiFi, Library).';

  @override
  String get addNetworkNameLabel => 'Network Name';

  @override
  String get addNetworkNameHint => 'e.g. Dorm WiFi';

  @override
  String get addNetworkSaveFailed =>
      'Could not save the network. Please try again.';

  @override
  String get chooseNetworkTitle => 'Choose Network';

  @override
  String get chooseNetworkSubtitle =>
      'Assign the current Wi-Fi connection to a profile.';

  @override
  String get chooseNetworkEmptyTitle => 'No saved networks yet.';

  @override
  String get chooseNetworkEmptySubtitle =>
      'Add a network profile on the Dashboard to classify sessions.';

  @override
  String get keepUnassigned => 'Keep Unassigned';

  @override
  String get nextSessionNetworkTitle => 'Network for next session';

  @override
  String get addNetwork => 'Add Network';

  @override
  String get noSavedNetworksUnassigned =>
      'No saved networks. Sessions will start as Unassigned.';

  @override
  String get labelsNote =>
      'Labels sessions for reporting. Does not connect device to Wi-Fi.';

  @override
  String get sessionNetworkTitle => 'Session Network';

  @override
  String get noSavedNetworksYet => 'No saved networks yet';

  @override
  String get saveNetworkToClassify =>
      'Save a network name (e.g. Dorm WiFi) to classify sessions.';

  @override
  String get savedNetworkDetected => 'Saved network detected';

  @override
  String get newNetworkDetected => 'New network detected';

  @override
  String savedNetworkDetectedBody(String ssid, String name) {
    return '“$ssid” matches your saved profile “$name”. Use it for this session? Traffic measured so far stays Unassigned.';
  }

  @override
  String newNetworkDetectedBody(String ssid) {
    return '“$ssid” is not saved yet. Add it and use it for this session? Traffic measured so far stays Unassigned.';
  }

  @override
  String useNamedNetwork(String name) {
    return 'Use “$name”';
  }

  @override
  String get addAndUse => 'Add & use';

  @override
  String get historyTitle => 'Session History';

  @override
  String get tabSessions => 'Sessions';

  @override
  String get tabUsageAnalysis => 'Usage Analysis';

  @override
  String reassignedSnackbar(int count, String network) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reassigned $count sessions to $network.',
      one: 'Reassigned 1 session to $network.',
    );
    return '$_temp0';
  }

  @override
  String get undo => 'Undo';

  @override
  String get reassignmentUndone => 'Reassignment undone.';

  @override
  String get undoFailed => 'Could not undo the change. Please try again.';

  @override
  String selectedUnassignedCount(int count) {
    return '$count unassigned selected';
  }

  @override
  String get reassign => 'Reassign';

  @override
  String get noSessionsMatch => 'No sessions match your filters';

  @override
  String get noSessionsMatchHint =>
      'Try choosing a different network or date range.';

  @override
  String get noSessionsRecorded => 'No sessions recorded yet';

  @override
  String get noSessionsRecordedHint =>
      'Start and stop a session on the Dashboard to see your traffic history here.';

  @override
  String get addUsage => 'Add Usage';

  @override
  String get addManualUsageTooltip => 'Add manual historical usage entry';

  @override
  String alertTitleUsage(int threshold) {
    return 'Daily data usage alert ($threshold%)';
  }

  @override
  String alertTitleLimitReached(int threshold) {
    return 'Daily data limit reached ($threshold%)';
  }

  @override
  String alertBodyUsage(String used, String limit) {
    return 'Used $used of $limit today (Africa/Cairo). Manual entries excluded.';
  }

  @override
  String get errorNetworkNameEmpty => 'Network name cannot be empty.';

  @override
  String errorNetworkDuplicate(String name) {
    return 'A network named \"$name\" already exists.';
  }

  @override
  String get errorSessionEndBeforeStart =>
      'Session end time cannot be before start time.';

  @override
  String get errorSessionNegativeDuration =>
      'Session duration cannot be negative.';

  @override
  String get errorSessionNegativeDownload =>
      'Session download size cannot be negative.';

  @override
  String get errorSessionNegativeUpload =>
      'Session upload size cannot be negative.';

  @override
  String get errorSessionNegativeTotal =>
      'Session total size cannot be negative.';

  @override
  String get errorSessionRetrieveFailed =>
      'Failed to retrieve the saved session.';

  @override
  String get errorManualNegativeBytes =>
      'Download and upload bytes cannot be negative.';

  @override
  String get errorManualBothZero =>
      'At least one of download or upload must be greater than zero.';

  @override
  String get errorManualTimesBothOrNeither =>
      'Start time and end time must both be provided or both omitted.';

  @override
  String get errorManualEndAfterStart => 'End time must be after start time.';

  @override
  String get errorManualNotFound => 'Session not found.';

  @override
  String get errorManualOnlyEdit => 'Only manual records can be edited.';

  @override
  String get errorManualOnlyDelete => 'Only manual records can be deleted.';

  @override
  String get errorManualCreateRetrieveFailed =>
      'Failed to retrieve newly created manual session.';

  @override
  String get errorManualUpdateFailed => 'Failed to update manual session.';

  @override
  String get errorAlertsLimitFinite => 'Daily limit must be a finite number.';

  @override
  String get errorAlertsLimitPositive =>
      'Daily limit must be greater than zero.';

  @override
  String get errorAlertsLimitMax =>
      'Daily limit exceeds the maximum supported value.';

  @override
  String get errorAlertsLimitAtLeastOneByte =>
      'Daily limit must be at least 1 byte.';

  @override
  String get errorAlertsThresholdRange =>
      'Alert threshold must be between 1% and 100%.';

  @override
  String errorAlertsThresholdDuplicate(String percent) {
    return 'Duplicate alert threshold: $percent%.';
  }

  @override
  String get errorAlertsEnableWithoutLimit =>
      'Cannot enable daily usage alerts without a positive daily limit.';

  @override
  String get errorReassignSelectAtLeastOne => 'Select at least one session.';

  @override
  String get errorReassignNetworkMissing =>
      'The selected network no longer exists.';

  @override
  String get errorReassignSessionsMissing =>
      'Some selected sessions no longer exist. Reload and try again.';

  @override
  String get errorReassignOnlyUnassigned =>
      'Only unassigned sessions can be reassigned.';

  @override
  String get errorReassignOpMissing => 'This change no longer exists.';

  @override
  String get errorReassignAlreadyUndone => 'This change was already undone.';

  @override
  String get errorSessionsLoadFailed =>
      'Failed to load sessions. Pull down to retry.';

  @override
  String get errorMonitoringStartFailed => 'Monitoring service did not start.';

  @override
  String get errorMonitoringNoActiveSession =>
      'Monitoring service did not report an active session.';

  @override
  String get errorMonitoringStopFailed => 'Monitoring service did not stop.';

  @override
  String get errorMonitoringUnexpected =>
      'Something went wrong while updating monitoring. Please try again.';

  @override
  String get errorMonitoringPlatform =>
      'The monitoring service reported an error. Please try again.';

  @override
  String get reassignFailed => 'Could not reassign sessions. Please try again.';

  @override
  String get unitMb => 'MB';

  @override
  String get unitGb => 'GB';

  @override
  String get dateOnly => 'Date only';

  @override
  String get commonBack => 'Back';

  @override
  String get themeAppearance => 'Theme appearance';

  @override
  String get themeSystemDefault => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String historyTodayHeader(String date) {
    return 'Today — $date';
  }

  @override
  String historyYesterdayHeader(String date) {
    return 'Yesterday — $date';
  }

  @override
  String get overviewRecordedNote =>
      'Recorded usage (includes manual entries) • excludes live';

  @override
  String get periodShortToday => '1D';

  @override
  String get periodShortYesterday => 'YD';

  @override
  String get periodShortThisMonth => 'MO';

  @override
  String get periodMoreOptions => 'More periods';

  @override
  String get analysisPeriodDaily => 'Daily';

  @override
  String get analysisPeriodWeekly => 'Weekly';

  @override
  String get analysisPeriodMonthly => 'Monthly';

  @override
  String get analysisCustomDateRange => 'Custom date range';

  @override
  String analysisTotalUsageForPeriod(String period) {
    return 'Total Usage • $period';
  }

  @override
  String get analysisCompletedLabel => 'Completed';

  @override
  String analysisCompletedSessionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
    );
    return '$_temp0';
  }

  @override
  String analysisMeasuredBadge(String value) {
    return 'Measured: $value';
  }

  @override
  String analysisRecoveredBadge(String value) {
    return 'Recovered: $value';
  }

  @override
  String analysisManualBadge(String value) {
    return 'Manual: $value';
  }

  @override
  String get analysisDailyUsage => 'Daily Usage';

  @override
  String get analysisLegendDown => 'Down';

  @override
  String get analysisLegendUp => 'Up';

  @override
  String get analysisLocalMidnightFootnote =>
      'Includes completed sessions only. Sessions are automatically rotated at local midnight to keep daily totals accurate.';

  @override
  String get analysisNoDailyBreakdown =>
      'No daily breakdown available for this period';

  @override
  String get unitB => 'B';

  @override
  String get unitKb => 'KB';

  @override
  String get chartUnitG => 'G';

  @override
  String get chartUnitM => 'M';

  @override
  String get chartUnitK => 'K';

  @override
  String get chartUnitB => 'B';

  @override
  String get currentReadyToMonitor => 'Ready to monitor';

  @override
  String get currentOffline => 'Offline';

  @override
  String get currentBackgroundActive => 'Background active';

  @override
  String get currentWaitingForWifi => 'Waiting for Wi-Fi';

  @override
  String get currentActionRequired => 'Action required';

  @override
  String get sessionNetworkLabelTitle => 'Session Network Label';

  @override
  String get currentMeasureFootnote =>
      'Traffic is measured for the entire Wi-Fi interface — saved networks organize sessions only.';

  @override
  String alertFooterRemaining(String percent, String remaining) {
    return '$percent% of daily limit • $remaining left';
  }

  @override
  String alertFooterLimitReached(String percent) {
    return '$percent% of daily limit • Limit reached';
  }

  @override
  String get configure => 'Configure';

  @override
  String get alertsThresholdSubtitleNone =>
      'Select at least one threshold below';

  @override
  String alertsThresholdSubtitleSingle(String threshold) {
    return 'Local notification at $threshold';
  }

  @override
  String alertsThresholdSubtitleDouble(String first, String second) {
    return 'Local notifications at $first and $second';
  }

  @override
  String alertsThresholdSubtitleMany(String head, String last) {
    return 'Local notifications at $head, and $last';
  }

  @override
  String get alertsTodaysCountedUsage => 'Today\'s Counted Usage';

  @override
  String get alertsRemaining => 'Remaining';

  @override
  String get alertsThresholdOff => 'Off';

  @override
  String get alertsThresholdHit => 'Hit';

  @override
  String get alertsThresholdNext => 'Next';

  @override
  String get alertsThresholdLimitHit => 'Limit hit';

  @override
  String get alertsThresholdSelected => 'Selected';

  @override
  String alertsThresholdWithAmount(String amount, String status) {
    return '$amount • $status';
  }

  @override
  String alertsThresholdSemantics(String threshold) {
    return '$threshold% alert threshold';
  }

  @override
  String get alertsGlobalDailyLimit => 'Global Daily Limit (GB)';

  @override
  String get alertsLimitHintExample => 'e.g. 5.0';

  @override
  String get alertPermissionAllowed => 'Allowed';

  @override
  String get alertPermissionNotSet => 'Not Set';

  @override
  String get alertPermissionDenied => 'Denied';

  @override
  String get alertPermissionBlocked => 'Blocked';

  @override
  String get alertPermissionTurnedOff => 'Turned Off';

  @override
  String get alertPermissionChannelMuted => 'Channel Muted';

  @override
  String get alertsNotTurnedOnTitle => 'Notifications not turned on yet';

  @override
  String get alertsNotTurnedOnBody =>
      'Allow notifications so NetScope can alert you when daily usage crosses your thresholds.';

  @override
  String get alertsBlockedInSettingsTitle =>
      'Notifications blocked in settings';

  @override
  String get alertsPermissionBlockedBody =>
      'Notification permission is blocked in Android settings. Open settings to allow alerts.';

  @override
  String get alertsNotificationPermission => 'Notification Permission';

  @override
  String alertsRulesSentence(
    String measuredTerm,
    String recoveredTerm,
    String manualTerm,
  ) {
    return 'Daily limit progress includes $measuredTerm and $recoveredTerm Wi-Fi traffic for today. $manualTerm records are excluded.';
  }

  @override
  String get alertsRulesMeasuredTerm => 'Measured';

  @override
  String get alertsRulesRecoveredTerm => 'Recovered';

  @override
  String get alertsRulesManualTerm => 'Manual';

  @override
  String alertsPresetSemantics(String gb) {
    return '$gb GB preset';
  }

  @override
  String get manualEntrySubtitleExtended =>
      'Record historical usage from before monitoring started. Manual entries are excluded from daily limit alerts.';

  @override
  String get manualEntryStartPlaceholder => 'Start (e.g. 08:30 AM)';

  @override
  String get manualEntryEndPlaceholder => 'End (e.g. 10:15 AM)';

  @override
  String get manualEntryTimesHelperExtended =>
      'Provide both times or leave both empty (records Unknown duration).';

  @override
  String get sessionDetailsTitle => 'Session Details';

  @override
  String get recordTypeManualEntry => 'Manual Entry';

  @override
  String get recordTypeRecoveredSession => 'Recovered Session';

  @override
  String get recordTypeMeasuredSession => 'Measured Session';

  @override
  String get sessionTimeRangeLabel => 'Time Range';

  @override
  String get sessionNetworkClassificationLabel => 'Network Classification';

  @override
  String get sessionRecordTypeLabel => 'Record Type';

  @override
  String get sessionNotesLabel => 'Notes';

  @override
  String get sessionPolicyFootnote =>
      'Manual records can be edited or deleted. Measured and Recovered sessions are read-only and excluded from manual deletion.';

  @override
  String get filterNetworkField => 'Network';

  @override
  String get filterPeriodField => 'Period';

  @override
  String get dateCustomRangeEllipsis => 'Custom Range...';

  @override
  String get downLabelPrefix => 'Down: ';

  @override
  String get upLabelPrefix => 'Up: ';

  @override
  String get periodShort7Days => '7D';

  @override
  String get periodShort30Days => '30D';
}
