import 'package:flutter_test/flutter_test.dart';

import 'support/fake_monitoring_service.dart';

void main() {
  group('REL-06: Independent RX/TX counter reset handling', () {
    late FakeMonitoringService fake;

    setUp(() async {
      fake = FakeMonitoringService()
        ..wlanRxBytes = 1000
        ..wlanTxBytes = 500
        ..setWifi(connected: true, ssid: 'DormNet');
      await fake.startMonitoringService();
    });

    test('1. normal RX/TX increments accumulate both directions', () {
      fake.sampleCounters(rxBytes: 1500, txBytes: 800);
      expect(fake.session!.accumulatedDownload, 500);
      expect(fake.session!.accumulatedUpload, 300);
      expect(fake.session!.totalBytes, 800);

      fake.sampleCounters(rxBytes: 2500, txBytes: 1000);
      expect(fake.session!.accumulatedDownload, 1500);
      expect(fake.session!.accumulatedUpload, 500);
      expect(fake.session!.totalBytes, 2000);
    });

    test('2. RX reset while TX increases keeps valid TX delta and re-anchors RX', () {
      // Seed initial accumulated totals.
      fake.sampleCounters(rxBytes: 1400, txBytes: 700);
      expect(fake.session!.accumulatedDownload, 400);
      expect(fake.session!.accumulatedUpload, 200);

      // RX drops below baseline (1400 -> 100), TX increases normally (700 -> 1000).
      fake.sampleCounters(rxBytes: 100, txBytes: 1000);
      expect(fake.session!.accumulatedDownload, 400); // no negative delta added
      expect(fake.session!.accumulatedUpload, 500); // +300 preserved!
      expect(fake.storedCheckpoint!['baselineRx'], 100);
      expect(fake.storedCheckpoint!['baselineTx'], 1000);

      // Next valid sample resumes accumulating both directions normally.
      fake.sampleCounters(rxBytes: 350, txBytes: 1200);
      expect(fake.session!.accumulatedDownload, 650); // +250 from new RX baseline
      expect(fake.session!.accumulatedUpload, 700); // +200 from TX baseline
      expect(fake.session!.totalBytes, 1350);
    });

    test('3. TX reset while RX increases keeps valid RX delta and re-anchors TX', () {
      fake.sampleCounters(rxBytes: 1300, txBytes: 900);
      expect(fake.session!.accumulatedDownload, 300);
      expect(fake.session!.accumulatedUpload, 400);

      // TX drops below baseline (900 -> 50), RX increases normally (1300 -> 1900).
      fake.sampleCounters(rxBytes: 1900, txBytes: 50);
      expect(fake.session!.accumulatedDownload, 900); // +600 preserved!
      expect(fake.session!.accumulatedUpload, 400); // no negative delta added
      expect(fake.storedCheckpoint!['baselineRx'], 1900);
      expect(fake.storedCheckpoint!['baselineTx'], 50);

      // Subsequent sample resumes normal accumulation in both directions.
      fake.sampleCounters(rxBytes: 2000, txBytes: 150);
      expect(fake.session!.accumulatedDownload, 1000); // +100
      expect(fake.session!.accumulatedUpload, 500); // +100
      expect(fake.session!.totalBytes, 1500);
    });

    test('4. both counters reset re-anchors both without losing prior totals', () {
      fake.sampleCounters(rxBytes: 2000, txBytes: 1000);
      expect(fake.session!.accumulatedDownload, 1000);
      expect(fake.session!.accumulatedUpload, 500);

      fake.sampleCounters(rxBytes: 20, txBytes: 10);
      expect(fake.session!.accumulatedDownload, 1000);
      expect(fake.session!.accumulatedUpload, 500);
      expect(fake.storedCheckpoint!['baselineRx'], 20);
      expect(fake.storedCheckpoint!['baselineTx'], 10);

      fake.sampleCounters(rxBytes: 120, txBytes: 60);
      expect(fake.session!.accumulatedDownload, 1100);
      expect(fake.session!.accumulatedUpload, 550);
      expect(fake.session!.totalBytes, 1650);
    });

    test('5. unsupported reading followed by valid readings never fabricates delta', () {
      fake.sampleCounters(rxBytes: 1200, txBytes: 600);
      expect(fake.session!.accumulatedDownload, 200);
      expect(fake.session!.accumulatedUpload, 100);

      // Unavailable reading invalidates both baselines without accumulating.
      fake.sampleCounters(rxBytes: 0, txBytes: 0, available: false);
      expect(fake.session!.accumulatedDownload, 200);
      expect(fake.session!.accumulatedUpload, 100);
      expect(fake.storedCheckpoint!['baselineRx'], -1);
      expect(fake.storedCheckpoint!['baselineTx'], -1);

      // First valid reading re-anchors both baselines without adding a fabricated delta.
      fake.sampleCounters(rxBytes: 50000, txBytes: 25000, available: true);
      expect(fake.session!.accumulatedDownload, 200);
      expect(fake.session!.accumulatedUpload, 100);
      expect(fake.storedCheckpoint!['baselineRx'], 50000);
      expect(fake.storedCheckpoint!['baselineTx'], 25000);

      // Next valid reading accumulates only its own delta.
      fake.sampleCounters(rxBytes: 50500, txBytes: 25200, available: true);
      expect(fake.session!.accumulatedDownload, 700);
      expect(fake.session!.accumulatedUpload, 300);
    });

    test('6. checkpoint totals match session totals after stop', () async {
      fake.sampleCounters(rxBytes: 1500, txBytes: 800); // +500 / +300
      fake.sampleCounters(rxBytes: 50, txBytes: 1100); // RX reset, TX +300
      fake.sampleCounters(rxBytes: 250, txBytes: 10); // RX +200, TX reset

      expect(fake.storedCheckpoint!['accumulatedDownload'], 700);
      expect(fake.storedCheckpoint!['accumulatedUpload'], 600);
      expect(fake.session!.totalBytes, 1300);

      await fake.stopMonitoringService();
      final pending = fake.pending.single;
      expect(pending['downloadBytes'], 700);
      expect(pending['uploadBytes'], 600);
      expect(pending['totalBytes'], 1300);
    });
  });
}
