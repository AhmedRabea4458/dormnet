import 'package:equatable/equatable.dart';

import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/date_filter.dart';
import '../../domain/entities/usage_data.dart';

/// Presentation state of the Usage Analysis tab (History screen).
class UsageAnalysisState extends Equatable {
  /// Sentinel for the "Unassigned" network option — null already means
  /// "All networks", so the dropdown needs a distinct non-null value.
  static const unassignedNetworkValue = -1;

  /// Applied period filter (This week on a fresh screen).
  final DateFilterValue filter;

  /// Applied network filter: null = All networks, [unassignedNetworkValue]
  /// = Unassigned, any other value = that network's id.
  final int? networkFilter;

  /// Aggregates for the current filters.
  final UsageAnalysisData data;

  final bool isLoading;
  final String? errorMessage;
  final AppErrorCode? errorCode;

  const UsageAnalysisState({
    this.filter = const DateFilterValue(type: DateFilterType.thisWeek),
    this.networkFilter,
    this.data = UsageAnalysisData.empty,
    // The tab opens in its loading state: [UsageAnalysisCubit.load]
    // replaces it with the first loaded numbers.
    this.isLoading = true,
    this.errorMessage,
    this.errorCode,
  });

  UsageAnalysisState copyWith({
    DateFilterValue? filter,
    int? networkFilter,
    bool clearNetworkFilter = false,
    UsageAnalysisData? data,
    bool? isLoading,
    String? errorMessage,
    AppErrorCode? errorCode,
    bool clearErrorMessage = false,
  }) {
    return UsageAnalysisState(
      filter: filter ?? this.filter,
      networkFilter: clearNetworkFilter
          ? null
          : networkFilter ?? this.networkFilter,
      data: data ?? this.data,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearErrorMessage
          ? null
          : errorMessage ?? this.errorMessage,
      errorCode: clearErrorMessage ? null : errorCode ?? this.errorCode,
    );
  }

  @override
  List<Object?> get props => [
    filter,
    networkFilter,
    data,
    isLoading,
    errorMessage,
    errorCode,
  ];
}
