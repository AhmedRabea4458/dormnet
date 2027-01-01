import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_error_code.dart';
import '../../data/repositories/alert_settings_repository.dart';
import '../../data/services/daily_usage_alert_notifier.dart';
import '../../domain/entities/daily_usage_alert_settings.dart';
import '../../domain/usecases/calculate_daily_usage.dart';
import 'daily_alerts_state.dart';

/// Manages loading and saving Daily Usage Alert settings and summary status.
///
/// Deliberately does **not** trigger notifications during UI rebuilds or
/// `load()` calls.
class DailyAlertsCubit extends Cubit<DailyAlertsState> {
  final AlertSettingsRepository settingsRepository;
  final DailyUsageCalculator calculator;
  final DailyUsageAlertNotifier notifier;

  bool _disposed = false;

  DailyAlertsCubit({
    required this.settingsRepository,
    required this.calculator,
    required this.notifier,
  }) : super(const DailyAlertsState());

  Future<void> load({DateTime? referenceTime}) async {
    if (_disposed) return;
    emit(state.copyWith(
      isLoading: true,
      clearError: true,
      clearSuccess: true,
    ));

    try {
      final settings = await settingsRepository.getSettings();
      final status = await calculator.calculate(
        referenceTime: referenceTime,
        limitBytesOverride: settings.dailyLimitBytes,
        useLimitOverride: true,
      );
      final permission = await notifier.checkPermissionStatus();

      if (_disposed) return;
      emit(state.copyWith(
        isLoading: false,
        settings: settings,
        usageStatus: status,
        permissionStatus: permission,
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

      if (_disposed) return true;
      emit(state.copyWith(
        isSaving: false,
        settings: saved,
        usageStatus: status,
        permissionStatus: permission,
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

  Future<bool> openNotificationSettings() => notifier.openNotificationSettings();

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
