import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/date_filter.dart';
import '../../data/repositories/analytics_repository_impl.dart';
import '../../domain/repositories/analytics_repository.dart';
import 'usage_overview_state.dart';

/// Owns the data behind the Dashboard's Usage Overview card: the period
/// filter, the aggregate totals and the per-day series for the chart.
///
/// The card itself stays purely presentational. A failed load keeps the
/// previous numbers and only ends the spinner — the original Dashboard
/// behavior (errors were never surfaced on this card).
class UsageOverviewCubit extends Cubit<UsageOverviewState> {
  UsageOverviewCubit({AnalyticsRepository? repository})
    : _repository = repository ?? AnalyticsRepositoryImpl(),
      super(const UsageOverviewState());

  final AnalyticsRepository _repository;
  bool _disposed = false;
  bool _hasLoadedOnce = false;

  /// Re-runs the current period against the repository.
  ///
  /// When [silent] is true and data has already loaded without error, retains
  /// existing figures on screen without showing a blanking loading spinner
  /// (UX-06).
  Future<void> load({bool silent = false}) async {
    if (_disposed) return;
    if (!silent || !_hasLoadedOnce || state.errorMessage != null) {
      emit(state.copyWith(isLoading: true, clearError: true));
    }
    try {
      final (start, end) = state.filter.toDateRange();
      final overview = await _repository.getUsageOverview(
        startDate: start,
        endDate: end,
      );
      final daily = await _repository.getDailyUsage(
        startDate: start,
        endDate: end,
      );
      if (_disposed) return;
      _hasLoadedOnce = true;
      emit(
        state.copyWith(
          overviewData: overview,
          dailyUsage: daily,
          isLoading: false,
          clearError: true,
        ),
      );
    } catch (e) {
      if (_disposed) return;
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to load usage data. Please try again.',
        errorCode: AppErrorCode.usageOverviewLoadFailed,
      ));
    }
  }

  /// Applies [filter] (chosen in the card's period dropdown) and refreshes.
  Future<void> changeDateFilter(DateFilterValue filter) async {
    if (_disposed) return;
    emit(state.copyWith(filter: filter));
    await load();
  }

  @override
  Future<void> close() {
    _disposed = true;
    return super.close();
  }
}
