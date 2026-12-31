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

/// Abstraction for posting local daily usage alert notifications.
abstract interface class DailyUsageAlertNotifier {
  Future<AlertDeliveryResult> showAlert({
    required int notificationId,
    required String title,
    required String body,
  });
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
}
