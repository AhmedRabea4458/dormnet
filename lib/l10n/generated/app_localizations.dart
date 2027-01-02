import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'NetScope'**
  String get appTitle;

  /// No description provided for @navDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get navDashboard;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// No description provided for @commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get commonDismiss;

  /// No description provided for @commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// No description provided for @unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get unassigned;

  /// No description provided for @unassignedManual.
  ///
  /// In en, this message translates to:
  /// **'Unassigned (Manual)'**
  String get unassignedManual;

  /// No description provided for @unassignedRecovered.
  ///
  /// In en, this message translates to:
  /// **'Unassigned (Recovered)'**
  String get unassignedRecovered;

  /// No description provided for @unknownNetwork.
  ///
  /// In en, this message translates to:
  /// **'Unknown Network'**
  String get unknownNetwork;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @unknownDuration.
  ///
  /// In en, this message translates to:
  /// **'Unknown duration'**
  String get unknownDuration;

  /// No description provided for @notRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not recorded'**
  String get notRecorded;

  /// No description provided for @percentLabel.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String percentLabel(String percent);

  /// No description provided for @onboardingTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get onboardingTitle;

  /// No description provided for @onboardingPoint1.
  ///
  /// In en, this message translates to:
  /// **'NetScope measures your whole Wi-Fi interface — not per saved network or SSID.'**
  String get onboardingPoint1;

  /// No description provided for @onboardingPoint2.
  ///
  /// In en, this message translates to:
  /// **'Labels only organize your history. Choosing a label does not connect your device to Wi-Fi.'**
  String get onboardingPoint2;

  /// No description provided for @onboardingPoint3.
  ///
  /// In en, this message translates to:
  /// **'Manual entries are separate from measured usage and are not counted in daily limit alerts.'**
  String get onboardingPoint3;

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get onboardingFinish;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguageSection.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguageSection;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageSystemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Follow your device language'**
  String get settingsLanguageSystemSubtitle;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsLanguageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get settingsLanguageArabic;

  /// No description provided for @settingsHelpEntry.
  ///
  /// In en, this message translates to:
  /// **'How NetScope Works'**
  String get settingsHelpEntry;

  /// No description provided for @settingsHelpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'How measurement, labels, record types, and alerts work'**
  String get settingsHelpSubtitle;

  /// No description provided for @settingsOnboardingReplay.
  ///
  /// In en, this message translates to:
  /// **'Show onboarding again'**
  String get settingsOnboardingReplay;

  /// No description provided for @settingsOnboardingReplaySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review the measurement and label basics on the Dashboard'**
  String get settingsOnboardingReplaySubtitle;

  /// No description provided for @helpTitle.
  ///
  /// In en, this message translates to:
  /// **'How NetScope Works'**
  String get helpTitle;

  /// No description provided for @helpIntro.
  ///
  /// In en, this message translates to:
  /// **'NetScope is a local traffic monitor for your Android device. Here is how its numbers and labels fit together.'**
  String get helpIntro;

  /// No description provided for @helpMeasurementTitle.
  ///
  /// In en, this message translates to:
  /// **'How usage is measured'**
  String get helpMeasurementTitle;

  /// No description provided for @helpMeasurementBody.
  ///
  /// In en, this message translates to:
  /// **'NetScope measures the traffic of the entire Wi-Fi interface on your device. It records total download and upload traffic, not bytes per saved network or per SSID. Saving or choosing a network label never connects your device to Wi-Fi.'**
  String get helpMeasurementBody;

  /// No description provided for @helpLabelsTitle.
  ///
  /// In en, this message translates to:
  /// **'What network labels do'**
  String get helpLabelsTitle;

  /// No description provided for @helpLabelsBody.
  ///
  /// In en, this message translates to:
  /// **'Saved network names only organize and classify your session history. Selecting a label on the Dashboard tells NetScope how to name the next session; it does not connect to Wi-Fi, switch networks, or isolate traffic.'**
  String get helpLabelsBody;

  /// No description provided for @helpRecordTypesTitle.
  ///
  /// In en, this message translates to:
  /// **'Measured, Recovered, and Manual records'**
  String get helpRecordTypesTitle;

  /// No description provided for @helpRecordTypesBody.
  ///
  /// In en, this message translates to:
  /// **'Measured records show usage recorded while monitoring was active. Recovered records show usage recovered after an unexpected interruption, subject to available evidence and system limitations, and stay Unassigned when the network cannot be verified. Manual entries are historical usage added manually by you and are never treated as measured sessions.'**
  String get helpRecordTypesBody;

  /// No description provided for @helpUnassignedTitle.
  ///
  /// In en, this message translates to:
  /// **'Unassigned sessions'**
  String get helpUnassignedTitle;

  /// No description provided for @helpUnassignedBody.
  ///
  /// In en, this message translates to:
  /// **'Unassigned sessions are real records that do not yet have a network label. You can select Unassigned sessions in History and reassign them to a saved network later; only the label changes, while the measured bytes and timestamps stay the same.'**
  String get helpUnassignedBody;

  /// No description provided for @helpAlertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily usage alerts'**
  String get helpAlertsTitle;

  /// No description provided for @helpAlertsBody.
  ///
  /// In en, this message translates to:
  /// **'A daily limit counts Measured + Recovered usage for the current Africa/Cairo reporting day. Manual entries are excluded from daily limit alerts. Alerts are evaluated at 50%, 80%, and 100% of your limit (or the thresholds you choose), and each threshold notifies at most once per reporting day.'**
  String get helpAlertsBody;

  /// No description provided for @helpAlertsBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Alert evaluation and background limits'**
  String get helpAlertsBackgroundTitle;

  /// No description provided for @helpAlertsBackgroundBody.
  ///
  /// In en, this message translates to:
  /// **'Daily usage alerts are evaluated while NetScope is running and when monitoring updates. Android may delay or stop background work, so alerts are not guaranteed to arrive at the exact moment a limit is crossed or while the app is fully closed.'**
  String get helpAlertsBackgroundBody;

  /// No description provided for @helpMonitoringTitle.
  ///
  /// In en, this message translates to:
  /// **'Starting and stopping monitoring'**
  String get helpMonitoringTitle;

  /// No description provided for @helpMonitoringBody.
  ///
  /// In en, this message translates to:
  /// **'Monitoring starts on the Dashboard when Wi-Fi is connected. It continues in the background after you leave the app and can be stopped from the Dashboard or the ongoing notification. Only one network can label the active session at a time; changing the network while monitoring splits the session so earlier traffic keeps its previous label.'**
  String get helpMonitoringBody;

  /// No description provided for @helpManualTitle.
  ///
  /// In en, this message translates to:
  /// **'Adding historical usage'**
  String get helpManualTitle;

  /// No description provided for @helpManualBody.
  ///
  /// In en, this message translates to:
  /// **'Use Add Usage in History to record usage from before monitoring started. Manual entries can include a date, optional start and end times, download and upload amounts, a network label, and notes. They are separate from measured records and never count toward daily limit alerts.'**
  String get helpManualBody;

  /// No description provided for @helpOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Reading Usage Overview and Analysis'**
  String get helpOverviewTitle;

  /// No description provided for @helpOverviewBody.
  ///
  /// In en, this message translates to:
  /// **'Usage Overview on the Dashboard summarizes completed records for the selected period and excludes the live session. Usage Analysis in History aggregates completed records by period and network, shows a source breakdown when Recovered or Manual data exists, and rotates active monitoring sessions at midnight (Africa/Cairo) so daily totals stay accurate. Only completed records appear in charts.'**
  String get helpOverviewBody;

  /// No description provided for @helpPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Permissions & Local Privacy'**
  String get helpPrivacyTitle;

  /// No description provided for @helpPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'NetScope operates offline and stores all usage records, labels, notes, and settings locally on your device. Android Auto Backup is disabled. Device-to-device transfer behavior may vary depending on Android version and device manufacturer. Location permission is requested only so Android can expose the current Wi-Fi network name (SSID); geographic coordinates are never collected or stored, and monitoring works without it. Clearing app storage or uninstalling deletes all local data.'**
  String get helpPrivacyBody;

  /// No description provided for @dashboardAlertsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Daily Usage Alerts'**
  String get dashboardAlertsTooltip;

  /// No description provided for @dashboardNetworkSavedAssigned.
  ///
  /// In en, this message translates to:
  /// **'Network \"{name}\" saved and assigned.'**
  String dashboardNetworkSavedAssigned(String name);

  /// No description provided for @dashboardNetworkSaved.
  ///
  /// In en, this message translates to:
  /// **'Network \"{name}\" saved.'**
  String dashboardNetworkSaved(String name);

  /// No description provided for @dashboardNetworkChanged.
  ///
  /// In en, this message translates to:
  /// **'Session network changed to {name}.'**
  String dashboardNetworkChanged(String name);

  /// No description provided for @dashboardMeasureNote.
  ///
  /// In en, this message translates to:
  /// **'Traffic is measured for the entire Wi-Fi interface — not per SSID. Saved networks only organize and classify sessions; they do not isolate usage.'**
  String get dashboardMeasureNote;

  /// No description provided for @currentSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'Current Session'**
  String get currentSessionTitle;

  /// No description provided for @statusIdle.
  ///
  /// In en, this message translates to:
  /// **'Idle'**
  String get statusIdle;

  /// No description provided for @statusMonitoring.
  ///
  /// In en, this message translates to:
  /// **'Monitoring'**
  String get statusMonitoring;

  /// No description provided for @statusConnectionLost.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get statusConnectionLost;

  /// No description provided for @statusError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get statusError;

  /// No description provided for @wifiNotConnected.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi: Not connected'**
  String get wifiNotConnected;

  /// No description provided for @wifiConnected.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi: Connected'**
  String get wifiConnected;

  /// No description provided for @sessionNetworkNone.
  ///
  /// In en, this message translates to:
  /// **'Session network: —'**
  String get sessionNetworkNone;

  /// No description provided for @sessionNetworkUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Session network: Unassigned'**
  String get sessionNetworkUnassigned;

  /// No description provided for @sessionNetworkNamed.
  ///
  /// In en, this message translates to:
  /// **'Session network: {name}'**
  String sessionNetworkNamed(String name);

  /// No description provided for @connectionLostNotice.
  ///
  /// In en, this message translates to:
  /// **'Connection lost — measurement stopped'**
  String get connectionLostNotice;

  /// No description provided for @measurementUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Traffic measurement unavailable on this device or Android version'**
  String get measurementUnavailable;

  /// No description provided for @ssidLine.
  ///
  /// In en, this message translates to:
  /// **'SSID: \"{ssid}\"'**
  String ssidLine(String ssid);

  /// No description provided for @unavailableValue.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get unavailableValue;

  /// No description provided for @totalTraffic.
  ///
  /// In en, this message translates to:
  /// **'Total Traffic'**
  String get totalTraffic;

  /// No description provided for @lastMeasured.
  ///
  /// In en, this message translates to:
  /// **'Last measured'**
  String get lastMeasured;

  /// No description provided for @metricDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get metricDownload;

  /// No description provided for @metricUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get metricUpload;

  /// No description provided for @metricDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get metricDuration;

  /// No description provided for @startMonitoring.
  ///
  /// In en, this message translates to:
  /// **'Start Monitoring'**
  String get startMonitoring;

  /// No description provided for @starting.
  ///
  /// In en, this message translates to:
  /// **'Starting...'**
  String get starting;

  /// No description provided for @connectToWifiToStart.
  ///
  /// In en, this message translates to:
  /// **'Connect to Wi-Fi to start monitoring'**
  String get connectToWifiToStart;

  /// No description provided for @stopMonitoring.
  ///
  /// In en, this message translates to:
  /// **'Stop Monitoring'**
  String get stopMonitoring;

  /// No description provided for @stopping.
  ///
  /// In en, this message translates to:
  /// **'Stopping...'**
  String get stopping;

  /// No description provided for @monitoringBackgroundNote.
  ///
  /// In en, this message translates to:
  /// **'Monitoring continues in the background — you can close the app.'**
  String get monitoringBackgroundNote;

  /// No description provided for @monitoringCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Monitoring'**
  String get monitoringCardTitle;

  /// No description provided for @monitoringNotMonitoring.
  ///
  /// In en, this message translates to:
  /// **'Not monitoring'**
  String get monitoringNotMonitoring;

  /// No description provided for @monitoringConnectionLostBadge.
  ///
  /// In en, this message translates to:
  /// **'Connection Lost'**
  String get monitoringConnectionLostBadge;

  /// No description provided for @wifiConnectedWithSsid.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi: Connected — \"{ssid}\"'**
  String wifiConnectedWithSsid(String ssid);

  /// No description provided for @wifiConnectedNoSsid.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi: Connected — Network name unavailable'**
  String get wifiConnectedNoSsid;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @monitoringBackgroundNoteMenu.
  ///
  /// In en, this message translates to:
  /// **'Monitoring continues in the background — you can close the app. Stop it from the notification or the menu.'**
  String get monitoringBackgroundNoteMenu;

  /// No description provided for @alertCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Usage Alert'**
  String get alertCardTitle;

  /// No description provided for @alertLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get alertLoading;

  /// No description provided for @alertLoadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Loading daily usage...'**
  String get alertLoadingSubtitle;

  /// No description provided for @alertUnavailableSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Usage unavailable — cannot read confirmed data'**
  String get alertUnavailableSubtitle;

  /// No description provided for @alertNoLimit.
  ///
  /// In en, this message translates to:
  /// **'No limit'**
  String get alertNoLimit;

  /// No description provided for @alertNoLimitSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{used} used today • No limit set'**
  String alertNoLimitSubtitle(String used);

  /// No description provided for @alertSubtitleRemaining.
  ///
  /// In en, this message translates to:
  /// **'{used} / {limit} • {remaining} remaining'**
  String alertSubtitleRemaining(String used, String limit, String remaining);

  /// No description provided for @alertSubtitleLimitReached.
  ///
  /// In en, this message translates to:
  /// **'{used} / {limit} • Limit reached'**
  String alertSubtitleLimitReached(String used, String limit);

  /// No description provided for @alertDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get alertDisabled;

  /// No description provided for @alertApproaching.
  ///
  /// In en, this message translates to:
  /// **'Approaching'**
  String get alertApproaching;

  /// No description provided for @alertLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Limit reached'**
  String get alertLimitReached;

  /// No description provided for @alertsTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Usage Alerts'**
  String get alertsTitle;

  /// No description provided for @alertsValidationInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid numeric limit in GB.'**
  String get alertsValidationInvalidNumber;

  /// No description provided for @alertsValidationLimitRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a positive daily limit in GB to enable alerts.'**
  String get alertsValidationLimitRequired;

  /// No description provided for @alertsValidationSelectThreshold.
  ///
  /// In en, this message translates to:
  /// **'Select at least one alert threshold.'**
  String get alertsValidationSelectThreshold;

  /// No description provided for @alertsSaved.
  ///
  /// In en, this message translates to:
  /// **'Daily usage alert settings saved.'**
  String get alertsSaved;

  /// No description provided for @alertsEnableTitle.
  ///
  /// In en, this message translates to:
  /// **'Enable Daily Alerts'**
  String get alertsEnableTitle;

  /// No description provided for @alertsEnableSubtitle.
  ///
  /// In en, this message translates to:
  /// **'One global limit across all networks (Africa/Cairo day)'**
  String get alertsEnableSubtitle;

  /// No description provided for @alertsLimitLabel.
  ///
  /// In en, this message translates to:
  /// **'Daily limit (GB)'**
  String get alertsLimitLabel;

  /// No description provided for @alertsLimitHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. 2 or 1.5'**
  String get alertsLimitHint;

  /// No description provided for @alertsThresholdsTitle.
  ///
  /// In en, this message translates to:
  /// **'Alert thresholds'**
  String get alertsThresholdsTitle;

  /// No description provided for @alertsCountsNote.
  ///
  /// In en, this message translates to:
  /// **'Counts Measured + Recovered usage only. Manual entries are excluded.'**
  String get alertsCountsNote;

  /// No description provided for @alertsSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get alertsSaving;

  /// No description provided for @alertsSaveSettings.
  ///
  /// In en, this message translates to:
  /// **'Save Settings'**
  String get alertsSaveSettings;

  /// No description provided for @alertsSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Usage Summary'**
  String get alertsSummaryTitle;

  /// No description provided for @alertsUsageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Usage unavailable'**
  String get alertsUsageUnavailable;

  /// No description provided for @alertsUnableReadUsage.
  ///
  /// In en, this message translates to:
  /// **'Unable to read confirmed usage right now.'**
  String get alertsUnableReadUsage;

  /// No description provided for @alertsNoLimitConfigured.
  ///
  /// In en, this message translates to:
  /// **'No daily limit configured yet.'**
  String get alertsNoLimitConfigured;

  /// No description provided for @alertsLimitReachedSummary.
  ///
  /// In en, this message translates to:
  /// **'Limit reached ({percent}%) • {remaining} remaining'**
  String alertsLimitReachedSummary(String percent, String remaining);

  /// No description provided for @alertsUsedSummary.
  ///
  /// In en, this message translates to:
  /// **'{percent}% used • {remaining} remaining'**
  String alertsUsedSummary(String percent, String remaining);

  /// No description provided for @alertsIncludesRecovered.
  ///
  /// In en, this message translates to:
  /// **'Includes {measured} measured and {recovered} recovered.'**
  String alertsIncludesRecovered(String measured, String recovered);

  /// No description provided for @alertsNotificationsEnabledTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications enabled'**
  String get alertsNotificationsEnabledTitle;

  /// No description provided for @alertsNotificationsEnabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Alerts are checked while NetScope runs or updates; background delivery is subject to Android limits.'**
  String get alertsNotificationsEnabledSubtitle;

  /// No description provided for @alertsPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Notification permission is denied. Enable it in Android settings to receive alerts.'**
  String get alertsPermissionDenied;

  /// No description provided for @alertsAppNotificationsOff.
  ///
  /// In en, this message translates to:
  /// **'App notifications are turned off in Android system settings.'**
  String get alertsAppNotificationsOff;

  /// No description provided for @alertsChannelDisabled.
  ///
  /// In en, this message translates to:
  /// **'The Daily Usage Alerts channel is disabled in Android system settings.'**
  String get alertsChannelDisabled;

  /// No description provided for @alertsPermissionUnknown.
  ///
  /// In en, this message translates to:
  /// **'Notification permission status could not be verified on this platform.'**
  String get alertsPermissionUnknown;

  /// No description provided for @alertsNotificationsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Notifications disabled'**
  String get alertsNotificationsDisabled;

  /// No description provided for @alertsOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Notification Settings'**
  String get alertsOpenSettings;

  /// No description provided for @alertsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load alert settings. Please try again.'**
  String get alertsLoadFailed;

  /// No description provided for @alertsSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save alert settings. Please try again.'**
  String get alertsSaveFailed;

  /// No description provided for @overviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage Overview'**
  String get overviewTitle;

  /// No description provided for @overviewCompletedOnly.
  ///
  /// In en, this message translates to:
  /// **'Completed sessions only • excludes live session'**
  String get overviewCompletedOnly;

  /// No description provided for @overviewNoSessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'No completed sessions in this period'**
  String get overviewNoSessionsTitle;

  /// No description provided for @overviewNoSessionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sessions appear here after monitoring stops or Wi-Fi rotates.'**
  String get overviewNoSessionsSubtitle;

  /// No description provided for @metricTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get metricTotal;

  /// No description provided for @overviewAllSessionsNetworks.
  ///
  /// In en, this message translates to:
  /// **'All sessions · all networks'**
  String get overviewAllSessionsNetworks;

  /// No description provided for @usageOverviewLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to load usage data. Please try again.'**
  String get usageOverviewLoadFailed;

  /// No description provided for @dateToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get dateToday;

  /// No description provided for @dateYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get dateYesterday;

  /// No description provided for @dateThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This Week'**
  String get dateThisWeek;

  /// No description provided for @dateLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 Days'**
  String get dateLast7Days;

  /// No description provided for @dateLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 Days'**
  String get dateLast30Days;

  /// No description provided for @dateThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This Month'**
  String get dateThisMonth;

  /// No description provided for @dateAllTime.
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get dateAllTime;

  /// No description provided for @dateCustomRange.
  ///
  /// In en, this message translates to:
  /// **'Custom Range'**
  String get dateCustomRange;

  /// No description provided for @filterNetworkLabel.
  ///
  /// In en, this message translates to:
  /// **'Network:'**
  String get filterNetworkLabel;

  /// No description provided for @filterPeriodLabel.
  ///
  /// In en, this message translates to:
  /// **'Period:'**
  String get filterPeriodLabel;

  /// No description provided for @filterAllNetworks.
  ///
  /// In en, this message translates to:
  /// **'All Networks'**
  String get filterAllNetworks;

  /// No description provided for @deletedNetwork.
  ///
  /// In en, this message translates to:
  /// **'Deleted network'**
  String get deletedNetwork;

  /// No description provided for @analysisNoMatchFilters.
  ///
  /// In en, this message translates to:
  /// **'No usage matches these filters'**
  String get analysisNoMatchFilters;

  /// No description provided for @analysisNoUsageYet.
  ///
  /// In en, this message translates to:
  /// **'No usage recorded yet'**
  String get analysisNoUsageYet;

  /// No description provided for @analysisNoMatchDetail.
  ///
  /// In en, this message translates to:
  /// **'No completed sessions match \"{network}\" in {period}.'**
  String analysisNoMatchDetail(String network, String period);

  /// No description provided for @analysisEmptyDetail.
  ///
  /// In en, this message translates to:
  /// **'Completed sessions will appear here as daily traffic analysis.'**
  String get analysisEmptyDetail;

  /// No description provided for @resetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset Filters'**
  String get resetFilters;

  /// No description provided for @analysisTitle.
  ///
  /// In en, this message translates to:
  /// **'Usage Analysis'**
  String get analysisTitle;

  /// No description provided for @totalUsage.
  ///
  /// In en, this message translates to:
  /// **'Total Usage'**
  String get totalUsage;

  /// No description provided for @completedSessions.
  ///
  /// In en, this message translates to:
  /// **'Completed Sessions'**
  String get completedSessions;

  /// No description provided for @breakdownBySource.
  ///
  /// In en, this message translates to:
  /// **'Breakdown by source'**
  String get breakdownBySource;

  /// No description provided for @measured.
  ///
  /// In en, this message translates to:
  /// **'Measured'**
  String get measured;

  /// No description provided for @recovered.
  ///
  /// In en, this message translates to:
  /// **'Recovered'**
  String get recovered;

  /// No description provided for @manual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get manual;

  /// No description provided for @analysisFootnote.
  ///
  /// In en, this message translates to:
  /// **'Includes completed sessions only. Sessions are automatically rotated at midnight (Africa/Cairo) to keep daily totals accurate.'**
  String get analysisFootnote;

  /// No description provided for @usageAnalysisDateError.
  ///
  /// In en, this message translates to:
  /// **'The start date must be before the end date.'**
  String get usageAnalysisDateError;

  /// No description provided for @usageAnalysisLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load usage analysis.'**
  String get usageAnalysisLoadFailed;

  /// No description provided for @noUsageDataPeriod.
  ///
  /// In en, this message translates to:
  /// **'No usage data for this period'**
  String get noUsageDataPeriod;

  /// No description provided for @manualEntryEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Manual Entry'**
  String get manualEntryEditTitle;

  /// No description provided for @manualEntryAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Manual Usage'**
  String get manualEntryAddTitle;

  /// No description provided for @manualEntrySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Record historical usage from before monitoring started.'**
  String get manualEntrySubtitle;

  /// No description provided for @fieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get fieldDate;

  /// No description provided for @fieldTimeRangeOptional.
  ///
  /// In en, this message translates to:
  /// **'Time Range (optional)'**
  String get fieldTimeRangeOptional;

  /// No description provided for @timeStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get timeStart;

  /// No description provided for @timeEnd.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get timeEnd;

  /// No description provided for @manualEntryProvideBothTimesHelp.
  ///
  /// In en, this message translates to:
  /// **'Provide both times or leave both empty.'**
  String get manualEntryProvideBothTimesHelp;

  /// No description provided for @fieldDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get fieldDownload;

  /// No description provided for @fieldUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get fieldUpload;

  /// No description provided for @fieldNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get fieldNetwork;

  /// No description provided for @fieldNotesOptional.
  ///
  /// In en, this message translates to:
  /// **'Notes (optional)'**
  String get fieldNotesOptional;

  /// No description provided for @manualEntryNotesHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. \"Morning usage before install\"'**
  String get manualEntryNotesHint;

  /// No description provided for @manualEntrySaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get manualEntrySaveChanges;

  /// No description provided for @manualEntrySaveEntry.
  ///
  /// In en, this message translates to:
  /// **'Save Entry'**
  String get manualEntrySaveEntry;

  /// No description provided for @manualEntryErrorBothTimes.
  ///
  /// In en, this message translates to:
  /// **'Provide both start and end times, or leave both empty.'**
  String get manualEntryErrorBothTimes;

  /// No description provided for @manualEntryErrorEndAfterStart.
  ///
  /// In en, this message translates to:
  /// **'End time must be after start time.'**
  String get manualEntryErrorEndAfterStart;

  /// No description provided for @manualEntryErrorAtLeastOne.
  ///
  /// In en, this message translates to:
  /// **'At least one of download or upload must be non-zero.'**
  String get manualEntryErrorAtLeastOne;

  /// No description provided for @manualEntryErrorInvalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid non-negative number'**
  String get manualEntryErrorInvalidNumber;

  /// No description provided for @manualEntryErrorSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save entry. Please try again.'**
  String get manualEntryErrorSaveFailed;

  /// No description provided for @datePickerUsageDateHelp.
  ///
  /// In en, this message translates to:
  /// **'Select usage date'**
  String get datePickerUsageDateHelp;

  /// No description provided for @timePickerStartHelp.
  ///
  /// In en, this message translates to:
  /// **'Start time'**
  String get timePickerStartHelp;

  /// No description provided for @timePickerEndHelp.
  ///
  /// In en, this message translates to:
  /// **'End time'**
  String get timePickerEndHelp;

  /// No description provided for @manualEntrySaved.
  ///
  /// In en, this message translates to:
  /// **'Manual entry saved.'**
  String get manualEntrySaved;

  /// No description provided for @sessionNumber.
  ///
  /// In en, this message translates to:
  /// **'Session #{id}'**
  String sessionNumber(String id);

  /// No description provided for @recoveredNotice.
  ///
  /// In en, this message translates to:
  /// **'Recovered across an unexpected monitoring interruption. Kept Unassigned because the exact network during the gap cannot be verified.'**
  String get recoveredNotice;

  /// No description provided for @bytesValue.
  ///
  /// In en, this message translates to:
  /// **'{bytes} bytes'**
  String bytesValue(String bytes);

  /// No description provided for @started.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get started;

  /// No description provided for @ended.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get ended;

  /// No description provided for @timeRange.
  ///
  /// In en, this message translates to:
  /// **'Time range'**
  String get timeRange;

  /// No description provided for @deleteEntryTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Entry'**
  String get deleteEntryTitle;

  /// No description provided for @deleteEntryBody.
  ///
  /// In en, this message translates to:
  /// **'This will permanently delete this manual usage entry. This cannot be undone.'**
  String get deleteEntryBody;

  /// No description provided for @entryDeleted.
  ///
  /// In en, this message translates to:
  /// **'Entry deleted.'**
  String get entryDeleted;

  /// No description provided for @deleteEntryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete entry. Please try again.'**
  String get deleteEntryFailed;

  /// No description provided for @downPrefix.
  ///
  /// In en, this message translates to:
  /// **'Down: {value}'**
  String downPrefix(String value);

  /// No description provided for @upPrefix.
  ///
  /// In en, this message translates to:
  /// **'Up: {value}'**
  String upPrefix(String value);

  /// No description provided for @reassignTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Reassign 1 session} other{Reassign {count} sessions}}'**
  String reassignTitle(int count);

  /// No description provided for @reassignSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Only the network label changes. Download, upload, total usage and timestamps stay exactly as measured.'**
  String get reassignSubtitle;

  /// No description provided for @reassignCreateNetwork.
  ///
  /// In en, this message translates to:
  /// **'Create a network'**
  String get reassignCreateNetwork;

  /// No description provided for @reassignNewNetwork.
  ///
  /// In en, this message translates to:
  /// **'New network…'**
  String get reassignNewNetwork;

  /// No description provided for @reassignNetworkNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Network name'**
  String get reassignNetworkNameLabel;

  /// No description provided for @reassignNetworkNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Hostel WiFi'**
  String get reassignNetworkNameHint;

  /// No description provided for @reassignApplying.
  ///
  /// In en, this message translates to:
  /// **'Applying…'**
  String get reassignApplying;

  /// No description provided for @reassignConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm reassignment'**
  String get reassignConfirm;

  /// No description provided for @reassignErrorNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the new network.'**
  String get reassignErrorNameRequired;

  /// No description provided for @reassignErrorSelectSaved.
  ///
  /// In en, this message translates to:
  /// **'Select a saved network.'**
  String get reassignErrorSelectSaved;

  /// No description provided for @reassignErrorDuplicate.
  ///
  /// In en, this message translates to:
  /// **'A network with this name already exists.'**
  String get reassignErrorDuplicate;

  /// No description provided for @classificationChangesTitle.
  ///
  /// In en, this message translates to:
  /// **'Classification changes'**
  String get classificationChangesTitle;

  /// No description provided for @classificationChangesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Local record of reassignments. It never leaves this device.'**
  String get classificationChangesSubtitle;

  /// No description provided for @classificationChangesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load the change history.'**
  String get classificationChangesLoadError;

  /// No description provided for @classificationChangesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No classification changes yet.'**
  String get classificationChangesEmpty;

  /// No description provided for @classificationChangesEntry.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}} → {network}'**
  String classificationChangesEntry(int count, String network);

  /// No description provided for @undone.
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get undone;

  /// No description provided for @confirmNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Change session network?'**
  String get confirmNetworkTitle;

  /// No description provided for @confirmNetworkCurrent.
  ///
  /// In en, this message translates to:
  /// **'Traffic measured so far stays recorded as “{currentLabel}”.'**
  String confirmNetworkCurrent(String currentLabel);

  /// No description provided for @confirmNetworkNext.
  ///
  /// In en, this message translates to:
  /// **'New traffic is recorded as “{nextLabel}”. Monitoring keeps running.'**
  String confirmNetworkNext(String nextLabel);

  /// No description provided for @confirmNetworkNote.
  ///
  /// In en, this message translates to:
  /// **'Only one network can be active at a time, so history gets a separate entry for each part.'**
  String get confirmNetworkNote;

  /// No description provided for @change.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get change;

  /// No description provided for @addNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Wi-Fi Network'**
  String get addNetworkTitle;

  /// No description provided for @addNetworkDescription.
  ///
  /// In en, this message translates to:
  /// **'Enter a name to identify this network profile (e.g. Dorm WiFi, Library).'**
  String get addNetworkDescription;

  /// No description provided for @addNetworkNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Network Name'**
  String get addNetworkNameLabel;

  /// No description provided for @addNetworkNameHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Dorm WiFi'**
  String get addNetworkNameHint;

  /// No description provided for @addNetworkSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the network. Please try again.'**
  String get addNetworkSaveFailed;

  /// No description provided for @chooseNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Network'**
  String get chooseNetworkTitle;

  /// No description provided for @chooseNetworkSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Assign the current Wi-Fi connection to a profile.'**
  String get chooseNetworkSubtitle;

  /// No description provided for @chooseNetworkEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved networks yet.'**
  String get chooseNetworkEmptyTitle;

  /// No description provided for @chooseNetworkEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a network profile on the Dashboard to classify sessions.'**
  String get chooseNetworkEmptySubtitle;

  /// No description provided for @keepUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Keep Unassigned'**
  String get keepUnassigned;

  /// No description provided for @nextSessionNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Network for next session'**
  String get nextSessionNetworkTitle;

  /// No description provided for @addNetwork.
  ///
  /// In en, this message translates to:
  /// **'Add Network'**
  String get addNetwork;

  /// No description provided for @noSavedNetworksUnassigned.
  ///
  /// In en, this message translates to:
  /// **'No saved networks. Sessions will start as Unassigned.'**
  String get noSavedNetworksUnassigned;

  /// No description provided for @labelsNote.
  ///
  /// In en, this message translates to:
  /// **'Labels sessions for reporting. Does not connect device to Wi-Fi.'**
  String get labelsNote;

  /// No description provided for @sessionNetworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Session Network'**
  String get sessionNetworkTitle;

  /// No description provided for @noSavedNetworksYet.
  ///
  /// In en, this message translates to:
  /// **'No saved networks yet'**
  String get noSavedNetworksYet;

  /// No description provided for @saveNetworkToClassify.
  ///
  /// In en, this message translates to:
  /// **'Save a network name (e.g. Dorm WiFi) to classify sessions.'**
  String get saveNetworkToClassify;

  /// No description provided for @savedNetworkDetected.
  ///
  /// In en, this message translates to:
  /// **'Saved network detected'**
  String get savedNetworkDetected;

  /// No description provided for @newNetworkDetected.
  ///
  /// In en, this message translates to:
  /// **'New network detected'**
  String get newNetworkDetected;

  /// No description provided for @savedNetworkDetectedBody.
  ///
  /// In en, this message translates to:
  /// **'“{ssid}” matches your saved profile “{name}”. Use it for this session? Traffic measured so far stays Unassigned.'**
  String savedNetworkDetectedBody(String ssid, String name);

  /// No description provided for @newNetworkDetectedBody.
  ///
  /// In en, this message translates to:
  /// **'“{ssid}” is not saved yet. Add it and use it for this session? Traffic measured so far stays Unassigned.'**
  String newNetworkDetectedBody(String ssid);

  /// No description provided for @useNamedNetwork.
  ///
  /// In en, this message translates to:
  /// **'Use “{name}”'**
  String useNamedNetwork(String name);

  /// No description provided for @addAndUse.
  ///
  /// In en, this message translates to:
  /// **'Add & use'**
  String get addAndUse;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'Session History'**
  String get historyTitle;

  /// No description provided for @tabSessions.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get tabSessions;

  /// No description provided for @tabUsageAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Usage Analysis'**
  String get tabUsageAnalysis;

  /// No description provided for @reassignedSnackbar.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Reassigned 1 session to {network}.} other{Reassigned {count} sessions to {network}.}}'**
  String reassignedSnackbar(int count, String network);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @reassignmentUndone.
  ///
  /// In en, this message translates to:
  /// **'Reassignment undone.'**
  String get reassignmentUndone;

  /// No description provided for @undoFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not undo the change. Please try again.'**
  String get undoFailed;

  /// No description provided for @selectedUnassignedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unassigned selected'**
  String selectedUnassignedCount(int count);

  /// No description provided for @reassign.
  ///
  /// In en, this message translates to:
  /// **'Reassign'**
  String get reassign;

  /// No description provided for @noSessionsMatch.
  ///
  /// In en, this message translates to:
  /// **'No sessions match your filters'**
  String get noSessionsMatch;

  /// No description provided for @noSessionsMatchHint.
  ///
  /// In en, this message translates to:
  /// **'Try choosing a different network or date range.'**
  String get noSessionsMatchHint;

  /// No description provided for @noSessionsRecorded.
  ///
  /// In en, this message translates to:
  /// **'No sessions recorded yet'**
  String get noSessionsRecorded;

  /// No description provided for @noSessionsRecordedHint.
  ///
  /// In en, this message translates to:
  /// **'Start and stop a session on the Dashboard to see your traffic history here.'**
  String get noSessionsRecordedHint;

  /// No description provided for @addUsage.
  ///
  /// In en, this message translates to:
  /// **'Add Usage'**
  String get addUsage;

  /// No description provided for @addManualUsageTooltip.
  ///
  /// In en, this message translates to:
  /// **'Add manual historical usage entry'**
  String get addManualUsageTooltip;

  /// No description provided for @alertTitleUsage.
  ///
  /// In en, this message translates to:
  /// **'Daily data usage alert ({threshold}%)'**
  String alertTitleUsage(int threshold);

  /// No description provided for @alertTitleLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Daily data limit reached ({threshold}%)'**
  String alertTitleLimitReached(int threshold);

  /// No description provided for @alertBodyUsage.
  ///
  /// In en, this message translates to:
  /// **'Used {used} of {limit} today (Africa/Cairo). Manual entries excluded.'**
  String alertBodyUsage(String used, String limit);

  /// No description provided for @errorNetworkNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Network name cannot be empty.'**
  String get errorNetworkNameEmpty;

  /// No description provided for @errorNetworkDuplicate.
  ///
  /// In en, this message translates to:
  /// **'A network named \"{name}\" already exists.'**
  String errorNetworkDuplicate(String name);

  /// No description provided for @errorSessionEndBeforeStart.
  ///
  /// In en, this message translates to:
  /// **'Session end time cannot be before start time.'**
  String get errorSessionEndBeforeStart;

  /// No description provided for @errorSessionNegativeDuration.
  ///
  /// In en, this message translates to:
  /// **'Session duration cannot be negative.'**
  String get errorSessionNegativeDuration;

  /// No description provided for @errorSessionNegativeDownload.
  ///
  /// In en, this message translates to:
  /// **'Session download size cannot be negative.'**
  String get errorSessionNegativeDownload;

  /// No description provided for @errorSessionNegativeUpload.
  ///
  /// In en, this message translates to:
  /// **'Session upload size cannot be negative.'**
  String get errorSessionNegativeUpload;

  /// No description provided for @errorSessionNegativeTotal.
  ///
  /// In en, this message translates to:
  /// **'Session total size cannot be negative.'**
  String get errorSessionNegativeTotal;

  /// No description provided for @errorSessionRetrieveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to retrieve the saved session.'**
  String get errorSessionRetrieveFailed;

  /// No description provided for @errorManualNegativeBytes.
  ///
  /// In en, this message translates to:
  /// **'Download and upload bytes cannot be negative.'**
  String get errorManualNegativeBytes;

  /// No description provided for @errorManualBothZero.
  ///
  /// In en, this message translates to:
  /// **'At least one of download or upload must be greater than zero.'**
  String get errorManualBothZero;

  /// No description provided for @errorManualTimesBothOrNeither.
  ///
  /// In en, this message translates to:
  /// **'Start time and end time must both be provided or both omitted.'**
  String get errorManualTimesBothOrNeither;

  /// No description provided for @errorManualEndAfterStart.
  ///
  /// In en, this message translates to:
  /// **'End time must be after start time.'**
  String get errorManualEndAfterStart;

  /// No description provided for @errorManualNotFound.
  ///
  /// In en, this message translates to:
  /// **'Session not found.'**
  String get errorManualNotFound;

  /// No description provided for @errorManualOnlyEdit.
  ///
  /// In en, this message translates to:
  /// **'Only manual records can be edited.'**
  String get errorManualOnlyEdit;

  /// No description provided for @errorManualOnlyDelete.
  ///
  /// In en, this message translates to:
  /// **'Only manual records can be deleted.'**
  String get errorManualOnlyDelete;

  /// No description provided for @errorManualCreateRetrieveFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to retrieve newly created manual session.'**
  String get errorManualCreateRetrieveFailed;

  /// No description provided for @errorManualUpdateFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to update manual session.'**
  String get errorManualUpdateFailed;

  /// No description provided for @errorAlertsLimitFinite.
  ///
  /// In en, this message translates to:
  /// **'Daily limit must be a finite number.'**
  String get errorAlertsLimitFinite;

  /// No description provided for @errorAlertsLimitPositive.
  ///
  /// In en, this message translates to:
  /// **'Daily limit must be greater than zero.'**
  String get errorAlertsLimitPositive;

  /// No description provided for @errorAlertsLimitMax.
  ///
  /// In en, this message translates to:
  /// **'Daily limit exceeds the maximum supported value.'**
  String get errorAlertsLimitMax;

  /// No description provided for @errorAlertsLimitAtLeastOneByte.
  ///
  /// In en, this message translates to:
  /// **'Daily limit must be at least 1 byte.'**
  String get errorAlertsLimitAtLeastOneByte;

  /// No description provided for @errorAlertsThresholdRange.
  ///
  /// In en, this message translates to:
  /// **'Alert threshold must be between 1% and 100%.'**
  String get errorAlertsThresholdRange;

  /// No description provided for @errorAlertsThresholdDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate alert threshold: {percent}%.'**
  String errorAlertsThresholdDuplicate(String percent);

  /// No description provided for @errorAlertsEnableWithoutLimit.
  ///
  /// In en, this message translates to:
  /// **'Cannot enable daily usage alerts without a positive daily limit.'**
  String get errorAlertsEnableWithoutLimit;

  /// No description provided for @errorReassignSelectAtLeastOne.
  ///
  /// In en, this message translates to:
  /// **'Select at least one session.'**
  String get errorReassignSelectAtLeastOne;

  /// No description provided for @errorReassignNetworkMissing.
  ///
  /// In en, this message translates to:
  /// **'The selected network no longer exists.'**
  String get errorReassignNetworkMissing;

  /// No description provided for @errorReassignSessionsMissing.
  ///
  /// In en, this message translates to:
  /// **'Some selected sessions no longer exist. Reload and try again.'**
  String get errorReassignSessionsMissing;

  /// No description provided for @errorReassignOnlyUnassigned.
  ///
  /// In en, this message translates to:
  /// **'Only unassigned sessions can be reassigned.'**
  String get errorReassignOnlyUnassigned;

  /// No description provided for @errorReassignOpMissing.
  ///
  /// In en, this message translates to:
  /// **'This change no longer exists.'**
  String get errorReassignOpMissing;

  /// No description provided for @errorReassignAlreadyUndone.
  ///
  /// In en, this message translates to:
  /// **'This change was already undone.'**
  String get errorReassignAlreadyUndone;

  /// No description provided for @errorSessionsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to load sessions. Pull down to retry.'**
  String get errorSessionsLoadFailed;

  /// No description provided for @errorMonitoringStartFailed.
  ///
  /// In en, this message translates to:
  /// **'Monitoring service did not start.'**
  String get errorMonitoringStartFailed;

  /// No description provided for @errorMonitoringNoActiveSession.
  ///
  /// In en, this message translates to:
  /// **'Monitoring service did not report an active session.'**
  String get errorMonitoringNoActiveSession;

  /// No description provided for @errorMonitoringStopFailed.
  ///
  /// In en, this message translates to:
  /// **'Monitoring service did not stop.'**
  String get errorMonitoringStopFailed;

  /// No description provided for @errorMonitoringUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong while updating monitoring. Please try again.'**
  String get errorMonitoringUnexpected;

  /// No description provided for @errorMonitoringPlatform.
  ///
  /// In en, this message translates to:
  /// **'The monitoring service reported an error. Please try again.'**
  String get errorMonitoringPlatform;

  /// No description provided for @reassignFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reassign sessions. Please try again.'**
  String get reassignFailed;

  /// No description provided for @unitMb.
  ///
  /// In en, this message translates to:
  /// **'MB'**
  String get unitMb;

  /// No description provided for @unitGb.
  ///
  /// In en, this message translates to:
  /// **'GB'**
  String get unitGb;

  /// No description provided for @dateOnly.
  ///
  /// In en, this message translates to:
  /// **'Date only'**
  String get dateOnly;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @themeAppearance.
  ///
  /// In en, this message translates to:
  /// **'Theme appearance'**
  String get themeAppearance;

  /// No description provided for @themeSystemDefault.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get themeSystemDefault;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @historyTodayHeader.
  ///
  /// In en, this message translates to:
  /// **'Today — {date}'**
  String historyTodayHeader(String date);

  /// No description provided for @historyYesterdayHeader.
  ///
  /// In en, this message translates to:
  /// **'Yesterday — {date}'**
  String historyYesterdayHeader(String date);

  /// No description provided for @overviewRecordedNote.
  ///
  /// In en, this message translates to:
  /// **'Recorded usage (includes manual entries) • excludes live'**
  String get overviewRecordedNote;

  /// No description provided for @periodShortToday.
  ///
  /// In en, this message translates to:
  /// **'1D'**
  String get periodShortToday;

  /// No description provided for @periodShortYesterday.
  ///
  /// In en, this message translates to:
  /// **'YD'**
  String get periodShortYesterday;

  /// No description provided for @periodShortThisMonth.
  ///
  /// In en, this message translates to:
  /// **'MO'**
  String get periodShortThisMonth;

  /// No description provided for @periodMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More periods'**
  String get periodMoreOptions;

  /// No description provided for @analysisPeriodDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get analysisPeriodDaily;

  /// No description provided for @analysisPeriodWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get analysisPeriodWeekly;

  /// No description provided for @analysisPeriodMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get analysisPeriodMonthly;

  /// No description provided for @analysisCustomDateRange.
  ///
  /// In en, this message translates to:
  /// **'Custom date range'**
  String get analysisCustomDateRange;

  /// No description provided for @analysisTotalUsageForPeriod.
  ///
  /// In en, this message translates to:
  /// **'Total Usage • {period}'**
  String analysisTotalUsageForPeriod(String period);

  /// No description provided for @analysisCompletedLabel.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get analysisCompletedLabel;

  /// No description provided for @analysisCompletedSessionCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 session} other{{count} sessions}}'**
  String analysisCompletedSessionCount(int count);

  /// No description provided for @analysisMeasuredBadge.
  ///
  /// In en, this message translates to:
  /// **'Measured: {value}'**
  String analysisMeasuredBadge(String value);

  /// No description provided for @analysisRecoveredBadge.
  ///
  /// In en, this message translates to:
  /// **'Recovered: {value}'**
  String analysisRecoveredBadge(String value);

  /// No description provided for @analysisManualBadge.
  ///
  /// In en, this message translates to:
  /// **'Manual: {value}'**
  String analysisManualBadge(String value);

  /// No description provided for @analysisDailyUsage.
  ///
  /// In en, this message translates to:
  /// **'Daily Usage'**
  String get analysisDailyUsage;

  /// No description provided for @analysisLegendDown.
  ///
  /// In en, this message translates to:
  /// **'Down'**
  String get analysisLegendDown;

  /// No description provided for @analysisLegendUp.
  ///
  /// In en, this message translates to:
  /// **'Up'**
  String get analysisLegendUp;

  /// No description provided for @analysisLocalMidnightFootnote.
  ///
  /// In en, this message translates to:
  /// **'Includes completed sessions only. Sessions are automatically rotated at local midnight to keep daily totals accurate.'**
  String get analysisLocalMidnightFootnote;

  /// No description provided for @analysisNoDailyBreakdown.
  ///
  /// In en, this message translates to:
  /// **'No daily breakdown available for this period'**
  String get analysisNoDailyBreakdown;

  /// No description provided for @unitB.
  ///
  /// In en, this message translates to:
  /// **'B'**
  String get unitB;

  /// No description provided for @unitKb.
  ///
  /// In en, this message translates to:
  /// **'KB'**
  String get unitKb;

  /// No description provided for @chartUnitG.
  ///
  /// In en, this message translates to:
  /// **'G'**
  String get chartUnitG;

  /// No description provided for @chartUnitM.
  ///
  /// In en, this message translates to:
  /// **'M'**
  String get chartUnitM;

  /// No description provided for @chartUnitK.
  ///
  /// In en, this message translates to:
  /// **'K'**
  String get chartUnitK;

  /// No description provided for @chartUnitB.
  ///
  /// In en, this message translates to:
  /// **'B'**
  String get chartUnitB;

  /// No description provided for @currentReadyToMonitor.
  ///
  /// In en, this message translates to:
  /// **'Ready to monitor'**
  String get currentReadyToMonitor;

  /// No description provided for @currentOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get currentOffline;

  /// No description provided for @currentBackgroundActive.
  ///
  /// In en, this message translates to:
  /// **'Background active'**
  String get currentBackgroundActive;

  /// No description provided for @currentWaitingForWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi'**
  String get currentWaitingForWifi;

  /// No description provided for @currentActionRequired.
  ///
  /// In en, this message translates to:
  /// **'Action required'**
  String get currentActionRequired;

  /// No description provided for @sessionNetworkLabelTitle.
  ///
  /// In en, this message translates to:
  /// **'Session Network Label'**
  String get sessionNetworkLabelTitle;

  /// No description provided for @currentMeasureFootnote.
  ///
  /// In en, this message translates to:
  /// **'Traffic is measured for the entire Wi-Fi interface — saved networks organize sessions only.'**
  String get currentMeasureFootnote;

  /// No description provided for @alertFooterRemaining.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of daily limit • {remaining} left'**
  String alertFooterRemaining(String percent, String remaining);

  /// No description provided for @alertFooterLimitReached.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of daily limit • Limit reached'**
  String alertFooterLimitReached(String percent);

  /// No description provided for @configure.
  ///
  /// In en, this message translates to:
  /// **'Configure'**
  String get configure;

  /// No description provided for @alertsThresholdSubtitleNone.
  ///
  /// In en, this message translates to:
  /// **'Select at least one threshold below'**
  String get alertsThresholdSubtitleNone;

  /// No description provided for @alertsThresholdSubtitleSingle.
  ///
  /// In en, this message translates to:
  /// **'Local notification at {threshold}'**
  String alertsThresholdSubtitleSingle(String threshold);

  /// No description provided for @alertsThresholdSubtitleDouble.
  ///
  /// In en, this message translates to:
  /// **'Local notifications at {first} and {second}'**
  String alertsThresholdSubtitleDouble(String first, String second);

  /// No description provided for @alertsThresholdSubtitleMany.
  ///
  /// In en, this message translates to:
  /// **'Local notifications at {head}, and {last}'**
  String alertsThresholdSubtitleMany(String head, String last);

  /// No description provided for @alertsTodaysCountedUsage.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Counted Usage'**
  String get alertsTodaysCountedUsage;

  /// No description provided for @alertsRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get alertsRemaining;

  /// No description provided for @alertsThresholdOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get alertsThresholdOff;

  /// No description provided for @alertsThresholdHit.
  ///
  /// In en, this message translates to:
  /// **'Hit'**
  String get alertsThresholdHit;

  /// No description provided for @alertsThresholdNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get alertsThresholdNext;

  /// No description provided for @alertsThresholdLimitHit.
  ///
  /// In en, this message translates to:
  /// **'Limit hit'**
  String get alertsThresholdLimitHit;

  /// No description provided for @alertsThresholdSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get alertsThresholdSelected;

  /// No description provided for @alertsThresholdWithAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} • {status}'**
  String alertsThresholdWithAmount(String amount, String status);

  /// No description provided for @alertsThresholdSemantics.
  ///
  /// In en, this message translates to:
  /// **'{threshold}% alert threshold'**
  String alertsThresholdSemantics(String threshold);

  /// No description provided for @alertsGlobalDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'Global Daily Limit (GB)'**
  String get alertsGlobalDailyLimit;

  /// No description provided for @alertsLimitHintExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. 5.0'**
  String get alertsLimitHintExample;

  /// No description provided for @alertPermissionAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allowed'**
  String get alertPermissionAllowed;

  /// No description provided for @alertPermissionNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not Set'**
  String get alertPermissionNotSet;

  /// No description provided for @alertPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Denied'**
  String get alertPermissionDenied;

  /// No description provided for @alertPermissionBlocked.
  ///
  /// In en, this message translates to:
  /// **'Blocked'**
  String get alertPermissionBlocked;

  /// No description provided for @alertPermissionTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'Turned Off'**
  String get alertPermissionTurnedOff;

  /// No description provided for @alertPermissionChannelMuted.
  ///
  /// In en, this message translates to:
  /// **'Channel Muted'**
  String get alertPermissionChannelMuted;

  /// No description provided for @alertsNotTurnedOnTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications not turned on yet'**
  String get alertsNotTurnedOnTitle;

  /// No description provided for @alertsNotTurnedOnBody.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications so NetScope can alert you when daily usage crosses your thresholds.'**
  String get alertsNotTurnedOnBody;

  /// No description provided for @alertsBlockedInSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications blocked in settings'**
  String get alertsBlockedInSettingsTitle;

  /// No description provided for @alertsPermissionBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'Notification permission is blocked in Android settings. Open settings to allow alerts.'**
  String get alertsPermissionBlockedBody;

  /// No description provided for @alertsNotificationPermission.
  ///
  /// In en, this message translates to:
  /// **'Notification Permission'**
  String get alertsNotificationPermission;

  /// No description provided for @alertsRulesSentence.
  ///
  /// In en, this message translates to:
  /// **'Daily limit progress includes {measuredTerm} and {recoveredTerm} Wi-Fi traffic for today. {manualTerm} records are excluded.'**
  String alertsRulesSentence(
    String measuredTerm,
    String recoveredTerm,
    String manualTerm,
  );

  /// No description provided for @alertsRulesMeasuredTerm.
  ///
  /// In en, this message translates to:
  /// **'Measured'**
  String get alertsRulesMeasuredTerm;

  /// No description provided for @alertsRulesRecoveredTerm.
  ///
  /// In en, this message translates to:
  /// **'Recovered'**
  String get alertsRulesRecoveredTerm;

  /// No description provided for @alertsRulesManualTerm.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get alertsRulesManualTerm;

  /// No description provided for @alertsPresetSemantics.
  ///
  /// In en, this message translates to:
  /// **'{gb} GB preset'**
  String alertsPresetSemantics(String gb);

  /// No description provided for @manualEntrySubtitleExtended.
  ///
  /// In en, this message translates to:
  /// **'Record historical usage from before monitoring started. Manual entries are excluded from daily limit alerts.'**
  String get manualEntrySubtitleExtended;

  /// No description provided for @manualEntryStartPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Start (e.g. 08:30 AM)'**
  String get manualEntryStartPlaceholder;

  /// No description provided for @manualEntryEndPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'End (e.g. 10:15 AM)'**
  String get manualEntryEndPlaceholder;

  /// No description provided for @manualEntryTimesHelperExtended.
  ///
  /// In en, this message translates to:
  /// **'Provide both times or leave both empty (records Unknown duration).'**
  String get manualEntryTimesHelperExtended;

  /// No description provided for @sessionDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Session Details'**
  String get sessionDetailsTitle;

  /// No description provided for @recordTypeManualEntry.
  ///
  /// In en, this message translates to:
  /// **'Manual Entry'**
  String get recordTypeManualEntry;

  /// No description provided for @recordTypeRecoveredSession.
  ///
  /// In en, this message translates to:
  /// **'Recovered Session'**
  String get recordTypeRecoveredSession;

  /// No description provided for @recordTypeMeasuredSession.
  ///
  /// In en, this message translates to:
  /// **'Measured Session'**
  String get recordTypeMeasuredSession;

  /// No description provided for @sessionTimeRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Time Range'**
  String get sessionTimeRangeLabel;

  /// No description provided for @sessionNetworkClassificationLabel.
  ///
  /// In en, this message translates to:
  /// **'Network Classification'**
  String get sessionNetworkClassificationLabel;

  /// No description provided for @sessionRecordTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Record Type'**
  String get sessionRecordTypeLabel;

  /// No description provided for @sessionNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get sessionNotesLabel;

  /// No description provided for @sessionPolicyFootnote.
  ///
  /// In en, this message translates to:
  /// **'Manual records can be edited or deleted. Measured and Recovered sessions are read-only and excluded from manual deletion.'**
  String get sessionPolicyFootnote;

  /// No description provided for @filterNetworkField.
  ///
  /// In en, this message translates to:
  /// **'Network'**
  String get filterNetworkField;

  /// No description provided for @filterPeriodField.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get filterPeriodField;

  /// No description provided for @dateCustomRangeEllipsis.
  ///
  /// In en, this message translates to:
  /// **'Custom Range...'**
  String get dateCustomRangeEllipsis;

  /// No description provided for @downLabelPrefix.
  ///
  /// In en, this message translates to:
  /// **'Down: '**
  String get downLabelPrefix;

  /// No description provided for @upLabelPrefix.
  ///
  /// In en, this message translates to:
  /// **'Up: '**
  String get upLabelPrefix;

  /// No description provided for @periodShort7Days.
  ///
  /// In en, this message translates to:
  /// **'7D'**
  String get periodShort7Days;

  /// No description provided for @periodShort30Days.
  ///
  /// In en, this message translates to:
  /// **'30D'**
  String get periodShort30Days;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
