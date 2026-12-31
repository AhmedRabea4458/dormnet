import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/services/wifi_traffic_service.dart';
import 'package:dormnet_mini/core/utils/date_filter.dart';
import 'package:dormnet_mini/app/pages/history_page.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_local_datasource.dart';
import 'package:dormnet_mini/features/networks/data/datasources/networks_native_datasource.dart';
import 'package:dormnet_mini/features/networks/data/repositories/networks_repository.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_local_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/session_card.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/session_details_sheet.dart';
import 'package:dormnet_mini/main.dart';

void main() {
  late AppDatabase db;
  late NetworksRepository networksRepo;
  late SessionsRepository sessionsRepo;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    networksRepo = NetworksRepository(
      NetworksLocalDataSource(db),
      NetworksNativeDataSource(WifiTrafficService()),
    );
    sessionsRepo = SessionsRepository(
      localDataSource: SessionsLocalDataSource(db),
    );
  });

  tearDown(() async {
    await db.close();
  });

  Widget createHistoryWidget() {
    return MaterialApp(
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo),
      home: HistoryPage(
        networksRepository: networksRepo,
        sessionsRepository: sessionsRepo,
      ),
    );
  }

  group('Phase 5 — History Screen Tests', () {
    testWidgets('1. History displays saved sessions', (tester) async {
      final net = await networksRepo.addNetwork('Dorm WiFi');
      final now = DateTime.now();

      await sessionsRepo.saveSession(
        networkId: net.id,
        startTime: now.subtract(const Duration(minutes: 15)),
        endTime: now,
        durationSeconds: 900,
        downloadBytes: 15 * 1024 * 1024,
        uploadBytes: 5 * 1024 * 1024,
      );

      await tester.pumpWidget(createHistoryWidget());
      await tester.pumpAndSettle();

      expect(find.byType(SessionCard), findsOneWidget);
      expect(find.text('Dorm WiFi'), findsWidgets);
      expect(find.text('15.00 MB'), findsOneWidget);
      expect(find.text('5.00 MB'), findsOneWidget);
      expect(find.text('20.00 MB'), findsOneWidget);
    });

    testWidgets('2. Sessions appear newest first', (tester) async {
      final net = await networksRepo.addNetwork('Campus Net');
      final now = DateTime.now();

      // Older session
      await sessionsRepo.saveSession(
        networkId: net.id,
        startTime: now.subtract(const Duration(hours: 4)),
        endTime: now.subtract(const Duration(hours: 3)),
        durationSeconds: 3600,
        downloadBytes: 100,
        uploadBytes: 50,
      );

      // Newer session
      await sessionsRepo.saveSession(
        networkId: net.id,
        startTime: now.subtract(const Duration(hours: 1)),
        endTime: now,
        durationSeconds: 3600,
        downloadBytes: 999,
        uploadBytes: 888,
      );

      await tester.pumpWidget(createHistoryWidget());
      await tester.pumpAndSettle();

      final cards = tester.widgetList<SessionCard>(find.byType(SessionCard)).toList();
      expect(cards.length, 2);
      expect(cards.first.item.session.downloadBytes, 999);
      expect(cards.last.item.session.downloadBytes, 100);
    });

    testWidgets('3. Network filter works', (tester) async {
      final dorm = await networksRepo.addNetwork('Dorm Net');
      final library = await networksRepo.addNetwork('Library Net');
      final now = DateTime.now();

      await sessionsRepo.saveSession(
        networkId: dorm.id,
        startTime: now.subtract(const Duration(minutes: 30)),
        endTime: now.subtract(const Duration(minutes: 20)),
        durationSeconds: 600,
        downloadBytes: 100,
        uploadBytes: 50,
      );

      await sessionsRepo.saveSession(
        networkId: library.id,
        startTime: now.subtract(const Duration(minutes: 10)),
        endTime: now,
        durationSeconds: 600,
        downloadBytes: 200,
        uploadBytes: 100,
      );

      await tester.pumpWidget(createHistoryWidget());
      await tester.pumpAndSettle();

      expect(find.byType(SessionCard), findsNWidgets(2));

      // Filter by Dorm Net
      await tester.tap(find.text('All Networks'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Dorm Net').last);
      await tester.pumpAndSettle();

      expect(find.byType(SessionCard), findsOneWidget);
      expect(find.text('100 B'), findsOneWidget);
      expect(find.text('200 B'), findsNothing);
    });

    testWidgets('4. Date filter works', (tester) async {
      final net = await networksRepo.addNetwork('Home WiFi');
      final now = DateTime.now();

      // Today session
      await sessionsRepo.saveSession(
        networkId: net.id,
        startTime: now.subtract(const Duration(minutes: 5)),
        endTime: now,
        durationSeconds: 300,
        downloadBytes: 500,
        uploadBytes: 100,
      );

      // Session 10 days ago
      final tenDaysAgo = now.subtract(const Duration(days: 10));
      await sessionsRepo.saveSession(
        networkId: net.id,
        startTime: tenDaysAgo,
        endTime: tenDaysAgo.add(const Duration(minutes: 5)),
        durationSeconds: 300,
        downloadBytes: 900,
        uploadBytes: 200,
      );

      await tester.pumpWidget(createHistoryWidget());
      await tester.pumpAndSettle();

      expect(find.byType(SessionCard), findsNWidgets(2));

      // Select "Today" filter
      await tester.tap(find.text('All Time'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Today').last);
      await tester.pumpAndSettle();

      expect(find.byType(SessionCard), findsOneWidget);
      expect(find.text('500 B'), findsOneWidget);
      expect(find.text('900 B'), findsNothing);
    });

    testWidgets('5. Network and date filters work together', (tester) async {
      final netA = await networksRepo.addNetwork('Net A');
      final netB = await networksRepo.addNetwork('Net B');
      final now = DateTime.now();
      final oldDate = now.subtract(const Duration(days: 8));

      // Net A, Today
      await sessionsRepo.saveSession(
        networkId: netA.id,
        startTime: now.subtract(const Duration(minutes: 10)),
        endTime: now,
        durationSeconds: 600,
        downloadBytes: 100,
        uploadBytes: 10,
        totalBytes: 110,
      );

      // Net A, 8 days ago
      await sessionsRepo.saveSession(
        networkId: netA.id,
        startTime: oldDate,
        endTime: oldDate.add(const Duration(minutes: 10)),
        durationSeconds: 600,
        downloadBytes: 200,
        uploadBytes: 20,
        totalBytes: 220,
      );

      // Net B, Today
      await sessionsRepo.saveSession(
        networkId: netB.id,
        startTime: now.subtract(const Duration(minutes: 5)),
        endTime: now,
        durationSeconds: 300,
        downloadBytes: 300,
        uploadBytes: 30,
        totalBytes: 330,
      );

      await tester.pumpWidget(createHistoryWidget());
      await tester.pumpAndSettle();
      expect(find.byType(SessionCard), findsNWidgets(3));

      // Select Network A
      await tester.tap(find.text('All Networks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Net A').last);
      await tester.pumpAndSettle();

      // Select Date Filter: Today
      await tester.tap(find.text('All Time'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Today').last);
      await tester.pumpAndSettle();

      // Only Net A, Today should remain
      expect(find.byType(SessionCard), findsOneWidget);
      expect(find.text('100 B'), findsOneWidget);
      expect(find.text('200 B'), findsNothing);
      expect(find.text('300 B'), findsNothing);
    });

    test('6. Custom date range validation', () {
      final now = DateTime.now();

      // Invalid: start after end
      final invalidFilter = DateFilterValue(
        type: DateFilterType.custom,
        customStart: now,
        customEnd: now.subtract(const Duration(days: 2)),
      );

      expect(
        () => invalidFilter.toDateRange(),
        throwsA(isA<ArgumentError>()),
      );

      // Valid range
      final validFilter = DateFilterValue(
        type: DateFilterType.custom,
        customStart: DateTime(2026, 11, 1),
        customEnd: DateTime(2026, 11, 10),
      );

      final (start, end) = validFilter.toDateRange();
      expect(start, DateTime(2026, 11, 1, 0, 0, 0));
      expect(end, DateTime(2026, 11, 10, 23, 59, 59, 999));
    });

    testWidgets('7. Empty state when no sessions exist', (tester) async {
      await tester.pumpWidget(createHistoryWidget());
      await tester.pumpAndSettle();

      expect(find.text('No sessions recorded yet'), findsOneWidget);
      expect(find.byType(SessionCard), findsNothing);
    });

    testWidgets('8. Empty state when filters return no results and reset works',
        (tester) async {
      final netA = await networksRepo.addNetwork('Active Net');
      await networksRepo.addNetwork('Empty Net');
      final now = DateTime.now();

      await sessionsRepo.saveSession(
        networkId: netA.id,
        startTime: now,
        endTime: now.add(const Duration(minutes: 5)),
        durationSeconds: 300,
        downloadBytes: 100,
        uploadBytes: 50,
      );

      await tester.pumpWidget(createHistoryWidget());
      await tester.pumpAndSettle();

      expect(find.byType(SessionCard), findsOneWidget);

      // Select Empty Net
      await tester.tap(find.text('All Networks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Empty Net').last);
      await tester.pumpAndSettle();

      expect(find.text('No sessions match your filters'), findsOneWidget);
      expect(find.byType(SessionCard), findsNothing);

      // Tap Reset Filters
      await tester.tap(find.text('Reset Filters'));
      await tester.pumpAndSettle();

      expect(find.byType(SessionCard), findsOneWidget);
    });

    testWidgets('9. Session details display correct values', (tester) async {
      final net = await networksRepo.addNetwork('Detailed Net');
      final start = DateTime(2026, 11, 13, 14, 0, 0);
      final end = DateTime(2026, 11, 13, 14, 30, 0);

      await sessionsRepo.saveSession(
        networkId: net.id,
        startTime: start,
        endTime: end,
        durationSeconds: 1800,
        downloadBytes: 10485760, // 10 MB
        uploadBytes: 5242880, // 5 MB
        totalBytes: 15728640,
      );

      await tester.pumpWidget(createHistoryWidget());
      await tester.pumpAndSettle();

      // Tap session card to open details sheet
      await tester.tap(find.byType(SessionCard));
      await tester.pumpAndSettle();

      expect(find.byType(SessionDetailsSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SessionDetailsSheet),
          matching: find.text('10.00 MB'),
        ),
        findsOneWidget,
      );
      expect(find.text('10485760 bytes'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SessionDetailsSheet),
          matching: find.text('5.00 MB'),
        ),
        findsOneWidget,
      );
      expect(find.text('5242880 bytes'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SessionDetailsSheet),
          matching: find.text('15.00 MB'),
        ),
        findsOneWidget,
      );
      expect(find.text('15728640 bytes'), findsOneWidget);
      expect(find.text('30:00'), findsWidgets); // 30 mins duration

      // Close sheet
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      expect(find.byType(SessionDetailsSheet), findsNothing);
    });

    testWidgets('10. Deleted/unknown network fallback label', (tester) async {
      final now = DateTime.now();

      // Session with unresolved networkId (e.g. deleted/unknown network)
      await db.customStatement('PRAGMA foreign_keys = OFF;');
      await sessionsRepo.saveSession(
        networkId: 9999,
        startTime: now,
        endTime: now.add(const Duration(minutes: 1)),
        durationSeconds: 60,
        downloadBytes: 500,
        uploadBytes: 250,
      );
      await db.customStatement('PRAGMA foreign_keys = ON;');

      await tester.pumpWidget(createHistoryWidget());
      await tester.pumpAndSettle();

      expect(find.byType(SessionCard), findsOneWidget);
      expect(find.text('Unknown Network'), findsOneWidget);

      // Open details
      await tester.tap(find.byType(SessionCard));
      await tester.pumpAndSettle();

      expect(find.text('Unknown Network'), findsWidgets);
    });

    testWidgets('11. Unassigned session displays Unassigned label', (tester) async {
      final now = DateTime.now();

      // Session with null networkId (Unassigned)
      await sessionsRepo.saveSession(
        networkId: null,
        startTime: now,
        endTime: now.add(const Duration(minutes: 1)),
        durationSeconds: 60,
        downloadBytes: 500,
        uploadBytes: 250,
      );

      await tester.pumpWidget(createHistoryWidget());
      await tester.pumpAndSettle();

      expect(find.byType(SessionCard), findsOneWidget);
      expect(find.text('Unassigned'), findsOneWidget);

      // Open details
      await tester.tap(find.byType(SessionCard));
      await tester.pumpAndSettle();

      expect(find.text('Unassigned'), findsWidgets);
    });

    testWidgets('AppShell navigation between Dashboard and History works',
        (tester) async {
      await tester.pumpWidget(
        DormNetApp(
          networksRepository: networksRepo,
          sessionsRepository: sessionsRepo,
        ),
      );
      await tester.pumpAndSettle();

      // Verify on Dashboard
      expect(find.text('DormNet Mini'), findsOneWidget);
      expect(find.text('Session network'), findsOneWidget);

      // Tap History in NavigationBar
      await tester.tap(find.byIcon(Icons.history_outlined));
      await tester.pumpAndSettle();

      // Verify on History
      expect(find.text('Session History'), findsOneWidget);
      expect(find.text('No sessions recorded yet'), findsOneWidget);

      // Tap Dashboard in NavigationBar
      await tester.tap(find.byIcon(Icons.dashboard_outlined));
      await tester.pumpAndSettle();

      // Verify back on Dashboard
      expect(find.text('Session network'), findsOneWidget);
    });
  });
}
