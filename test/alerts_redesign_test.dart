import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/app/service_locator.dart';
import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/theme/netscope_design_system.dart';
import 'package:dormnet_mini/features/alerts/data/datasources/alert_settings_local_datasource.dart';
import 'package:dormnet_mini/features/alerts/data/repositories/alert_settings_repository.dart';
import 'package:dormnet_mini/features/alerts/data/services/daily_usage_alert_notifier.dart';
import 'package:dormnet_mini/features/alerts/domain/entities/daily_usage_alert_settings.dart';
import 'package:dormnet_mini/features/alerts/domain/usecases/calculate_daily_usage.dart';
import 'package:dormnet_mini/features/alerts/presentation/cubit/daily_alerts_cubit.dart';
import 'package:dormnet_mini/features/alerts/presentation/pages/alerts_settings_page.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';
import 'package:dormnet_mini/l10n/generated/app_localizations.dart';

class _StubNotifier implements DailyUsageAlertNotifier {
  AlertNotificationPermissionStatus status =
      AlertNotificationPermissionStatus.granted;
  int showCalls = 0;

  @override
  Future<AlertNotificationPermissionStatus> checkPermissionStatus() async =>
      status;

  @override
  Future<AlertNotificationPermissionStatus> requestPermission() async => status;

  @override
  Future<bool> openNotificationSettings({bool openChannel = false}) async => true;

  @override
  Future<AlertDeliveryResult> showAlert({
    required int notificationId,
    required String title,
    required String body,
  }) async {
    showCalls++;
    return AlertDeliveryResult.deliveredOk;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final ref = DateTime.utc(2026, 12, 31, 12, 0);

  late AppDatabase db;
  late AlertSettingsRepository settingsRepo;
  late DailyUsageCalculator calculator;
  late _StubNotifier notifier;
  late DailyAlertsCubit cubit;
  late ThemeModeController themeController;
  late InMemoryThemeModeStorage themeStorage;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    settingsRepo = AlertSettingsRepository(
      localDataSource: AlertSettingsLocalDataSource(db),
    );
    calculator = DailyUsageCalculator(
      analyticsLocalDataSource: AnalyticsLocalDataSource(db),
      settingsRepository: settingsRepo,
    );
    notifier = _StubNotifier();
    cubit = DailyAlertsCubit(
      settingsRepository: settingsRepo,
      calculator: calculator,
      notifier: notifier,
    );
    themeStorage = InMemoryThemeModeStorage(ThemeMode.light);
    themeController = ThemeModeController(
      storage: themeStorage,
      initialThemeMode: ThemeMode.light,
    );
    getIt.registerSingleton<ThemeModeStorage>(themeStorage);
    getIt.registerSingleton<ThemeModeController>(themeController);
  });

  tearDown(() async {
    await cubit.close();
    await getIt.reset();
    await db.close();
  });

  Widget buildApp({TextDirection direction = TextDirection.ltr}) {
    return ListenableBuilder(
      listenable: themeController,
      builder: (context, _) {
        return MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: NetScopeTheme.light(),
          darkTheme: NetScopeTheme.dark(),
          themeMode: themeController.themeMode,
          home: Directionality(
            textDirection: direction,
            child: AlertsSettingsPage(cubit: cubit, referenceTime: ref),
          ),
        );
      },
    );
  }

  testWidgets(
      'AlertsSettingsPage renders Stitch hierarchy, threshold hit/next states, presets, and Light/Dark switch',
      (tester) async {
    const gb = 1024 * 1024 * 1024;
    await settingsRepo.saveSettings(
      const DailyUsageAlertSettings(
        enabled: true,
        dailyLimitBytes: 5 * gb,
        thresholds: [50, 80, 100],
      ),
    );
    // 3.00 GB measured + 0.84 GB recovered (60%+ -> 50% Hit, 80% Next), plus manual excluded.
    await db.into(db.sessions).insert(SessionsCompanion.insert(
          startTime: ref,
          endTime: ref.add(const Duration(minutes: 20)),
          durationSeconds: 1200,
          downloadBytes: 3 * gb,
          uploadBytes: 0,
          totalBytes: 3 * gb,
          recordType: const Value('measured'),
        ));
    await db.into(db.sessions).insert(SessionsCompanion.insert(
          startTime: ref,
          endTime: ref.add(const Duration(minutes: 10)),
          durationSeconds: 600,
          downloadBytes: (0.84 * gb).round(),
          uploadBytes: 0,
          totalBytes: (0.84 * gb).round(),
          recordType: const Value('recovered'),
        ));
    await db.into(db.sessions).insert(SessionsCompanion.insert(
          startTime: ref,
          endTime: ref.add(const Duration(minutes: 5)),
          durationSeconds: 300,
          downloadBytes: 1 * gb,
          uploadBytes: 0,
          totalBytes: 1 * gb,
          recordType: const Value('manual'),
        ));

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Daily Usage Alerts'), findsOneWidget);
    expect(find.text('Enable Daily Alerts'), findsOneWidget);
    expect(find.text("Today's Counted Usage"), findsOneWidget);
    expect(find.text('3.84 GB'), findsOneWidget);
    expect(find.text('1.16 GB'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.textContaining('Hit'), findsOneWidget);
    expect(find.textContaining('Next'), findsOneWidget);
    expect(find.text('Global Daily Limit (GB)'), findsOneWidget);
    expect(find.text('Notification Permission'), findsOneWidget);
    expect(find.text('Allowed'), findsOneWidget);

    // Quick preset 10 GB updates field
    await tester.ensureVisible(find.text('10'));
    await tester.tap(find.text('10'));
    await tester.pumpAndSettle();
    expect(find.text('10.0'), findsOneWidget);

    // Theme switch to Dark
    await tester.tap(find.byIcon(Icons.contrast_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final ctx = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(ctx).brightness, Brightness.dark);
    expect(Theme.of(ctx).colorScheme.surface, const Color(0xFF0B111E));

    // UI never fires notifications on load/rebuild
    expect(notifier.showCalls, 0);
  });

  testWidgets(
      'AlertsSettingsPage shows channel_disabled state and handles narrow 320px RTL without overflow',
      (tester) async {
    notifier.status = const AlertNotificationPermissionStatus(
      enabled: false,
      reason: 'channel_disabled',
    );

    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildApp(direction: TextDirection.rtl));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Channel Muted'), findsOneWidget);
    expect(find.text('Open Notification Settings'), findsOneWidget);
  });
}
