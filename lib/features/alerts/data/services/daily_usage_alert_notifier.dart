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

/// Normalized notification readiness state exposed to the UI (UX-04).
enum NotificationReadiness {
  /// Notifications and the `daily_usage_alerts` channel are enabled.
  allowed,

  /// Runtime permission has not been requested yet (never show "denied").
  notRequested,

  /// Runtime permission was denied once; an in-app prompt can still be shown.
  denied,

  /// Runtime permission is blocked by Android; user must open system settings.
  permanentlyDenied,

  /// App-level notifications are turned off in Android system settings.
  notificationsDisabled,

  /// The `daily_usage_alerts` notification channel is turned off in settings.
  channelDisabled,

  /// Status has not been loaded yet or platform does not expose readiness.
  unknown,
}

/// Current Android notification permission / channel status.
class AlertNotificationPermissionStatus {
  final bool enabled;
  final String? reason;

  const AlertNotificationPermissionStatus({
    required this.enabled,
    this.reason,
  });

  static const granted = AlertNotificationPermissionStatus(
    enabled: true,
    reason: 'allowed',
  );
  static const notRequested = AlertNotificationPermissionStatus(
    enabled: false,
    reason: 'not_requested',
  );
  static const unknown = AlertNotificationPermissionStatus(
    enabled: false,
    reason: 'unknown',
  );

  NotificationReadiness get readiness {
    if (enabled) return NotificationReadiness.allowed;
    return switch (reason) {
      'not_requested' => NotificationReadiness.notRequested,
      'denied' => NotificationReadiness.denied,
      'permanently_denied' ||
      'permission_denied' =>
        NotificationReadiness.permanentlyDenied,
      'notifications_disabled' => NotificationReadiness.notificationsDisabled,
      'channel_disabled' => NotificationReadiness.channelDisabled,
      _ => NotificationReadiness.unknown,
    };
  }

  /// True when Android can display an in-app runtime permission dialog.
  bool get canRequestInApp =>
      readiness == NotificationReadiness.notRequested ||
      readiness == NotificationReadiness.denied;

  /// True when recovery requires opening Android notification/channel settings.
  bool get requiresSystemSettings =>
      readiness == NotificationReadiness.permanentlyDenied ||
      readiness == NotificationReadiness.notificationsDisabled ||
      readiness == NotificationReadiness.channelDisabled;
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

  Future<AlertNotificationPermissionStatus> requestPermission();

  Future<bool> openNotificationSettings({bool openChannel = false});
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
  Future<AlertNotificationPermissionStatus> requestPermission() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'requestNotificationPermission',
      );
      if (result == null) {
        return checkPermissionStatus();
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
      return checkPermissionStatus();
    }
  }

  @override
  Future<bool> openNotificationSettings({bool openChannel = false}) async {
    try {
      final opened = await _channel.invokeMethod<bool>(
        'openNotificationSettings',
        {'openChannel': openChannel},
      );
      return opened ?? false;
    } catch (_) {
      return false;
    }
  }
}
