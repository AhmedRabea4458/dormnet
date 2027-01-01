import 'dart:async';
import 'dart:ui' show Locale;

import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/reporting_time.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../data/datasources/alert_delivery_local_datasource.dart';
import '../../data/repositories/alert_settings_repository.dart';
import '../../data/services/daily_usage_alert_notifier.dart';
import 'calculate_daily_usage.dart';

/// Summary of one alert evaluation/reconciliation pass.
class AlertEvaluationResult {
  final List<int> notifiedThresholds;
  final List<int> failedThresholds;
  final bool skipped;
  final String? skipReason;

  const AlertEvaluationResult({
    this.notifiedThresholds = const [],
    this.failedThresholds = const [],
    this.skipped = false,
    this.skipReason,
  });
}

/// Evaluates daily usage against configured thresholds and dispatches local
/// notifications at most once per `(Africa/Cairo reporting day, threshold)`.
class DailyUsageAlertEngine {
  static const int _notificationIdBase = 40000;

  final AlertSettingsRepository _settingsRepository;
  final DailyUsageCalculator _calculator;
  final AlertDeliveryLocalDataSource _deliveryStore;
  final DailyUsageAlertNotifier _notifier;
  final Locale Function() _localeResolver;

  /// Serializes overlapping evaluations so two triggers never race to send the
  /// same notification twice.
  Future<void>? _inFlight;

  DailyUsageAlertEngine({
    required AlertSettingsRepository settingsRepository,
    required DailyUsageCalculator calculator,
    required AlertDeliveryLocalDataSource deliveryStore,
    required DailyUsageAlertNotifier notifier,
    Locale Function()? localeResolver,
  })  : _settingsRepository = settingsRepository,
        _calculator = calculator,
        _deliveryStore = deliveryStore,
        _notifier = notifier,
        _localeResolver = localeResolver ?? (() => const Locale('en'));

  /// Evaluates current `Africa/Cairo` daily usage and notifies every newly
  /// crossed eligible threshold in ascending order.
  Future<AlertEvaluationResult> evaluate({DateTime? referenceTime}) {
    final completer = Completer<AlertEvaluationResult>();
    final previous = _inFlight;

    Future<void> run() async {
      if (previous != null) {
        try {
          await previous;
        } catch (_) {}
      }
      try {
        completer.complete(await _evaluateInternal(referenceTime: referenceTime));
      } catch (e, st) {
        completer.completeError(e, st);
      }
    }

    _inFlight = run();
    return completer.future;
  }

  Future<AlertEvaluationResult> _evaluateInternal({
    DateTime? referenceTime,
  }) async {
    final now = referenceTime ?? DateTime.now();
    final day = ReportingTime.reportingDay(now);
    final dayKey = formatReportingDayKey(day);

    final settings = await _settingsRepository.getSettings();
    if (!settings.enabled) {
      return const AlertEvaluationResult(
        skipped: true,
        skipReason: 'alerts_disabled',
      );
    }

    final limitBytes = settings.dailyLimitBytes;
    if (limitBytes == null || limitBytes <= 0) {
      return const AlertEvaluationResult(
        skipped: true,
        skipReason: 'no_limit_configured',
      );
    }

    final status = await _calculator.calculate(
      referenceTime: now,
      limitBytesOverride: limitBytes,
      useLimitOverride: true,
    );

    if (status.isUnavailable) {
      return const AlertEvaluationResult(
        skipped: true,
        skipReason: 'usage_unavailable',
      );
    }

    final crossed = status.crossedThresholds(settings.thresholds);
    if (crossed.isEmpty) {
      return const AlertEvaluationResult();
    }

    final alreadyDelivered = await _deliveryStore.getDeliveredThresholds(dayKey);
    final notified = <int>[];
    final failed = <int>[];

    final usedBytes = status.usedBytes ?? 0;

    for (final threshold in crossed) {
      if (alreadyDelivered.contains(threshold)) continue;

      final notificationId = stableNotificationId(dayKey, threshold);
      final locale = _localeResolver();
      final l10n = lookupAppLocalizations(
        locale.languageCode == 'ar' ? const Locale('ar') : const Locale('en'),
      );
      final title = threshold >= 100
          ? l10n.alertTitleLimitReached(threshold)
          : l10n.alertTitleUsage(threshold);
      final body = l10n.alertBodyUsage(
        AppFormatters.formatBytes(usedBytes, locale: l10n.localeName),
        AppFormatters.formatBytes(limitBytes, locale: l10n.localeName),
      );

      final result = await _notifier.showAlert(
        notificationId: notificationId,
        title: title,
        body: body,
      );

      if (result.delivered) {
        await _deliveryStore.markDelivered(
          reportingDayKey: dayKey,
          thresholdPercent: threshold,
          notificationId: notificationId,
          deliveredAt: now,
        );
        alreadyDelivered.add(threshold);
        notified.add(threshold);
      } else {
        // Never mark a failed or permission-denied notification as delivered,
        // so it remains eligible to retry later.
        failed.add(threshold);
      }
    }

    return AlertEvaluationResult(
      notifiedThresholds: List.unmodifiable(notified),
      failedThresholds: List.unmodifiable(failed),
    );
  }

  /// Formats a reporting day as `YYYY-MM-DD`.
  static String formatReportingDayKey(DateTime reportingDay) {
    final y = reportingDay.year.toString().padLeft(4, '0');
    final m = reportingDay.month.toString().padLeft(2, '0');
    final d = reportingDay.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Deterministic notification ID scoped to `(reportingDayKey, threshold)`.
  static int stableNotificationId(String reportingDayKey, int threshold) {
    final dayDigits = int.tryParse(reportingDayKey.replaceAll('-', '')) ?? 0;
    return _notificationIdBase + (dayDigits % 100000) * 1000 + threshold;
  }
}
