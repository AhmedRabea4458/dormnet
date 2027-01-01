import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/reporting_time.dart';
import '../../data/datasources/alert_delivery_local_datasource.dart';
import '../../data/repositories/alert_settings_repository.dart';
import '../../data/services/daily_usage_alert_notifier.dart';
import '../../domain/entities/daily_usage_alert_settings.dart';
import '../../domain/usecases/calculate_daily_usage.dart';
import '../../domain/usecases/daily_usage_alert_engine.dart';
import 'daily_alerts_state.dart';

/// Manages loading and saving Daily Usage Alert settings and summary status.
///
/// Deliberately does **not** trigger notifications during UI rebuilds or
/// `load()` calls.
class DailyAlertsCubit extends Cubit<DailyAlertsState> {
  final AlertSettingsRepository settingsRepository;
  final DailyUsageCalculator calculator;
  final DailyUsageAlertNotifier notifier;
  final AlertDeliveryLocalDataSource? deliveryStore;
  final DailyUsageAlertEngine? alertEngine;

  bool _disposed = false;

  DailyAlertsCubit({
    required this.settingsRepository,
    required this.calculator,
    required this.notifier,
    this.deliveryStore,
    this.alertEngine,
  }) : super(const DailyAlertsState());

  Future<Map<int, DateTime>> _loadDeliveredTimes(DateTime? referenceTime) async {
    final store = deliveryStore;
    if (store == null) return const {};
    try {
      final day = ReportingTime.reportingDay(referenceTime ?? DateTime.now());
      final dayKey = DailyUsageAlertEngine.formatReportingDayKey(day);
      return await store.getDeliveredThresholdTimes(dayKey);
    } catch (_) {
      return const {};
    }
  }

  Future<void> load({DateTime? referenceTime, bool silent = false}) async {
    if (_disposed) return;
    if (!silent || state.usageStatus == null) {
      emit(state.copyWith(
        isLoading: true,
        clearError: true,
        clearSuccess: true,
      ));
    }

    try {
      final settings = await settingsRepository.getSettings();
      final status = await calculator.calculate(
        referenceTime: referenceTime,
        limitBytesOverride: settings.dailyLimitBytes,
        useLimitOverride: true,
      );
      final permission = await notifier.checkPermissionStatus();
      final deliveredTimes = await _loadDeliveredTimes(referenceTime);

      if (_disposed) return;
      emit(state.copyWith(
        isLoading: false,
        settings: settings,
        usageStatus: status,
        permissionStatus: permission,
        deliveredThresholdTimes: deliveredTimes,
      ));
    } catch (e) {
      debugPrint('Failed to load alert settings: $e');
      if (_disposed) return;
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load alert settings: $e',
        errorCode: AppErrorCode.alertsLoadFailed,
      ));
    }
  }

  /// Validates and persists the settings. Preserves the previous valid
  /// configuration in state and storage if validation or saving fails.
  Future<bool> save({
    required bool enabled,
    required int? dailyLimitBytes,
    required List<int> thresholds,
    DateTime? referenceTime,
  }) async {
    if (_disposed) return false;
    emit(state.copyWith(
      isSaving: true,
      clearError: true,
      clearSuccess: true,
    ));

    try {
      final saved = await settingsRepository.saveSettings(
        DailyUsageAlertSettings(
          enabled: enabled,
          dailyLimitBytes: dailyLimitBytes,
          thresholds: thresholds,
        ),
      );
      final status = await calculator.calculate(
        referenceTime: referenceTime,
        limitBytesOverride: saved.dailyLimitBytes,
        useLimitOverride: true,
      );
      final permission = await notifier.checkPermissionStatus();
      final deliveredTimes = await _loadDeliveredTimes(referenceTime);

      if (_disposed) return true;
      emit(state.copyWith(
        isSaving: false,
        settings: saved,
        usageStatus: status,
        permissionStatus: permission,
        deliveredThresholdTimes: deliveredTimes,
        successMessage: 'Daily usage alert settings saved.',
      ));
      return true;
    } on AlertSettingsValidationException catch (e) {
      if (_disposed) return false;
      emit(state.copyWith(
        isSaving: false,
        errorMessage: e.message,
        errorCode: e.code,
        errorDetail: e.detail,
      ));
      return false;
    } catch (e) {
      debugPrint('Could not save alert settings: $e');
      if (_disposed) return false;
      emit(state.copyWith(
        isSaving: false,
        errorMessage: 'Could not save settings: $e',
        errorCode: AppErrorCode.alertsSaveFailed,
      ));
      return false;
    }
  }

  /// Requests notification permission in context (Android 13+) and reconciles
  /// any eligible alerts once permission is granted (UX-04 / UX-05).
  Future<AlertNotificationPermissionStatus> requestNotificationPermission({
    DateTime? referenceTime,
  }) async {
    final permission = await notifier.requestPermission();
    if (permission.enabled) {
      try {
        await alertEngine?.evaluate(referenceTime: referenceTime);
      } catch (_) {}
    }
    final deliveredTimes = await _loadDeliveredTimes(referenceTime);
    if (!_disposed) {
      emit(state.copyWith(
        permissionStatus: permission,
        deliveredThresholdTimes: deliveredTimes,
      ));
    }
    return permission;
  }

  Future<bool> openNotificationSettings({bool openChannel = false}) {
    final shouldOpenChannel = openChannel ||
        state.permissionStatus.readiness ==
            NotificationReadiness.channelDisabled;
    return notifier.openNotificationSettings(openChannel: shouldOpenChannel);
  }

  void clearMessages() {
    if (_disposed) return;
    emit(state.copyWith(clearError: true, clearSuccess: true));
  }

  @override
  Future<void> close() {
    _disposed = true;
    return super.close();
  }
}
