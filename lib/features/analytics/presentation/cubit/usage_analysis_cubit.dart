import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/date_filter.dart';
import '../../data/repositories/analytics_repository_impl.dart';
import '../../domain/repositories/analytics_repository.dart';
import 'usage_analysis_state.dart';

/// Owns the Usage Analysis tab state: the period and network filters, the
/// aggregates they select, and the load/error flags.
///
/// Business rules migrated from the tab widget:
///  * an inverted custom range (start > end) is reported with a specific
///    message and keeps the previous numbers untouched,
///  * the "Unassigned" sentinel is translated into the repository's
///    `networkId: null, unassignedOnly: true` arguments,
///  * a failed load keeps the previous data and only ends the spinner.
class UsageAnalysisCubit extends Cubit<UsageAnalysisState> {
  UsageAnalysisCubit({AnalyticsRepository? repository})
    : _repository = repository ?? AnalyticsRepositoryImpl(),
      super(const UsageAnalysisState());

  final AnalyticsRepository _repository;
  bool _disposed = false;
  bool _hasLoadedOnce = false;

  /// Runs the current period + network filter against the repository.
  ///
  /// When [silent] is true and data has already loaded without error, retains
  /// existing analysis figures without showing a blanking loading spinner
  /// (UX-06).
  Future<void> load({bool silent = false}) async {
    if (_disposed) return;
    if (!silent || !_hasLoadedOnce || state.errorMessage != null) {
      emit(state.copyWith(isLoading: true, clearErrorMessage: true));
    }

    try {
      final (start, end) = state.filter.toDateRange();
      final unassignedOnly =
          state.networkFilter == UsageAnalysisState.unassignedNetworkValue;
      final data = await _repository.getUsageAnalysis(
        startDate: start,
        endDate: end,
        networkId: unassignedOnly ? null : state.networkFilter,
        unassignedOnly: unassignedOnly,
      );
      if (_disposed) return;
      _hasLoadedOnce = true;
      emit(state.copyWith(
        data: data,
        isLoading: false,
        clearErrorMessage: true,
      ));
    } on ArgumentError {
      // Custom range where start > end: keep the previous numbers untouched.
      if (_disposed) return;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'The start date must be before the end date.',
          errorCode: AppErrorCode.usageAnalysisDateInvalid,
        ),
      );
    } catch (_) {
      if (_disposed) return;
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Could not load usage analysis.',
          errorCode: AppErrorCode.usageAnalysisLoadFailed,
        ),
      );
    }
  }

  /// Applies a new period and refreshes. A custom range is picked by the
  /// screen first (it needs the dialog) and passed in completed; cancelling
  /// the picker leaves the state untouched.
  Future<void> changeDateFilter(DateFilterValue filter) async {
    if (_disposed) return;
    emit(state.copyWith(filter: filter));
    await load();
  }

  /// Applies the network filter (null = All networks) and refreshes.
  Future<void> changeNetworkFilter(int? networkFilter) async {
    if (_disposed) return;
    emit(
      state.copyWith(
        networkFilter: networkFilter,
        clearNetworkFilter: networkFilter == null,
      ),
    );
    await load();
  }

  @override
  Future<void> close() {
    _disposed = true;
    return super.close();
  }
}
