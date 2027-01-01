import 'package:equatable/equatable.dart';

import '../../data/services/daily_usage_alert_notifier.dart';
import '../../domain/entities/daily_usage_alert_settings.dart';
import '../../domain/entities/daily_usage_status.dart';

class DailyAlertsState extends Equatable {
  final bool isLoading;
  final bool isSaving;
  final DailyUsageAlertSettings settings;
  final DailyUsageStatus? usageStatus;
  final AlertNotificationPermissionStatus permissionStatus;

  /// Actual delivery timestamps for thresholds notified during today's
  /// `Africa/Cairo` reporting day (from `DailyAlertDeliveries`).
  final Map<int, DateTime> deliveredThresholdTimes;
  final String? errorMessage;
  final String? successMessage;

  const DailyAlertsState({
    this.isLoading = false,
    this.isSaving = false,
    this.settings = DailyUsageAlertSettings.defaults,
    this.usageStatus,
    this.permissionStatus = AlertNotificationPermissionStatus.unknown,
    this.deliveredThresholdTimes = const {},
    this.errorMessage,
    this.successMessage,
  });

  DailyAlertsState copyWith({
    bool? isLoading,
    bool? isSaving,
    DailyUsageAlertSettings? settings,
    DailyUsageStatus? usageStatus,
    AlertNotificationPermissionStatus? permissionStatus,
    Map<int, DateTime>? deliveredThresholdTimes,
    String? errorMessage,
    String? successMessage,
    bool clearError = false,
    bool clearSuccess = false,
  }) {
    return DailyAlertsState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      settings: settings ?? this.settings,
      usageStatus: usageStatus ?? this.usageStatus,
      permissionStatus: permissionStatus ?? this.permissionStatus,
      deliveredThresholdTimes:
          deliveredThresholdTimes ?? this.deliveredThresholdTimes,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      successMessage:
          clearSuccess ? null : (successMessage ?? this.successMessage),
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        isSaving,
        settings,
        usageStatus,
        permissionStatus,
        deliveredThresholdTimes,
        errorMessage,
        successMessage,
      ];
}
