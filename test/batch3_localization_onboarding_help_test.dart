import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dormnet_mini/app/pages/help_page.dart';
import 'package:dormnet_mini/app/pages/onboarding_card.dart';
import 'package:dormnet_mini/app/pages/settings_page.dart';
import 'package:dormnet_mini/app/service_locator.dart';
import 'package:dormnet_mini/app/settings/app_settings_controller.dart';
import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/services/wifi_traffic_service.dart';
import 'package:dormnet_mini/features/alerts/data/datasources/alert_delivery_local_datasource.dart';
import 'package:dormnet_mini/features/alerts/data/datasources/alert_settings_local_datasource.dart';
import 'package:dormnet_mini/features/alerts/data/repositories/alert_settings_repository.dart';
import 'package:dormnet_mini/features/alerts/data/services/daily_usage_alert_notifier.dart';
import 'package:dormnet_mini/features/alerts/domain/entities/daily_usage_alert_settings.dart';
import 'package:dormnet_mini/features/alerts/domain/usecases/calculate_daily_usage.dart';
import 'package:dormnet_mini/features/alerts/domain/usecases/daily_usage_alert_engine.dart';
import 'package:dormnet_mini/features/alerts/presentation/cubit/daily_alerts_cubit.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';
import 'package:dormnet_mini/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:dormnet_mini/features/analytics/domain/repositories/analytics_repository.dart';
import 'package:dormnet_mini/features/analytics/presentation/cubit/usage_analysis_cubit.dart';
import 'package:dormnet_mini/features/analytics/presentation/cubit/usage_overview_cubit.dart';
import 'package:dormnet_mini/features/monitoring/data/datasources/monitoring_native_data_source.dart';
import 'package:dormnet_mini/features/monitoring/data/repositories/monitoring_repository_impl.dart';
import 'package:dormnet_mini/features/monitoring/domain/repositories/monitoring_repository.dart';
import 'package:dormnet_mini/features/monitoring/presentation/cubit/monitoring_cubit.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_local_datasource.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_native_datasource.dart';
import 'package:dormnet_mini/features/networks/data/repositories/networks_repository.dart';
import 'package:dormnet_mini/features/networks/presentation/cubit/networks_cubit.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_local_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/reassignment_repository.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';
import 'package:dormnet_mini/features/sessions/presentation/cubit/sessions_cubit.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/manual_entry_sheet.dart';
import 'package:dormnet_mini/main.dart';

class _RecordingAlertNotifier implements DailyUsageAlertNotifier {
  final List<(String title, String body)> alerts = [];

  @override
  Future<AlertDeliveryResult> showAlert({
    required int notificationId,
    required String title,
    required String body,
  }) async {
    alerts.add((title, body));
    return AlertDeliveryResult.deliveredOk;
  }

  @override
  Future<AlertNotificationPermissionStatus> checkPermissionStatus() async =>
      AlertNotificationPermissionStatus.granted;

  @override
  Future<AlertNotificationPermissionStatus> requestPermission() async =>
      AlertNotificationPermissionStatus.granted;

  @override
  Future<bool> openNotificationSettings({bool openChannel = false}) async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.dormnet/device');

  late AppDatabase db;
  late NetworksRepository networksRepo;
  late SessionsRepository sessionsRepo;

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'isMonitoringServiceRunning':
          return false;
        case 'recoverStaleSession':
          return false;
        case 'getPendingSessions':
          return '[]';
        case 'getWifiState':
          return <String, dynamic>{'connected': false, 'ssid': null};
        case 'getActiveSession':
          return null;
      }
      return null;
    });

    db = AppDatabase(NativeDatabase.memory());
    final wifiService = WifiTrafficService();
    final sessionsLocal = SessionsLocalDataSource(db);
    final analyticsRepo = AnalyticsRepositoryImpl(
      dataSource: AnalyticsLocalDataSource(db),
    );
    final monitoringRepo = MonitoringRepositoryImpl(
      dataSource: MonitoringDataSourceImpl(wifiTrafficService: wifiService),
    );
    final reassignmentRepo = ReassignmentRepository(
      localDataSource: sessionsLocal,
    );
    final alertSettingsRepo = AlertSettingsRepository(
      localDataSource: AlertSettingsLocalDataSource(db),
    );
    final calculator = DailyUsageCalculator(
      analyticsLocalDataSource: AnalyticsLocalDataSource(db),
      settingsRepository: alertSettingsRepo,
    );
    final alertNotifier = _RecordingAlertNotifier();

    networksRepo = NetworksRepository(
      NetworksLocalDataSource(db),
      NetworksNativeDataSource(wifiService),
    );
    sessionsRepo = SessionsRepository(localDataSource: sessionsLocal);

    getIt.registerSingleton<SessionsRepository>(sessionsRepo);
    getIt.registerSingleton<NetworksRepository>(networksRepo);
    getIt.registerSingleton<ReassignmentRepository>(reassignmentRepo);
    getIt.registerSingleton<AnalyticsRepository>(analyticsRepo);
    getIt.registerSingleton<MonitoringRepository>(monitoringRepo);
    getIt.registerFactory<MonitoringCubit>(
      () => MonitoringCubit(
        repository: monitoringRepo,
        sessionsRepository: sessionsRepo,
      ),
    );
    getIt.registerFactory<NetworksCubit>(
      () => NetworksCubit(repository: networksRepo),
    );
    getIt.registerFactory<SessionsCubit>(
      () => SessionsCubit(
        sessionsRepository: sessionsRepo,
        networksRepository: networksRepo,
        reassignmentRepository: reassignmentRepo,
      ),
    );
    getIt.registerFactory<UsageOverviewCubit>(
      () => UsageOverviewCubit(repository: analyticsRepo),
    );
    getIt.registerFactory<UsageAnalysisCubit>(
      () => UsageAnalysisCubit(repository: analyticsRepo),
    );
    getIt.registerFactory<DailyAlertsCubit>(
      () => DailyAlertsCubit(
        settingsRepository: alertSettingsRepo,
        calculator: calculator,
        notifier: alertNotifier,
      ),
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearLocalesTestValue();
    await getIt.reset();
    await db.close();
  });

  group('Language resolution, switching, persistence & RTL', () {
    testWidgets('First launch follows supported device locale (Arabic -> RTL)',
        (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('ar', 'EG')];

      final settings = await AppSettingsController.load();
      expect(settings.languagePreference, AppLanguagePreference.system);
      expect(settings.explicitLocale, isNull);
      expect(settings.onboardingCompleted, isFalse);

      await tester.pumpWidget(
        DormNetApp(
          networksRepository: networksRepo,
          sessionsRepository: sessionsRepo,
          settingsController: settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('الرئيسية'), findsOneWidget);
      expect(find.text('السجل'), findsOneWidget);
      expect(find.text('الإعدادات'), findsOneWidget);

      final scaffoldContext = tester.element(find.byType(Scaffold).first);
      expect(Directionality.of(scaffoldContext), TextDirection.rtl);
    });

    testWidgets('Unsupported device locale falls back cleanly to English LTR',
        (tester) async {
      tester.platformDispatcher.localesTestValue = const [
        Locale('fr', 'FR'),
        Locale('tr', 'TR'),
      ];

      final settings = await AppSettingsController.load();
      await tester.pumpWidget(
        DormNetApp(
          networksRepository: networksRepo,
          sessionsRepository: sessionsRepo,
          settingsController: settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      final scaffoldContext = tester.element(find.byType(Scaffold).first);
      expect(Directionality.of(scaffoldContext), TextDirection.ltr);
    });

    testWidgets(
        'Explicit English/Arabic overrides device locale, System removes override, and persists across restart',
        (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('ar', 'EG')];
      final prefs = await SharedPreferences.getInstance();
      final settings = await AppSettingsController.load();

      await tester.pumpWidget(
        DormNetApp(
          networksRepository: networksRepo,
          sessionsRepository: sessionsRepo,
          settingsController: settings,
        ),
      );
      await tester.pumpAndSettle();

      // Starts in Arabic from system locale
      expect(find.text('الإعدادات'), findsOneWidget);

      // Navigate to Settings tab
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);

      // Select English explicitly -> overrides Arabic device locale immediately
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(settings.languagePreference, AppLanguagePreference.english);
      expect(
        prefs.getString(AppSettingsController.languagePreferenceKey),
        'english',
      );
      expect(find.text('Language'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(SettingsPage))),
        TextDirection.ltr,
      );

      // Select Arabic explicitly
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();

      expect(settings.languagePreference, AppLanguagePreference.arabic);
      expect(
        prefs.getString(AppSettingsController.languagePreferenceKey),
        'arabic',
      );
      expect(find.text('اللغة'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(SettingsPage))),
        TextDirection.rtl,
      );

      // Recreate controller from SharedPreferences (simulated app restart)
      final reloaded = await AppSettingsController.load();
      expect(reloaded.languagePreference, AppLanguagePreference.arabic);
      expect(reloaded.explicitLocale, const Locale('ar'));

      // Selecting System removes the explicit stored override key
      await tester.tap(find.text('افتراضي النظام'));
      await tester.pumpAndSettle();

      expect(settings.languagePreference, AppLanguagePreference.system);
      expect(settings.explicitLocale, isNull);
      expect(
        prefs.getString(AppSettingsController.languagePreferenceKey),
        isNull,
      );
    });
  });

  group('First-launch Onboarding & Permanent Help page', () {
    testWidgets(
        'Onboarding shows automatically once, does not block Dashboard, and Skip persists completion',
        (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      final settings = await AppSettingsController.load();
      expect(settings.onboardingCompleted, isFalse);

      await tester.pumpWidget(
        DormNetApp(
          networksRepository: networksRepo,
          sessionsRepository: sessionsRepo,
          settingsController: settings,
        ),
      );
      await tester.pumpAndSettle();

      // Onboarding card visible with all 3 product truths alongside Dashboard controls
      expect(find.byType(OnboardingCard), findsOneWidget);
      expect(find.text('Before you start'), findsOneWidget);
      expect(
        find.textContaining('measures your whole Wi-Fi interface'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Labels only organize your history'),
        findsOneWidget,
      );
      expect(
        find.textContaining('not counted in daily limit alerts'),
        findsOneWidget,
      );
      expect(find.text('Start Monitoring'), findsOneWidget);

      // Tap Skip -> dismisses immediately and persists
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingCard), findsNothing);
      expect(settings.onboardingCompleted, isTrue);

      final reloaded = await AppSettingsController.load();
      expect(reloaded.onboardingCompleted, isTrue);
    });

    testWidgets(
        'Finish persists onboarding completion and Settings can replay onboarding cleanly',
        (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      final settings = await AppSettingsController.load();

      await tester.pumpWidget(
        DormNetApp(
          networksRepository: networksRepo,
          sessionsRepository: sessionsRepo,
          settingsController: settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingCard), findsOneWidget);

      await tester.tap(find.text('Finish'));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingCard), findsNothing);
      expect((await AppSettingsController.load()).onboardingCompleted, isTrue);

      // Open Settings and replay onboarding
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Show onboarding again'));
      await tester.pumpAndSettle();

      // Returns to Dashboard with OnboardingCard visible again
      expect(find.byType(OnboardingCard), findsOneWidget);
      expect(settings.onboardingCompleted, isFalse);
    });

    testWidgets(
        'Permanent Help page remains accessible after onboarding dismissal in both English and Arabic',
        (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
      final settings = await AppSettingsController.load();
      await settings.completeOnboarding();

      await tester.pumpWidget(
        DormNetApp(
          networksRepository: networksRepo,
          sessionsRepository: sessionsRepo,
          settingsController: settings,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingCard), findsNothing);

      // Open Settings -> How NetScope Works (English)
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      await tester.tap(find.text('How NetScope Works'));
      await tester.pumpAndSettle();

      expect(find.byType(HelpPage), findsOneWidget);
      expect(find.text('How usage is measured'), findsOneWidget);
      expect(find.text('What network labels do'), findsOneWidget);
      expect(find.text('Measured, Recovered, and Manual records'), findsOneWidget);

      // Scroll down to verify lower sections & Africa/Cairo honesty without overflow
      await tester.scrollUntilVisible(
        find.text('Reading Usage Overview and Analysis'),
        250,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Africa/Cairo'), findsWidgets);

      // Pop back to Settings, switch to Arabic, and verify Arabic HelpPage + RTL
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('كيف يعمل NetScope'));
      await tester.pumpAndSettle();

      expect(find.byType(HelpPage), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(HelpPage))),
        TextDirection.rtl,
      );
      expect(find.text('كيف يتم قياس الاستخدام'), findsOneWidget);
      expect(find.text('ماذا تفعل تسميات الشبكات'), findsOneWidget);
      expect(find.text('السجلات المقيسة والمستعادة واليدوية'), findsOneWidget);
    });
  });

  group('Arabic UI & Dart Notification Localization Spot Checks', () {
    testWidgets('History & Manual Entry Sheet render in Arabic RTL cleanly',
        (tester) async {
      final settings = AppSettingsController.inMemory(
        languagePreference: AppLanguagePreference.arabic,
        onboardingCompleted: true,
      );

      await tester.pumpWidget(
        DormNetApp(
          networksRepository: networksRepo,
          sessionsRepository: sessionsRepo,
          settingsController: settings,
        ),
      );
      await tester.pumpAndSettle();

      // Switch to History tab in Arabic
      await tester.tap(find.byIcon(Icons.history_outlined));
      await tester.pumpAndSettle();

      expect(find.text('سجل الجلسات'), findsOneWidget);
      expect(find.text('لم تُسجَّل جلسات بعد'), findsOneWidget);
      expect(find.text('إضافة استخدام'), findsOneWidget);

      // Open Manual Entry sheet in Arabic
      await tester.tap(find.text('إضافة استخدام'));
      await tester.pumpAndSettle();

      expect(find.byType(ManualEntrySheet), findsOneWidget);
      expect(find.text('إضافة استخدام يدوي'), findsOneWidget);
      expect(find.text('حفظ الإدخال'), findsOneWidget);
    });

    test('DailyUsageAlertEngine localizes alert title and body in English and Arabic',
        () async {
      final ref = DateTime.utc(2026, 11, 20, 12, 0);
      final alertSettingsRepo = AlertSettingsRepository(
        localDataSource: AlertSettingsLocalDataSource(db),
      );
      await alertSettingsRepo.saveSettings(
        const DailyUsageAlertSettings(
          enabled: true,
          dailyLimitBytes: 1000,
          thresholds: [50, 80, 100],
        ),
      );

      await db.into(db.sessions).insert(SessionsCompanion.insert(
            startTime: ref,
            endTime: ref.add(const Duration(minutes: 5)),
            durationSeconds: 300,
            downloadBytes: 850,
            uploadBytes: 0,
            totalBytes: 850,
            recordType: const Value('measured'),
          ));

      var activeLocale = const Locale('ar');
      final notifier = _RecordingAlertNotifier();
      final engine = DailyUsageAlertEngine(
        settingsRepository: alertSettingsRepo,
        calculator: DailyUsageCalculator(
          analyticsLocalDataSource: AnalyticsLocalDataSource(db),
          settingsRepository: alertSettingsRepo,
        ),
        deliveryStore: AlertDeliveryLocalDataSource(db),
        notifier: notifier,
        localeResolver: () => activeLocale,
      );

      await engine.evaluate(referenceTime: ref);

      expect(notifier.alerts, isNotEmpty);
      expect(
        notifier.alerts.first.$1,
        contains('تنبيه استخدام البيانات اليومي'),
      );
      expect(notifier.alerts.first.$2, contains('تُستبعد الإدخالات اليدوية'));

      // Verify English on next reporting day
      activeLocale = const Locale('en');
      notifier.alerts.clear();
      final nextDay = DateTime.utc(2026, 11, 21, 12, 0);
      await db.into(db.sessions).insert(SessionsCompanion.insert(
            startTime: nextDay,
            endTime: nextDay.add(const Duration(minutes: 5)),
            durationSeconds: 300,
            downloadBytes: 1000,
            uploadBytes: 0,
            totalBytes: 1000,
            recordType: const Value('measured'),
          ));

      await engine.evaluate(referenceTime: nextDay);
      expect(notifier.alerts, isNotEmpty);
      expect(
        notifier.alerts.last.$1,
        'Daily data limit reached (100%)',
      );
      expect(notifier.alerts.last.$2, contains('Manual entries excluded.'));
    });
  });
}
