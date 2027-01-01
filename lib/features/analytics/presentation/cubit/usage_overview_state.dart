import 'package:equatable/equatable.dart';

import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/date_filter.dart';
import '../../domain/entities/usage_data.dart';

/// Presentation state of the Dashboard's Usage Overview card.
///
/// Holds the selected period and the aggregate numbers it produced.
class UsageOverviewState extends Equatable {
  /// Applied period filter (Today on a fresh screen).
  final DateFilterValue filter;

  /// Download/upload/total bytes for [filter]'s range.
  final UsageOverviewData overviewData;

  /// Per-day totals for the same range, oldest first (chart input).
  final List<DailyUsage> dailyUsage;

  final bool isLoading;
  final String? errorMessage;
  final AppErrorCode? errorCode;

  const UsageOverviewState({
    this.filter = const DateFilterValue(type: DateFilterType.today),
    this.overviewData = UsageOverviewData.empty,
    this.dailyUsage = const [],
    // The card opens in its loading state: [UsageOverviewCubit.load]
    // replaces it with the first loaded numbers.
    this.isLoading = true,
    this.errorMessage,
    this.errorCode,
  });

  UsageOverviewState copyWith({
    DateFilterValue? filter,
    UsageOverviewData? overviewData,
    List<DailyUsage>? dailyUsage,
    bool? isLoading,
    String? errorMessage,
    AppErrorCode? errorCode,
    bool clearError = false,
  }) {
    return UsageOverviewState(
      filter: filter ?? this.filter,
      overviewData: overviewData ?? this.overviewData,
      dailyUsage: dailyUsage ?? this.dailyUsage,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      errorCode: clearError ? null : errorCode ?? this.errorCode,
    );
  }

  @override
  List<Object?> get props => [
        filter,
        overviewData,
        dailyUsage,
        isLoading,
        errorMessage,
        errorCode,
      ];
}
