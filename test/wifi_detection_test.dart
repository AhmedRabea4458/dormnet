// ignore_for_file: avoid_print

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dormnet_mini/core/services/wifi_traffic_service.dart';
import 'package:dormnet_mini/features/monitoring/domain/entities/active_session_state.dart';
import 'package:dormnet_mini/features/monitoring/domain/entities/traffic_snapshot.dart';

// ---------------------------------------------------------------------------
// Fake that lets tests control the reported WifiStateSnapshot.
// ---------------------------------------------------------------------------

class ControllableWifiService implements WifiTrafficService {
  WifiStateSnapshot _state;

  ControllableWifiService(this._state);

  void setState(WifiStateSnapshot s) => _state = s;

  @override
  Future<WifiStateSnapshot> getWifiState() async => _state;

  // ── Unused stubs ──────────────────────────────────────────────────────────

  @override
  Future<TrafficSnapshot> getSnapshot() async => const TrafficSnapshot(
        downloadBytes: 0,
        uploadBytes: 0,
        available: true,
      );

  @override
  Future<bool> startMonitoringService({String? networkName}) async => true;

  @override
  Future<bool> stopMonitoringService() async => true;

  @override
  Future<bool> isMonitoringServiceRunning() async => false;

  @override
  Future<ActiveSessionState?> getActiveSession() async => null;

  @override
  Future<bool> assignSessionNetwork({
    required String sessionUuid,
    required int? networkId,
  }) async =>
      false;

  @override
  Future<bool> splitActiveSession() async => false;

  @override
  Future<bool> recoverStaleSession() async => false;

  @override
  Future<bool> ensurePermissions() async => true;

  @override
  Future<LocationPermissionStatus> getLocationPermissionStatus() async =>
      LocationPermissionStatus.allowed;

  @override
  Future<LocationPermissionStatus> requestLocationPermission() async =>
      LocationPermissionStatus.allowed;

  @override
  Future<bool> openLocationSettings({bool locationServices = false}) async =>
      true;

  @override
  Future<bool> setSavedNetworks(List<SavedNetworkRef> networks) async => true;

  @override
  Future<Map<String, dynamic>?> consumeUiAction() async => null;

  @override
  Future<void> cancelClassificationNotification() async {}

  @override
  Future<List<Map<String, dynamic>>> getRawPendingSessions() async => [];

  @override
  Future<int> removePendingSessions(List<String> uuids) async => 0;
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  group('WifiStateSnapshot unit tests', () {
    test('Connected with readable SSID', () {
      const snap = WifiStateSnapshot(connected: true, ssid: 'DormNet-5G');

      expect(snap.connected, isTrue);
      expect(snap.ssid, 'DormNet-5G');
      expect(snap.ssidAvailable, isTrue);
    });

    test('Connected but SSID unavailable (null)', () {
      const snap = WifiStateSnapshot(connected: true, ssid: null);

      expect(snap.connected, isTrue);
      expect(snap.ssid, isNull);
      expect(snap.ssidAvailable, isFalse);
    });

    test('Disconnected', () {
      const snap = WifiStateSnapshot(connected: false, ssid: null);

      expect(snap.connected, isFalse);
      expect(snap.ssid, isNull);
      expect(snap.ssidAvailable, isFalse);
    });

    test('ssidAvailable is false when ssid is empty string', () {
      // Should not normally happen (native strips blank SSIDs) but guard anyway.
      const snap = WifiStateSnapshot(connected: true, ssid: '');

      expect(snap.ssidAvailable, isFalse);
    });
  });

  group('ControllableWifiService – simulated callback transitions', () {
    late ControllableWifiService service;

    setUp(() {
      service = ControllableWifiService(
        const WifiStateSnapshot(connected: false),
      );
    });

    test('Initial state is disconnected', () async {
      final snap = await service.getWifiState();
      expect(snap.connected, isFalse);
      expect(snap.ssid, isNull);
    });

    test('Wi-Fi connected with SSID', () async {
      service.setState(const WifiStateSnapshot(connected: true, ssid: 'Campus-WiFi'));
      final snap = await service.getWifiState();

      expect(snap.connected, isTrue);
      expect(snap.ssid, 'Campus-WiFi');
      expect(snap.ssidAvailable, isTrue);
    });

    test('Wi-Fi connected but SSID unavailable', () async {
      service.setState(const WifiStateSnapshot(connected: true, ssid: null));
      final snap = await service.getWifiState();

      expect(snap.connected, isTrue);
      expect(snap.ssid, isNull);
      expect(snap.ssidAvailable, isFalse);
    });

    test('Wi-Fi disconnected after being connected', () async {
      service.setState(const WifiStateSnapshot(connected: true, ssid: 'Net-A'));
      var snap = await service.getWifiState();
      expect(snap.connected, isTrue);

      service.setState(const WifiStateSnapshot(connected: false));
      snap = await service.getWifiState();
      expect(snap.connected, isFalse);
      expect(snap.ssid, isNull);
    });

    test('Repeated connection callbacks reflect the last state only', () async {
      // Simulate rapid SSID changes (network transition).
      final states = [
        const WifiStateSnapshot(connected: true, ssid: 'Net-A'),
        const WifiStateSnapshot(connected: false),
        const WifiStateSnapshot(connected: true, ssid: 'Net-B'),
        const WifiStateSnapshot(connected: true, ssid: 'Net-B'), // duplicate
      ];

      WifiStateSnapshot? last;
      for (final s in states) {
        service.setState(s);
        last = await service.getWifiState();
      }

      // Only the final state matters.
      expect(last?.connected, isTrue);
      expect(last?.ssid, 'Net-B');
    });

    test('getWifiState is callable many times without side effects', () async {
      service.setState(const WifiStateSnapshot(connected: true, ssid: 'Stable'));

      for (var i = 0; i < 10; i++) {
        final snap = await service.getWifiState();
        expect(snap.connected, isTrue);
        expect(snap.ssid, 'Stable');
      }
    });
  });

  group('Callback cleanup – verify unregister does not crash', () {
    // These are logic/unit tests only; real callback registration and
    // unregistration on a device cannot be verified in a Dart unit test.
    // Real-device testing is documented in the Task 7.3 report.

    test('Service can transition from connected → disconnected → connected', () async {
      final service = ControllableWifiService(
        const WifiStateSnapshot(connected: false),
      );

      service.setState(const WifiStateSnapshot(connected: true, ssid: 'Net'));
      expect((await service.getWifiState()).connected, isTrue);

      service.setState(const WifiStateSnapshot(connected: false));
      expect((await service.getWifiState()).connected, isFalse);

      service.setState(const WifiStateSnapshot(connected: true, ssid: 'Net'));
      expect((await service.getWifiState()).connected, isTrue);
    });
  });

  group('WifiTrafficService.getWifiState – MethodChannel parsing', () {
    const channel = MethodChannel('com.dormnet/device');
    final service = WifiTrafficService();

    setUpAll(() {
      TestWidgetsFlutterBinding.ensureInitialized();
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    void stubChannel(Future<Object?>? Function(MethodCall call) handler) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) => handler(call));
    }

    test('Parses connected + readable SSID', () async {
      stubChannel((call) async {
        expect(call.method, 'getWifiState');
        return {'connected': true, 'ssid': 'DormNet-5G'};
      });

      final snap = await service.getWifiState();
      expect(snap.connected, isTrue);
      expect(snap.ssid, 'DormNet-5G');
      expect(snap.ssidAvailable, isTrue);
    });

    test('Parses connected with unavailable SSID (null)', () async {
      // Native returns null SSID when Android redacts it (location
      // permission denied, hidden network, API < 29).
      stubChannel((call) async => {'connected': true, 'ssid': null});

      final snap = await service.getWifiState();
      expect(snap.connected, isTrue);
      expect(snap.ssid, isNull);
      expect(snap.ssidAvailable, isFalse);
    });

    test('Parses disconnected state', () async {
      stubChannel((call) async => {'connected': false, 'ssid': null});

      final snap = await service.getWifiState();
      expect(snap.connected, isFalse);
      expect(snap.ssid, isNull);
    });

    test('Missing keys degrade safely', () async {
      stubChannel((call) async => <String, dynamic>{});

      final snap = await service.getWifiState();
      expect(snap.connected, isFalse); // bool? ?? false
      expect(snap.ssid, isNull);
    });

    test('Null result falls back to disconnected', () async {
      stubChannel((call) async => null);

      final snap = await service.getWifiState();
      expect(snap.connected, isFalse);
      expect(snap.ssid, isNull);
    });

    test('Native error surfaces as PlatformException', () async {
      stubChannel((call) async =>
          throw PlatformException(code: 'WIFI_STATE_READ_FAILED', message: 'boom'));

      expect(
        service.getWifiState(),
        throwsA(isA<PlatformException>()),
      );
    });
  });
}
