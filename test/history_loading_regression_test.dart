import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/app/pages/history_page.dart';
import 'package:dormnet_mini/app/service_locator.dart';
import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';
import 'package:dormnet_mini/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:dormnet_mini/features/analytics/domain/repositories/analytics_repository.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_local_datasource.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_native_datasource.dart';
import 'package:dormnet_mini/features/networks/data/repositories/networks_repository.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_local_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_native_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/reassignment_repository.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';
import 'package:dormnet_mini/features/sessions/presentation/cubit/sessions_cubit.dart';
import 'package:dormnet_mini/features/sessions/presentation/cubit/sessions_state.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/session_card.dart';
import 'package:dormnet_mini/l10n/generated/app_localizations.dart';

import 'support/fake_monitoring_service.dart';

class _FlakySessionsRepository extends SessionsRepository {
  final Future<List<SessionWithNetwork>> Function({
    int? networkId,
    DateTime? startDate,
    DateTime? endDate,
    bool unassignedOnly,
  })? onGetSessions;

  _FlakySessionsRepository({
    required super.localDataSource,
    required super.nativeDataSource,
    this.onGetSessions,
  });

  @override
  Future<List<SessionWithNetwork>> getSessionsWithNetworks({
    int? networkId,
    DateTime? startDate,
    DateTime? endDate,
    bool unassignedOnly = false,
  }) {
    if (onGetSessions != null) {
      return onGetSessions!(
        networkId: networkId,
        startDate: startDate,
        endDate: endDate,
        unassignedOnly: unassignedOnly,
      );
    }
    return super.getSessionsWithNetworks(
      networkId: networkId,
      startDate: startDate,
      endDate: endDate,
      unassignedOnly: unassignedOnly,
    );
  }
}

class _FlakyNetworksRepository extends NetworksRepository {
  bool failNext = false;

  _FlakyNetworksRepository(
    super.localDataSource,
    super.nativeDataSource,
  );

  @override
  Future<List<Network>> getAllNetworks() {
    if (failNext) {
      failNext = false;
      return Future.error(StateError('transient networks read failure'));
    }
    return super.getAllNetworks();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('com.dormnet/device');

  late AppDatabase db;
  late SessionsLocalDataSource sessionsLocal;
  late _FlakyNetworksRepository networksRepo;
  late ReassignmentRepository reassignmentRepo;
  late AnalyticsRepositoryImpl analyticsRepo;
  late FakeMonitoringService fakeService;

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'getPendingSessions' ? '[]' : null,
    );
    db = AppDatabase(NativeDatabase.memory());
    sessionsLocal = SessionsLocalDataSource(db);
    fakeService = FakeMonitoringService();
    networksRepo = _FlakyNetworksRepository(
      NetworksLocalDataSource(db),
      NetworksNativeDataSource(fakeService),
    );
    reassignmentRepo = ReassignmentRepository(localDataSource: sessionsLocal);
    analyticsRepo = AnalyticsRepositoryImpl(
      dataSource: AnalyticsLocalDataSource(db),
    );
    getIt.registerSingleton<AnalyticsRepository>(analyticsRepo);
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    await getIt.reset();
    await db.close();
  });

  Widget buildPage(SessionsRepository sessionsRepo) {
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: HistoryPage(
        sessionsRepository: sessionsRepo,
        networksRepository: networksRepo,
        reassignmentRepository: reassignmentRepo,
      ),
    );
  }

  testWidgets('loads Measured, Recovered, and Manual sessions without error',
      (tester) async {
    final repo = SessionsRepository(
      localDataSource: sessionsLocal,
      nativeDataSource: SessionsNativeDataSource(fakeService),
    );
    final home = await networksRepo.addNetwork('Home');
    final now = DateTime.now();

    await repo.saveSession(
      networkId: home.id,
      startTime: now.subtract(const Duration(hours: 2)),
      endTime: now.subtract(const Duration(hours: 1)),
      durationSeconds: 3600,
      downloadBytes: 10 * 1024 * 1024,
      uploadBytes: 2 * 1024 * 1024,
    );
    await repo.importPendingSession(
      sourceUuid: 'u1_recovered',
      networkId: null,
      startTime: now.subtract(const Duration(minutes: 40)),
      endTime: now.subtract(const Duration(minutes: 20)),
      durationSeconds: 1200,
      downloadBytes: 5 * 1024 * 1024,
      uploadBytes: 1 * 1024 * 1024,
    );
    await repo.createManualEntry(
      date: now,
      downloadBytes: 8 * 1024 * 1024,
      uploadBytes: 2 * 1024 * 1024,
      networkId: home.id,
    );

    await tester.pumpWidget(buildPage(repo));
    await tester.pumpAndSettle();

    expect(
      find.text('Failed to load sessions. Pull down to retry.'),
      findsNothing,
    );
    expect(find.byType(SessionCard), findsNWidgets(3));
    expect(find.text('Measured'), findsOneWidget);
    expect(find.text('Recovered'), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);
  });

  testWidgets('displays error state with diagnostic detail and recovers on Retry',
      (tester) async {
    final home = await networksRepo.addNetwork('Home');
    networksRepo.failNext = true;

    final baseRepo = SessionsRepository(
      localDataSource: sessionsLocal,
      nativeDataSource: SessionsNativeDataSource(fakeService),
    );
    await baseRepo.saveSession(
      networkId: home.id,
      startTime: DateTime.now().subtract(const Duration(minutes: 10)),
      endTime: DateTime.now(),
      durationSeconds: 600,
      downloadBytes: 2048,
      uploadBytes: 1024,
    );

    var fail = true;
    final repo = _FlakySessionsRepository(
      localDataSource: sessionsLocal,
      nativeDataSource: SessionsNativeDataSource(fakeService),
      onGetSessions: ({networkId, startDate, endDate, unassignedOnly = false}) {
        if (fail) {
          return Future.error(StateError('SQLite read failed'));
        }
        return baseRepo.getSessionsWithNetworks(
          networkId: networkId,
          startDate: startDate,
          endDate: endDate,
          unassignedOnly: unassignedOnly,
        );
      },
    );

    await tester.pumpWidget(buildPage(repo));
    await tester.pumpAndSettle();

    // Error state shown — NEVER replaced with empty state.
    expect(
      find.text('Failed to load sessions. Pull down to retry.'),
      findsOneWidget,
    );
    expect(find.textContaining('SQLite read failed'), findsOneWidget);
    expect(find.text('No sessions recorded yet'), findsNothing);

    // Clear fault and tap Retry -> reloads BOTH networks and sessions.
    fail = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(
      find.text('Failed to load sessions. Pull down to retry.'),
      findsNothing,
    );
    expect(find.byType(SessionCard), findsOneWidget);

    // Network filter dropdown is populated after retry.
    await tester.tap(find.text('All Networks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home').last);
    await tester.pumpAndSettle();
    expect(find.byType(SessionCard), findsOneWidget);
  });

  testWidgets('pull-to-refresh works directly on error state', (tester) async {
    final baseRepo = SessionsRepository(
      localDataSource: sessionsLocal,
      nativeDataSource: SessionsNativeDataSource(fakeService),
    );

    var fail = true;
    final repo = _FlakySessionsRepository(
      localDataSource: sessionsLocal,
      nativeDataSource: SessionsNativeDataSource(fakeService),
      onGetSessions: ({networkId, startDate, endDate, unassignedOnly = false}) {
        if (fail) {
          return Future.error(StateError('temporary io error'));
        }
        return baseRepo.getSessionsWithNetworks(
          networkId: networkId,
          startDate: startDate,
          endDate: endDate,
          unassignedOnly: unassignedOnly,
        );
      },
    );

    await tester.pumpWidget(buildPage(repo));
    await tester.pumpAndSettle();

    expect(
      find.text('Failed to load sessions. Pull down to retry.'),
      findsOneWidget,
    );

    fail = false;
    await tester.drag(
      find.text('Failed to load sessions. Pull down to retry.'),
      const Offset(0, 300),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(
      find.text('Failed to load sessions. Pull down to retry.'),
      findsNothing,
    );
    expect(find.text('No sessions recorded yet'), findsOneWidget);
  });

  testWidgets('switching Sessions <-> Usage Analysis keeps History loaded',
      (tester) async {
    final repo = SessionsRepository(
      localDataSource: sessionsLocal,
      nativeDataSource: SessionsNativeDataSource(fakeService),
    );
    await repo.saveSession(
      networkId: null,
      startTime: DateTime.now().subtract(const Duration(minutes: 5)),
      endTime: DateTime.now(),
      durationSeconds: 300,
      downloadBytes: 4096,
      uploadBytes: 1024,
    );

    await tester.pumpWidget(buildPage(repo));
    await tester.pumpAndSettle();
    expect(find.byType(SessionCard), findsOneWidget);

    await tester.tap(find.text('Usage Analysis'));
    await tester.pumpAndSettle();
    expect(find.text('Daily Usage'), findsOneWidget);

    await tester.tap(find.text('Sessions'));
    await tester.pumpAndSettle();
    expect(find.byType(SessionCard), findsOneWidget);
    expect(
      find.text('Failed to load sessions. Pull down to retry.'),
      findsNothing,
    );
  });

  test('stale out-of-order fetch cannot overwrite newer filter results',
      () async {
    final first = Completer<List<SessionWithNetwork>>();
    final second = Completer<List<SessionWithNetwork>>();
    var callCount = 0;

    final repo = _FlakySessionsRepository(
      localDataSource: sessionsLocal,
      nativeDataSource: SessionsNativeDataSource(fakeService),
      onGetSessions: ({networkId, startDate, endDate, unassignedOnly = false}) {
        callCount++;
        return callCount == 1 ? first.future : second.future;
      },
    );

    final cubit = SessionsCubit(
      sessionsRepository: repo,
      networksRepository: networksRepo,
      reassignmentRepository: reassignmentRepo,
    );
    addTearDown(cubit.close);

    final f1 = cubit.fetch();
    await Future<void>.delayed(Duration.zero);
    final f2 = cubit.changeNetworkFilter(SessionsState.unassignedNetworkValue);
    await Future<void>.delayed(Duration.zero);

    final newerSession = SessionWithNetwork(
      session: Session(
        id: 2,
        networkId: null,
        startTime: DateTime.now(),
        endTime: DateTime.now(),
        durationSeconds: 10,
        downloadBytes: 200,
        uploadBytes: 0,
        totalBytes: 200,
        sourceUuid: null,
        connectionPeriodId: null,
        recordType: 'measured',
        notes: null,
        hasExactTimestamps: true,
      ),
    );
    second.complete([newerSession]);
    await f2;

    // Now the older fetch fails — it must be ignored completely.
    first.completeError(StateError('stale error'));
    await f1;

    expect(cubit.state.errorMessage, isNull);
    expect(cubit.state.sessions.map((s) => s.session.id), [2]);
  });
}
