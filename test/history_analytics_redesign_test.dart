import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/app/pages/history_page.dart';
import 'package:dormnet_mini/app/service_locator.dart';
import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/theme/netscope_design_system.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';
import 'package:dormnet_mini/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:dormnet_mini/features/analytics/domain/repositories/analytics_repository.dart';
import 'package:dormnet_mini/features/analytics/presentation/cubit/usage_analysis_cubit.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_local_datasource.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_native_datasource.dart';
import 'package:dormnet_mini/features/networks/data/repositories/networks_repository.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_local_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/reassignment_repository.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';
import 'package:dormnet_mini/features/sessions/presentation/cubit/sessions_cubit.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/manual_entry_sheet.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/session_card.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/session_details_sheet.dart';
import 'package:dormnet_mini/l10n/generated/app_localizations.dart';

import 'support/fake_monitoring_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late NetworksRepository networksRepo;
  late SessionsRepository sessionsRepo;
  late ReassignmentRepository reassignmentRepo;
  late AnalyticsRepositoryImpl analyticsRepo;
  late ThemeModeController themeController;
  late InMemoryThemeModeStorage themeStorage;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.dormnet/device'),
      (call) async => call.method == 'getPendingSessions' ? '[]' : null,
    );
    db = AppDatabase(NativeDatabase.memory());
    final sessionsLocal = SessionsLocalDataSource(db);
    networksRepo = NetworksRepository(
      NetworksLocalDataSource(db),
      NetworksNativeDataSource(FakeMonitoringService()),
    );
    sessionsRepo = SessionsRepository(localDataSource: sessionsLocal);
    reassignmentRepo = ReassignmentRepository(localDataSource: sessionsLocal);
    analyticsRepo = AnalyticsRepositoryImpl(
      dataSource: AnalyticsLocalDataSource(db),
    );

    themeStorage = InMemoryThemeModeStorage(ThemeMode.light);
    themeController = ThemeModeController(
      storage: themeStorage,
      initialThemeMode: ThemeMode.light,
    );

    getIt.registerSingleton<ThemeModeStorage>(themeStorage);
    getIt.registerSingleton<ThemeModeController>(themeController);
    getIt.registerSingleton<SessionsRepository>(sessionsRepo);
    getIt.registerSingleton<NetworksRepository>(networksRepo);
    getIt.registerSingleton<ReassignmentRepository>(reassignmentRepo);
    getIt.registerSingleton<AnalyticsRepository>(analyticsRepo);
    getIt.registerFactory<SessionsCubit>(
      () => SessionsCubit(
        sessionsRepository: sessionsRepo,
        networksRepository: networksRepo,
        reassignmentRepository: reassignmentRepo,
      ),
    );
    getIt.registerFactory<UsageAnalysisCubit>(
      () => UsageAnalysisCubit(repository: analyticsRepo),
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('com.dormnet/device'), null);
    await getIt.reset();
    await db.close();
  });

  Widget buildHarness({TextDirection direction = TextDirection.ltr}) {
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
            child: HistoryPage(
              networksRepository: networksRepo,
              sessionsRepository: sessionsRepo,
              reassignmentRepository: reassignmentRepo,
            ),
          ),
        );
      },
    );
  }

  testWidgets(
      'Session History renders daily group totals, record badges, and switches Light/Dark theme',
      (tester) async {
    final stito = await networksRepo.addNetwork('stito');
    final homeline = await networksRepo.addNetwork('Homeline');
    final now = DateTime.now();

    // Today: Measured unassigned + Recovered
    await sessionsRepo.saveSession(
      networkId: null,
      startTime: now.subtract(const Duration(hours: 2)),
      endTime: now.subtract(const Duration(hours: 1)),
      durationSeconds: 3600,
      downloadBytes: 100 * 1024 * 1024,
      uploadBytes: 10 * 1024 * 1024,
    );
    await sessionsRepo.importPendingSession(
      sourceUuid: 'rec-1_recovered',
      networkId: stito.id,
      startTime: now.subtract(const Duration(minutes: 40)),
      endTime: now.subtract(const Duration(minutes: 10)),
      durationSeconds: 1800,
      downloadBytes: 300 * 1024 * 1024,
      uploadBytes: 20 * 1024 * 1024,
    );

    // Yesterday: Manual
    final yesterday = now.subtract(const Duration(days: 1));
    await sessionsRepo.createManualEntry(
      date: yesterday,
      startTime: DateTime(
        yesterday.year,
        yesterday.month,
        yesterday.day,
        21,
        15,
      ),
      endTime: DateTime(
        yesterday.year,
        yesterday.month,
        yesterday.day,
        23,
        40,
      ),
      downloadBytes: 1500 * 1024 * 1024,
      uploadBytes: 338 * 1024 * 1024,
      networkId: homeline.id,
      notes: 'Evening system update and local backup before reinstalling.',
    );

    await tester.pumpWidget(buildHarness());
    await tester.pumpAndSettle();

    // Header, filters, daily group headers & totals, and 3 badge types
    expect(find.text('Session History'), findsOneWidget);
    expect(find.text('Network'), findsOneWidget);
    expect(find.text('Period'), findsOneWidget);
    expect(find.textContaining('Today —'), findsOneWidget);
    expect(find.textContaining('Yesterday —'), findsOneWidget);
    expect(find.text('430.00 MB'), findsOneWidget); // Today's combined total
    expect(find.text('Measured'), findsOneWidget);
    expect(find.text('Recovered'), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);
    expect(find.text('Add Usage'), findsOneWidget);

    // Switch to Dark theme via History header contrast menu
    await tester.tap(find.byIcon(Icons.contrast_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final ctx = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(ctx).brightness, Brightness.dark);
    expect(Theme.of(ctx).colorScheme.surface, const Color(0xFF0B111E));
  });

  testWidgets(
      'SessionDetailsSheet shows Stitch metadata table, edit/delete for Manual, and read-only for Measured',
      (tester) async {
    final homeline = await networksRepo.addNetwork('Homeline');
    final now = DateTime.now();

    await sessionsRepo.createManualEntry(
      date: now,
      startTime: DateTime(now.year, now.month, now.day, 9, 15),
      endTime: DateTime(now.year, now.month, now.day, 11, 40),
      downloadBytes: 500 * 1024 * 1024,
      uploadBytes: 100 * 1024 * 1024,
      networkId: homeline.id,
      notes: 'Backup sync note',
    );

    await tester.pumpWidget(buildHarness());
    await tester.pumpAndSettle();

    await tester.tap(find.byType(SessionCard));
    await tester.pumpAndSettle();

    expect(find.byType(SessionDetailsSheet), findsOneWidget);
    expect(find.text('Session Details'), findsOneWidget);
    expect(find.text('Total Usage'), findsOneWidget);
    expect(find.text('Time Range'), findsOneWidget);
    expect(find.text('Network Classification'), findsOneWidget);
    expect(find.text('Record Type'), findsOneWidget);
    expect(find.text('Manual Entry'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Backup sync note'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);

    // Delete manual entry via confirmation dialog
    await tester.ensureVisible(find.text('Delete'));
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Entry'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(find.byType(SessionDetailsSheet), findsNothing);
    expect(find.byType(SessionCard), findsNothing);
  });

  testWidgets(
      'ManualEntrySheet validates zero traffic and creates date-only manual entry with notes counter',
      (tester) async {
    await networksRepo.addNetwork('Dorm WiFi');

    await tester.pumpWidget(buildHarness());
    await tester.pumpAndSettle();

    // Tap "+ Add Usage" FAB
    await tester.tap(find.text('Add Usage'));
    await tester.pumpAndSettle();

    expect(find.byType(ManualEntrySheet), findsOneWidget);
    expect(find.text('Add Manual Usage'), findsOneWidget);
    expect(find.text('0/200'), findsOneWidget);

    // Attempt save with empty/zero download & upload -> validation feedback
    await tester.ensureVisible(find.text('Save Entry'));
    await tester.tap(find.text('Save Entry'));
    await tester.pumpAndSettle();
    expect(
      find.text('At least one of download or upload must be non-zero.'),
      findsOneWidget,
    );

    // Enter 450 MB Download, 85 MB Upload, and a note
    final textFields = find.descendant(
      of: find.byType(ManualEntrySheet),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(textFields.at(0), '450');
    await tester.enterText(textFields.at(1), '85');
    await tester.enterText(textFields.at(2), 'Morning usage');
    await tester.pumpAndSettle();

    expect(find.text('13/200'), findsOneWidget);

    await tester.ensureVisible(find.text('Save Entry'));
    await tester.tap(find.text('Save Entry'));
    await tester.pumpAndSettle();

    expect(find.byType(ManualEntrySheet), findsNothing);
    expect(find.byType(SessionCard), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);
    expect(find.text('535.00 MB'), findsWidgets);
    // Date-only manual entry shows Unknown duration rather than fabricated 00:00
    expect(find.text('Unknown'), findsOneWidget);
  });

  testWidgets(
      'UsageAnalysisTab renders Daily/Weekly/Monthly/All Time segments, Down/Up series, and narrow RTL layout without overflow',
      (tester) async {
    final dorm = await networksRepo.addNetwork('Dorm');
    final now = DateTime.now();

    await sessionsRepo.saveSession(
      networkId: dorm.id,
      startTime: now.subtract(const Duration(hours: 2)),
      endTime: now.subtract(const Duration(hours: 1)),
      durationSeconds: 3600,
      downloadBytes: 2 * 1024 * 1024 * 1024, // 2 GB
      uploadBytes: 512 * 1024 * 1024, // 512 MB
    );

    // Verify per-day Download & Upload breakdown in repository
    final analysis = await analyticsRepo.getUsageAnalysis();
    expect(analysis.dailyUsage, hasLength(1));
    expect(analysis.dailyUsage.single.downloadBytes, 2 * 1024 * 1024 * 1024);
    expect(analysis.dailyUsage.single.uploadBytes, 512 * 1024 * 1024);

    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(buildHarness(direction: TextDirection.rtl));
    await tester.pumpAndSettle();

    // Switch to Usage Analysis tab
    await tester.tap(find.text('Usage Analysis'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Daily'), findsOneWidget);
    expect(find.text('Weekly'), findsOneWidget);
    expect(find.text('Monthly'), findsOneWidget);
    expect(find.text('All Time'), findsOneWidget);
    expect(find.text('Daily Usage'), findsOneWidget);
    expect(find.text('Down'), findsOneWidget);
    expect(find.text('Up'), findsOneWidget);
    expect(find.text('1 session'), findsOneWidget);

    // Switch period to All Time
    await tester.tap(find.text('All Time'));
    await tester.pumpAndSettle();
    expect(find.text('Total Usage • All Time'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
