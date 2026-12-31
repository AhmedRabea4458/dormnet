import 'package:flutter/services.dart';

/// Result of attempting to post a local threshold alert notification.
class AlertDeliveryResult {
  final bool delivered;
  final String? reason;

  const AlertDeliveryResult({
    required this.delivered,
    this.reason,
  });

  static const deliveredOk = AlertDeliveryResult(delivered: true);
}

/// Current Android notification permission / channel status.
class AlertNotificationPermissionStatus {
  final bool enabled;
  final String? reason;

  const AlertNotificationPermissionStatus({
    required this.enabled,
    this.reason,
  });

  static const granted = AlertNotificationPermissionStatus(enabled: true);
  static const unknown = AlertNotificationPermissionStatus(
    enabled: false,
    reason: 'unknown',
  );
}

/// Abstraction for posting local daily usage alert notifications and reading
/// system notification status.
abstract interface class DailyUsageAlertNotifier {
  Future<AlertDeliveryResult> showAlert({
    required int notificationId,
    required String title,
    required String body,
  });

  Future<AlertNotificationPermissionStatus> checkPermissionStatus();

  Future<bool> openNotificationSettings();
}

/// Native Android implementation backed by `DailyUsageAlertNotifier.kt` on the
/// dedicated `daily_usage_alerts` notification channel.
class NativeDailyUsageAlertNotifier implements DailyUsageAlertNotifier {
  static const _channel = MethodChannel('com.dormnet/device');

  const NativeDailyUsageAlertNotifier();

  @override
  Future<AlertDeliveryResult> showAlert({
    required int notificationId,
    required String title,
    required String body,
  }) async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'showDailyUsageAlert',
        {
          'notificationId': notificationId,
          'title': title,
          'body': body,
        },
      );
      if (result == null) {
        return const AlertDeliveryResult(
          delivered: false,
          reason: 'null_result',
        );
      }
      final delivered = result['delivered'] as bool? ?? false;
      final reason = result['reason'] as String?;
      return AlertDeliveryResult(delivered: delivered, reason: reason);
    } on MissingPluginException {
      return const AlertDeliveryResult(
        delivered: false,
        reason: 'unsupported_platform',
      );
    } on PlatformException catch (e) {
      return AlertDeliveryResult(
        delivered: false,
        reason: e.code,
      );
    } catch (_) {
      return const AlertDeliveryResult(
        delivered: false,
        reason: 'delivery_failed',
      );
    }
  }

  @override
  Future<AlertNotificationPermissionStatus> checkPermissionStatus() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'getAlertNotificationStatus',
      );
      if (result == null) {
        return AlertNotificationPermissionStatus.unknown;
      }
      return AlertNotificationPermissionStatus(
        enabled: result['enabled'] as bool? ?? false,
        reason: result['reason'] as String?,
      );
    } on MissingPluginException {
      return const AlertNotificationPermissionStatus(
        enabled: false,
        reason: 'unsupported_platform',
      );
    } catch (_) {
      return AlertNotificationPermissionStatus.unknown;
    }
  }

  @override
  Future<bool> openNotificationSettings() async {
    try {
      final opened = await _channel.invokeMethod<bool>('openNotificationSettings');
      return opened ?? false;
    } catch (_) {
      return false;
    }
  }
}
