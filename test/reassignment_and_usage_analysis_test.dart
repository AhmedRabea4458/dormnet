import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/utils/date_filter.dart';
import 'package:dormnet_mini/app/pages/history_page.dart';
import 'package:dormnet_mini/app/service_locator.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';
import 'package:dormnet_mini/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:dormnet_mini/features/analytics/domain/repositories/analytics_repository.dart';
import 'package:dormnet_mini/features/analytics/presentation/cubit/usage_analysis_cubit.dart';
import 'package:dormnet_mini/features/analytics/presentation/cubit/usage_overview_cubit.dart';
import 'package:dormnet_mini/features/analytics/presentation/widgets/usage_analysis_tab.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_local_datasource.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_native_datasource.dart';
import 'package:dormnet_mini/features/networks/data/repositories/networks_repository.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_local_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_native_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/reassignment_repository.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';
import 'package:dormnet_mini/features/sessions/presentation/cubit/sessions_cubit.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/session_card.dart';
import 'package:dormnet_mini/l10n/generated/app_localizations.dart';

import 'support/fake_monitoring_service.dart';

void main() {
  late AppDatabase db;
  late NetworksRepository networksRepo;
  late SessionsRepository sessionsRepo;
  late ReassignmentRepository reassignmentRepo;
  late AnalyticsRepositoryImpl analyticsRepo;

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.dormnet/device'),
      (call) async => call.method == 'getPendingSessions' ? '[]' : null,
    );
    db = AppDatabase(NativeDatabase.memory());
    final sessionsLocal = SessionsLocalDataSource(db);
    final fakeService = FakeMonitoringService();
    networksRepo = NetworksRepository(
      NetworksLocalDataSource(db),
      NetworksNativeDataSource(fakeService),
    );
    sessionsRepo = SessionsRepository(
      localDataSource: sessionsLocal,
      nativeDataSource: SessionsNativeDataSource(fakeService),
    );
    reassignmentRepo = ReassignmentRepository(localDataSource: sessionsLocal);
    analyticsRepo = AnalyticsRepositoryImpl(
      dataSource: AnalyticsLocalDataSource(db),
    );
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
    getIt.registerFactory<UsageOverviewCubit>(
      () => UsageOverviewCubit(repository: analyticsRepo),
    );
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('com.dormnet/device'), null);
    await getIt.reset();
    await db.close();
  });

  group('Task 7.6B: Unassigned Traffic Reassignment', () {
    test(
      'Independent connection periods are preserved with distinct period IDs',
      () async {
        final now = DateTime.now();

        // Period 1: Wi-Fi A (10:00 - 11:00), 500 MB, Unassigned
        await sessionsRepo.importPendingSession(
          sourceUuid: 'uuid-p1',
          networkId: null,
          startTime: now.subtract(const Duration(hours: 4)),
          endTime: now.subtract(const Duration(hours: 3)),
          durationSeconds: 3600,
          downloadBytes: 300 * 1024 * 1024,
          uploadBytes: 200 * 1024 * 1024,
          connectionPeriodId: 'period-A',
        );

        // Period 2: Wi-Fi B (12:00 - 13:00), 300 MB, Unassigned
        await sessionsRepo.importPendingSession(
          sourceUuid: 'uuid-p2',
          networkId: null,
          startTime: now.subtract(const Duration(hours: 2)),
          endTime: now.subtract(const Duration(hours: 1)),
          durationSeconds: 3600,
          downloadBytes: 200 * 1024 * 1024,
          uploadBytes: 100 * 1024 * 1024,
          connectionPeriodId: 'period-B',
        );

        // Period 3: Wi-Fi A again (14:00 - 15:00), 700 MB, Unassigned
        await sessionsRepo.importPendingSession(
          sourceUuid: 'uuid-p3',
          networkId: null,
          startTime: now.subtract(const Duration(minutes: 30)),
          endTime: now,
          durationSeconds: 1800,
          downloadBytes: 500 * 1024 * 1024,
          uploadBytes: 200 * 1024 * 1024,
          connectionPeriodId: 'period-C',
        );

        final allSessions = await sessionsRepo.getAllSessions();
        expect(allSessions.length, 3);
        expect(
          allSessions.map((s) => s.connectionPeriodId),
          unorderedEquals(['period-A', 'period-B', 'period-C']),
        );
        expect(allSessions.every((s) => s.networkId == null), isTrue);
      },
    );

    test(
      'Reassign single session to an existing network preserves all measurements',
      () async {
        final dorm = await networksRepo.addNetwork('DormNet');
        final start = DateTime(2026, 11, 18, 10, 0);
        final end = DateTime(2026, 11, 18, 11, 0);

        final session = await sessionsRepo.saveSession(
          networkId: null,
          startTime: start,
          endTime: end,
          durationSeconds: 3600,
          downloadBytes: 1000,
          uploadBytes: 500,
          totalBytes: 1500,
        );

        final opId = await reassignmentRepo.reassignSessions(
          sessionIds: [session.id],
          targetNetworkId: dorm.id,
        );
        expect(opId, isPositive);

        final updated = await sessionsRepo.getSessionById(session.id);
        expect(updated, isNotNull);
        expect(updated!.networkId, dorm.id);
        // Data integrity: measurements and timestamps are 100% untouched
        expect(updated.startTime, start);
        expect(updated.endTime, end);
        expect(updated.durationSeconds, 3600);
        expect(updated.downloadBytes, 1000);
        expect(updated.uploadBytes, 500);
        expect(updated.totalBytes, 1500);
      },
    );

    test(
      'Reassign multiple sessions as one logical operation and Undo restores them',
      () async {
        final campus = await networksRepo.addNetwork('CampusNet');
        final now = DateTime.now();

        final s1 = await sessionsRepo.saveSession(
          networkId: null,
          startTime: now.subtract(const Duration(minutes: 30)),
          endTime: now.subtract(const Duration(minutes: 20)),
          durationSeconds: 600,
          downloadBytes: 100,
          uploadBytes: 50,
        );
        final s2 = await sessionsRepo.saveSession(
          networkId: null,
          startTime: now.subtract(const Duration(minutes: 10)),
          endTime: now,
          durationSeconds: 600,
          downloadBytes: 200,
          uploadBytes: 100,
        );

        // Reassign both together
        final opId = await reassignmentRepo.reassignSessions(
          sessionIds: [s1.id, s2.id],
          targetNetworkId: campus.id,
        );

        var check1 = await sessionsRepo.getSessionById(s1.id);
        var check2 = await sessionsRepo.getSessionById(s2.id);
        expect(check1!.networkId, campus.id);
        expect(check2!.networkId, campus.id);

        // Audit history records this logical operation
        final history = await reassignmentRepo.getHistory();
        expect(history.length, 1);
        expect(history.first.id, opId);
        expect(history.first.targetNetworkId, campus.id);
        expect(history.first.sessionCount, 2);
        expect(history.first.isUndone, isFalse);

        // Undo the operation
        final restoredCount = await reassignmentRepo.undoOperation(opId);
        expect(restoredCount, 2);

        check1 = await sessionsRepo.getSessionById(s1.id);
        check2 = await sessionsRepo.getSessionById(s2.id);
        expect(check1!.networkId, isNull);
        expect(check2!.networkId, isNull);

        // Audit history reflects undone status
        final historyAfterUndo = await reassignmentRepo.getHistory();
        expect(historyAfterUndo.first.isUndone, isTrue);
      },
    );

    test('Reassignment does not duplicate or alter total usage', () async {
      final net = await networksRepo.addNetwork('TargetNet');
      final now = DateTime.now();

      await sessionsRepo.saveSession(
        networkId: null,
        startTime: now,
        endTime: now.add(const Duration(minutes: 5)),
        durationSeconds: 300,
        downloadBytes: 700,
        uploadBytes: 300,
        totalBytes: 1000,
      );

      final before = await analyticsRepo.getUsageOverview();
      expect(before.downloadBytes, 700);
      expect(before.uploadBytes, 300);
      expect(before.totalBytes, 1000);

      final sessions = await sessionsRepo.getAllSessions();
      await reassignmentRepo.reassignSessions(
        sessionIds: [sessions.first.id],
        targetNetworkId: net.id,
      );

      final after = await analyticsRepo.getUsageOverview();
      expect(after.downloadBytes, 700);
      expect(after.uploadBytes, 300);
      expect(after.totalBytes, 1000);
    });

    test('Cannot reassign already assigned sessions', () async {
      final netA = await networksRepo.addNetwork('Net A');
      final netB = await networksRepo.addNetwork('Net B');
      final now = DateTime.now();

      final s = await sessionsRepo.saveSession(
        networkId: netA.id,
        startTime: now,
        endTime: now.add(const Duration(minutes: 5)),
        durationSeconds: 300,
        downloadBytes: 100,
        uploadBytes: 50,
      );

      expect(
        () => reassignmentRepo.reassignSessions(
          sessionIds: [s.id],
          targetNetworkId: netB.id,
        ),
        throwsA(isA<ReassignmentException>()),
      );
    });
  });

  group('Task 7.6C: Usage Analysis & Filters', () {
    test('getUsageAnalysis aggregates matching sessions correctly', () async {
      final dorm = await networksRepo.addNetwork('Dorm');
      final cafe = await networksRepo.addNetwork('Cafe');
      final now = DateTime.now();

      // Dorm session: 1000 DL, 500 UL
      await sessionsRepo.saveSession(
        networkId: dorm.id,
        startTime: now.subtract(const Duration(minutes: 20)),
        endTime: now.subtract(const Duration(minutes: 10)),
        durationSeconds: 600,
        downloadBytes: 1000,
        uploadBytes: 500,
      );

      // Cafe session: 2000 DL, 1000 UL
      await sessionsRepo.saveSession(
        networkId: cafe.id,
        startTime: now.subtract(const Duration(minutes: 10)),
        endTime: now,
        durationSeconds: 600,
        downloadBytes: 2000,
        uploadBytes: 1000,
      );

      // Unassigned session: 500 DL, 200 UL
      await sessionsRepo.saveSession(
        networkId: null,
        startTime: now.subtract(const Duration(minutes: 5)),
        endTime: now,
        durationSeconds: 300,
        downloadBytes: 500,
        uploadBytes: 200,
      );

      // 1. All networks
      final allAnalysis = await analyticsRepo.getUsageAnalysis();
      expect(allAnalysis.sessionCount, 3);
      expect(allAnalysis.downloadBytes, 3500);
      expect(allAnalysis.uploadBytes, 1700);
      expect(allAnalysis.totalBytes, 5200);

      // 2. Specific network (Dorm)
      final dormAnalysis = await analyticsRepo.getUsageAnalysis(
        networkId: dorm.id,
      );
      expect(dormAnalysis.sessionCount, 1);
      expect(dormAnalysis.downloadBytes, 1000);
      expect(dormAnalysis.uploadBytes, 500);
      expect(dormAnalysis.totalBytes, 1500);

      // 3. Unassigned only
      final unassignedAnalysis = await analyticsRepo.getUsageAnalysis(
        unassignedOnly: true,
      );
      expect(unassignedAnalysis.sessionCount, 1);
      expect(unassignedAnalysis.downloadBytes, 500);
      expect(unassignedAnalysis.uploadBytes, 200);
      expect(unassignedAnalysis.totalBytes, 700);
    });

    test('Date range filtering in Usage Analysis', () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 12, 0);
      final lastWeek = now.subtract(const Duration(days: 8));

      // Today session
      await sessionsRepo.saveSession(
        networkId: null,
        startTime: today,
        endTime: today.add(const Duration(minutes: 30)),
        durationSeconds: 1800,
        downloadBytes: 100,
        uploadBytes: 50,
      );

      // Last week session
      await sessionsRepo.saveSession(
        networkId: null,
        startTime: lastWeek,
        endTime: lastWeek.add(const Duration(minutes: 30)),
        durationSeconds: 1800,
        downloadBytes: 200,
        uploadBytes: 100,
      );

      final (startToday, endToday) = const DateFilterValue(
        type: DateFilterType.today,
      ).toDateRange();

      final todayAnalysis = await analyticsRepo.getUsageAnalysis(
        startDate: startToday,
        endDate: endToday,
      );
      expect(todayAnalysis.sessionCount, 1);
      expect(todayAnalysis.totalBytes, 150);
    });
  });

  group('HistoryPage Tabs & Multi-Select Widget Tests', () {
    Widget buildHistoryApp() {
      return MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
        home: HistoryPage(
          networksRepository: networksRepo,
          sessionsRepository: sessionsRepo,
          reassignmentRepository: reassignmentRepo,
        ),
      );
    }

    testWidgets('HistoryPage renders Tabs: Sessions and Usage Analysis', (
      tester,
    ) async {
      await tester.pumpWidget(buildHistoryApp());
      await tester.pumpAndSettle();

      expect(find.text('Sessions'), findsOneWidget);
      expect(find.text('Usage Analysis'), findsOneWidget);

      // Switch to Usage Analysis tab
      await tester.tap(find.text('Usage Analysis'));
      await tester.pumpAndSettle();

      expect(find.byType(UsageAnalysisTab), findsOneWidget);
      expect(find.text('All Networks'), findsOneWidget);
    });

    testWidgets(
      'Unassigned session shows checkbox and allows selection for reassignment',
      (tester) async {
        await networksRepo.addNetwork('Saved DormNet');
        final now = DateTime.now();

        await sessionsRepo.saveSession(
          networkId: null,
          startTime: now,
          endTime: now.add(const Duration(minutes: 5)),
          durationSeconds: 300,
          downloadBytes: 1000,
          uploadBytes: 500,
        );

        await tester.pumpWidget(buildHistoryApp());
        await tester.pumpAndSettle();

        expect(find.byType(SessionCard), findsOneWidget);
        expect(find.byType(Checkbox), findsOneWidget);

        // Tap the checkbox to select
        await tester.tap(find.byType(Checkbox));
        await tester.pumpAndSettle();

        // Multi-select banner appears
        expect(find.text('1 unassigned selected'), findsOneWidget);
        expect(find.text('Reassign'), findsOneWidget);
        expect(find.text('Clear'), findsOneWidget);

        // Tap Clear
        await tester.tap(find.text('Clear'));
        await tester.pumpAndSettle();

        expect(find.text('1 unassigned selected'), findsNothing);
      },
    );

    testWidgets('Undo SnackBar dismisses itself after its duration', (
      tester,
    ) async {
      await networksRepo.addNetwork('Dorm');
      final now = DateTime.now();

      await sessionsRepo.saveSession(
        networkId: null,
        startTime: now,
        endTime: now.add(const Duration(minutes: 2)),
        durationSeconds: 120,
        downloadBytes: 1024,
        uploadBytes: 512,
      );

      await tester.pumpWidget(buildHistoryApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reassign'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm reassignment'));
      await tester.pumpAndSettle();

      // A SnackBar with an action must still auto-dismiss (Flutter persists
      // action SnackBars by default, so the widget opts out explicitly).
      expect(find.text('Undo'), findsOneWidget);
      expect(find.textContaining('Reassigned 1 session'), findsOneWidget);

      // The action stays available just before the 4-second timeout.
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Undo'), findsOneWidget);

      // After the timeout (plus the exit animation) it disappears on its own.
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Undo'), findsNothing);
    });
  });
}
