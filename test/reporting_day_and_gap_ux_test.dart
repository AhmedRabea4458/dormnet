import 'package:drift/drift.dart' hide Column, isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/utils/date_filter.dart';
import 'package:dormnet_mini/core/utils/formatters.dart';
import 'package:dormnet_mini/core/utils/reporting_time.dart';
import 'package:dormnet_mini/features/analytics/data/datasources/analytics_local_datasource.dart';
import 'package:dormnet_mini/features/analytics/data/repositories/analytics_repository_impl.dart';
import 'package:dormnet_mini/features/sessions/domain/entities/session_with_network.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/session_card.dart';
import 'package:dormnet_mini/features/sessions/presentation/widgets/session_details_sheet.dart';
import 'package:dormnet_mini/l10n/generated/app_localizations.dart';

void main() {
  group('REL-04: Africa/Cairo reporting-day consistency (Decision D-08)', () {
    test('winter (EET, UTC+2) midnight boundary splits 21:59 UTC and 22:00 UTC into separate Cairo days', () {
      // 2026-11-20 21:59 UTC = 2026-11-20 23:59 EET
      final justBefore = DateTime.utc(2026, 11, 20, 21, 59, 59, 999);
      // 2026-11-20 22:00 UTC = 2026-11-21 00:00 EET
      final justAfter = DateTime.utc(2026, 11, 20, 22, 0, 0);

      expect(ReportingTime.reportingDay(justBefore), DateTime(2026, 11, 20));
      expect(ReportingTime.reportingDay(justAfter), DateTime(2026, 11, 21));

      expect(AppFormatters.formatDate(justBefore), 'Nov 20, 2026');
      expect(AppFormatters.formatDate(justAfter), 'Nov 21, 2026');
      expect(AppFormatters.formatTime(justAfter), '12:00 AM');
    });

    test('summer DST (EEST, UTC+3) midnight boundary splits 20:59 UTC and 21:00 UTC into separate Cairo days', () {
      // 2026-07-15 20:59 UTC = 2026-07-15 23:59 EEST
      final justBefore = DateTime.utc(2026, 7, 15, 20, 59, 59, 999);
      // 2026-07-15 21:00 UTC = 2026-07-16 00:00 EEST
      final justAfter = DateTime.utc(2026, 7, 15, 21, 0, 0);

      expect(ReportingTime.reportingDay(justBefore), DateTime(2026, 7, 15));
      expect(ReportingTime.reportingDay(justAfter), DateTime(2026, 7, 16));

      expect(AppFormatters.formatDate(justBefore), 'Jul 15, 2026');
      expect(AppFormatters.formatDate(justAfter), 'Jul 16, 2026');
    });

    test('DateFilterValue.today resolves exact Africa/Cairo day bounds independent of reference offset', () {
      // 2026-11-20 22:30 UTC is already 2026-11-21 00:30 in Africa/Cairo.
      final ref = DateTime.utc(2026, 11, 20, 22, 30);
      final (start, end) =
          const DateFilterValue(type: DateFilterType.today).toDateRange(ref);

      expect(start, DateTime.utc(2026, 11, 20, 22, 0, 0, 0));
      expect(end, DateTime.utc(2026, 11, 21, 21, 59, 59, 999));
    });

    test('AnalyticsRepositoryImpl groups daily usage by Africa/Cairo reporting day', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final analytics = AnalyticsRepositoryImpl(
        dataSource: AnalyticsLocalDataSource(db),
      );

      // 2026-11-20 21:30 UTC (23:30 Cairo Nov 20) -> 100 bytes
      await db.into(db.sessions).insert(SessionsCompanion.insert(
            startTime: DateTime.utc(2026, 11, 20, 21, 30),
            endTime: DateTime.utc(2026, 11, 20, 21, 45),
            durationSeconds: 900,
            downloadBytes: 100,
            uploadBytes: 0,
            totalBytes: 100,
          ));

      // 2026-11-20 22:10 UTC (00:10 Cairo Nov 21) -> 250 bytes
      await db.into(db.sessions).insert(SessionsCompanion.insert(
            startTime: DateTime.utc(2026, 11, 20, 22, 10),
            endTime: DateTime.utc(2026, 11, 20, 22, 20),
            durationSeconds: 600,
            downloadBytes: 250,
            uploadBytes: 0,
            totalBytes: 250,
          ));

      final daily = await analytics.getDailyUsage();
      expect(daily.length, 2);
      expect(daily[0].date, DateTime(2026, 11, 20));
      expect(daily[0].totalBytes, 100);
      expect(daily[1].date, DateTime(2026, 11, 21));
      expect(daily[1].totalBytes, 250);

      // Filtering by "Today" at 22:30 UTC (= Nov 21 Cairo) returns only 250 bytes.
      final (start, end) = const DateFilterValue(type: DateFilterType.today)
          .toDateRange(DateTime.utc(2026, 11, 20, 22, 30));
      final analysis = await analytics.getUsageAnalysis(
        startDate: start,
        endDate: end,
      );
      expect(analysis.sessionCount, 1);
      expect(analysis.totalBytes, 250);
    });
  });

  group('REL-05: Gap visibility & record-type UX', () {
    Widget wrap(Widget child) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        );

    Session makeSession({
      int id = 1,
      String recordType = 'measured',
      int durationSeconds = 120,
      int downloadBytes = 1024,
      int uploadBytes = 512,
      String? sourceUuid,
      bool hasExactTimestamps = true,
    }) {
      final start = DateTime.utc(2026, 11, 20, 12, 0);
      return Session(
        id: id,
        networkId: null,
        startTime: start,
        endTime: start.add(Duration(seconds: durationSeconds)),
        durationSeconds: durationSeconds,
        downloadBytes: downloadBytes,
        uploadBytes: uploadBytes,
        totalBytes: downloadBytes + uploadBytes,
        sourceUuid: sourceUuid,
        connectionPeriodId: null,
        recordType: recordType,
        notes: null,
        hasExactTimestamps: hasExactTimestamps,
      );
    }

    testWidgets('SessionCard distinguishes Measured, Recovered, and Manual badges', (tester) async {
      await tester.pumpWidget(wrap(Column(
        children: [
          SessionCard(
            item: SessionWithNetwork(session: makeSession(id: 1, recordType: 'measured')),
            onTap: () {},
          ),
          SessionCard(
            item: SessionWithNetwork(
              session: makeSession(
                id: 2,
                recordType: 'recovered',
                sourceUuid: 'u1_recovered',
              ),
            ),
            onTap: () {},
          ),
          SessionCard(
            item: SessionWithNetwork(
              session: makeSession(
                id: 3,
                recordType: 'manual',
                hasExactTimestamps: false,
                durationSeconds: 0,
              ),
            ),
            onTap: () {},
          ),
        ],
      )));

      expect(find.text('Measured'), findsOneWidget);
      expect(find.text('Recovered'), findsOneWidget);
      expect(find.text('Manual'), findsOneWidget);
    });

    testWidgets('Measured session with 0s duration shows Unknown instead of 00:00', (tester) async {
      await tester.pumpWidget(wrap(
        SessionCard(
          item: SessionWithNetwork(
            session: makeSession(durationSeconds: 0),
          ),
          onTap: () {},
        ),
      ));

      expect(find.text('Unknown'), findsOneWidget);
      expect(find.text('00:00'), findsNothing);
    });

    testWidgets('SessionDetailsSheet shows honest interruption notice for recovered record', (tester) async {
      await tester.pumpWidget(wrap(
        SingleChildScrollView(
          child: SessionDetailsSheet(
            item: SessionWithNetwork(
              session: makeSession(
                recordType: 'recovered',
                sourceUuid: 'gap_recovered',
                durationSeconds: 0,
              ),
            ),
          ),
        ),
      ));

      expect(
        find.textContaining('Recovered across an unexpected monitoring interruption'),
        findsOneWidget,
      );
      expect(find.text('Unknown duration'), findsOneWidget);
    });
  });
}
