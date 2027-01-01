import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/database/app_database.dart';
import 'package:dormnet_mini/core/services/wifi_traffic_service.dart';
import 'package:dormnet_mini/features/monitoring/data/datasources/monitoring_native_data_source.dart';
import 'package:dormnet_mini/features/monitoring/data/repositories/monitoring_repository_impl.dart';
import 'package:dormnet_mini/features/monitoring/domain/entities/active_session_state.dart';
import 'package:dormnet_mini/features/monitoring/presentation/cubit/monitoring_cubit.dart';
import 'package:dormnet_mini/features/monitoring/presentation/cubit/monitoring_state.dart';
import 'package:dormnet_mini/features/monitoring/presentation/widgets/current_session_card.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_local_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/datasources/sessions_native_datasource.dart';
import 'package:dormnet_mini/features/sessions/data/repositories/sessions_repository.dart';
import 'package:dormnet_mini/l10n/generated/app_localizations.dart';

import 'support/fake_monitoring_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WifiTrafficService.getSnapshot availability contract', () {
    const channel = MethodChannel('com.dormnet/device');
    final service = WifiTrafficService();

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    void stub(Future<Object?>? Function(MethodCall call) handler) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, handler);
    }

    test('valid zero-byte reading remains available', () async {
      stub((_) async => {
            'downloadBytes': 0,
            'uploadBytes': 0,
            'available': true,
          });

      final snap = await service.getSnapshot();
      expect(snap.available, isTrue);
      expect(snap.downloadBytes, 0);
      expect(snap.uploadBytes, 0);
    });

    test('unsupported / API < 31 reading surfaces available=false', () async {
      stub((_) async => {
            'downloadBytes': 0,
            'uploadBytes': 0,
            'available': false,
            'unavailableReason': 'api_unsupported',
          });

      final snap = await service.getSnapshot();
      expect(snap.available, isFalse);
      expect(snap.downloadBytes, 0);
      expect(snap.uploadBytes, 0);
    });

    test('negative or missing counters degrade to available=false', () async {
      stub((_) async => {
            'downloadBytes': -1,
            'uploadBytes': 100,
            'available': true,
          });
      expect((await service.getSnapshot()).available, isFalse);

      stub((_) async => {
            'downloadBytes': null,
            'uploadBytes': 100,
            'available': true,
          });
      expect((await service.getSnapshot()).available, isFalse);
    });
  });

  group('MonitoringCubit & baseline safety with unavailable counters', () {
    late AppDatabase db;
    late FakeMonitoringService fake;
    late MonitoringCubit cubit;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      fake = FakeMonitoringService();
      final sessionsRepo = SessionsRepository(
        localDataSource: SessionsLocalDataSource(db),
        nativeDataSource: SessionsNativeDataSource(fake),
      );
      cubit = MonitoringCubit(
        repository: MonitoringRepositoryImpl(
          dataSource: MonitoringDataSourceImpl(wifiTrafficService: fake),
        ),
        sessionsRepository: sessionsRepo,
      );
      addTearDown(cubit.close);
    });

    tearDown(() async {
      await db.close();
    });

    test('valid zero-byte snapshot keeps isMeasurementUnavailable false', () async {
      fake.wlanRxBytes = 0;
      fake.wlanTxBytes = 0;
      fake.countersAvailable = true;
      fake.setWifi(connected: true, ssid: 'DormNet');

      await cubit.startMonitoring();

      expect(cubit.state.snapshot?.available, isTrue);
      expect(cubit.state.isMeasurementUnavailable, isFalse);
    });

    test('unavailable counters surface isMeasurementUnavailable=true', () async {
      fake.countersAvailable = false;
      fake.setWifi(connected: true, ssid: 'DormNet');

      await cubit.startMonitoring();

      expect(cubit.state.snapshot?.available, isFalse);
      expect(cubit.state.isMeasurementUnavailable, isTrue);
    });

    test('getSnapshot failure emits unavailable snapshot', () async {
      fake.countersAvailable = true;
      fake.setWifi(connected: true, ssid: 'DormNet');
      await cubit.startMonitoring();
      expect(cubit.state.isMeasurementUnavailable, isFalse);

      fake.failGetSnapshot = true;
      await cubit.refresh();

      expect(cubit.state.snapshot?.available, isFalse);
      expect(cubit.state.isMeasurementUnavailable, isTrue);
    });

    test('invalid reading followed by valid reading sets fresh baseline without fabricating delta', () async {
      fake.countersAvailable = false;
      fake.setWifi(connected: true, ssid: 'DormNet');
      await cubit.startMonitoring();

      // Counters unavailable during this sample: nothing accumulated.
      fake.addTraffic(download: 50000, upload: 20000);
      expect(fake.session!.accumulatedDownload, 0);
      expect(fake.session!.accumulatedUpload, 0);

      // Valid reading resumes: first sample only establishes a fresh baseline.
      fake.countersAvailable = true;
      fake.addTraffic(download: 10000, upload: 5000);
      expect(fake.session!.accumulatedDownload, 0);
      expect(fake.session!.accumulatedUpload, 0);

      // Subsequent valid reading accumulates only its own delta.
      fake.addTraffic(download: 1200, upload: 300);
      expect(fake.session!.accumulatedDownload, 1200);
      expect(fake.session!.accumulatedUpload, 300);
    });
  });

  group('CurrentSessionCard availability display', () {
    Widget wrap(Widget child) => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: child),
        );

    testWidgets('idle state shows dashes', (tester) async {
      await tester.pumpWidget(wrap(
        CurrentSessionCard(
          status: MonitoringStatus.inactive,
          isBusy: false,
          isStarting: false,
          isStopping: false,
          wifiConnected: true,
          ssid: 'DormNet',
          assignedNetworkName: null,
          isUnassigned: false,
          activeSession: null,
          elapsed: Duration.zero,
          measurementAvailable: false,
          onStart: () {},
          onStop: () {},
        ),
      ));

      expect(find.text('0 B'), findsNothing);
      expect(find.text('Unavailable'), findsNothing);
      expect(find.text('—'), findsWidgets);
    });

    testWidgets('active valid zero-byte reading shows 0 B and no warning', (tester) async {
      await tester.pumpWidget(wrap(
        CurrentSessionCard(
          status: MonitoringStatus.active,
          isBusy: false,
          isStarting: false,
          isStopping: false,
          wifiConnected: true,
          ssid: 'DormNet',
          assignedNetworkName: 'DormNet',
          isUnassigned: false,
          activeSession: ActiveSessionState(
            uuid: 'u-zero',
            startTime: DateTime.now(),
            accumulatedDownload: 0,
            accumulatedUpload: 0,
          ),
          elapsed: const Duration(seconds: 5),
          measurementAvailable: true,
          onStart: () {},
          onStop: () {},
        ),
      ));

      expect(find.text('0 B'), findsWidgets);
      expect(find.text('Unavailable'), findsNothing);
      expect(
        find.text('Traffic measurement unavailable on this device or Android version'),
        findsNothing,
      );
    });

    testWidgets('active unavailable reading with zero bytes shows Unavailable instead of 0 B', (tester) async {
      await tester.pumpWidget(wrap(
        CurrentSessionCard(
          status: MonitoringStatus.active,
          isBusy: false,
          isStarting: false,
          isStopping: false,
          wifiConnected: true,
          ssid: 'DormNet',
          assignedNetworkName: 'DormNet',
          isUnassigned: false,
          activeSession: ActiveSessionState(
            uuid: 'u-unavail',
            startTime: DateTime.now(),
            accumulatedDownload: 0,
            accumulatedUpload: 0,
          ),
          elapsed: const Duration(seconds: 5),
          measurementAvailable: false,
          onStart: () {},
          onStop: () {},
        ),
      ));

      expect(find.text('0 B'), findsNothing);
      expect(find.text('Unavailable'), findsWidgets);
      expect(
        find.text('Traffic measurement unavailable on this device or Android version'),
        findsOneWidget,
      );
    });

    testWidgets('active unavailable reading with confirmed bytes shows Last measured badge', (tester) async {
      await tester.pumpWidget(wrap(
        CurrentSessionCard(
          status: MonitoringStatus.active,
          isBusy: false,
          isStarting: false,
          isStopping: false,
          wifiConnected: true,
          ssid: 'DormNet',
          assignedNetworkName: 'DormNet',
          isUnassigned: false,
          activeSession: ActiveSessionState(
            uuid: 'u-partial',
            startTime: DateTime.now(),
            accumulatedDownload: 1024,
            accumulatedUpload: 512,
          ),
          elapsed: const Duration(seconds: 10),
          measurementAvailable: false,
          onStart: () {},
          onStop: () {},
        ),
      ));

      expect(find.text('Last measured'), findsOneWidget);
      expect(
        find.text('Traffic measurement unavailable on this device or Android version'),
        findsOneWidget,
      );
      expect(find.text('Unavailable'), findsNothing);
    });
  });
}
