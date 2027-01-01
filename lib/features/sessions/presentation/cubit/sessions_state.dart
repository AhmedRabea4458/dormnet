import 'package:equatable/equatable.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/utils/app_error_code.dart';
import '../../../../core/utils/date_filter.dart';
import '../../data/repositories/sessions_repository.dart';

/// Presentation state of the Sessions feature (History screen).
///
/// Holds the filter options ([networks]), the filter selection itself, the
/// resulting [sessions] list, the load/error flags, the Unassigned sessions
/// picked for reassignment ([selectedSessionIds]) and the undo guard.
class SessionsState extends Equatable {
  /// Sentinel for the "Unassigned" network option in filters — null already means
  /// "All networks", so the dropdown needs a distinct non-null value.
  static const unassignedNetworkValue = -1;

  /// Network options for the filter dropdown (saved profiles).
  final List<Network> networks;

  /// Sessions matching the current filters, newest first.
  final List<SessionWithNetwork> sessions;

  /// Applied network filter; null = All networks, [unassignedNetworkValue] = Unassigned,
  /// or a positive network ID.
  final int? selectedNetworkId;

  /// Applied period filter (All time on a fresh screen).
  final DateFilterValue dateFilter;

  final bool isLoading;
  final String? errorMessage;

  /// Optional localized error code matching [errorMessage].
  final AppErrorCode? errorCode;

  /// Optional concise technical detail accompanying [errorMessage] for
  /// diagnostics on device when a load fails.
  final String? errorDetail;

  /// Unassigned sessions currently selected for a reassignment.
  final Set<int> selectedSessionIds;

  /// True while an undo is running — further taps are ignored.
  final bool isUndoing;

  const SessionsState({
    this.networks = const [],
    this.sessions = const [],
    this.selectedNetworkId,
    this.dateFilter = const DateFilterValue(type: DateFilterType.allTime),
    // The screen opens in its loading state: [SessionsCubit.initialize]
    // replaces it with the first loaded list.
    this.isLoading = true,
    this.errorMessage,
    this.errorCode,
    this.errorDetail,
    this.selectedSessionIds = const {},
    this.isUndoing = false,
  });

  /// True when the current network filter selects unassigned sessions only.
  bool get isUnassignedFilter =>
      selectedNetworkId == unassignedNetworkValue;

  /// True when a filter narrows the list — drives the "no matches" empty
  /// state instead of the "no sessions yet" one.
  bool get hasActiveFilter =>
      selectedNetworkId != null || dateFilter.type != DateFilterType.allTime;

  SessionsState copyWith({
    List<Network>? networks,
    List<SessionWithNetwork>? sessions,
    int? selectedNetworkId,
    DateFilterValue? dateFilter,
    bool? isLoading,
    String? errorMessage,
    AppErrorCode? errorCode,
    String? errorDetail,
    bool clearErrorMessage = false,
    Set<int>? selectedSessionIds,
    bool? isUndoing,
    bool clearSelectedNetworkId = false,
  }) {
    return SessionsState(
      networks: networks ?? this.networks,
      sessions: sessions ?? this.sessions,
      selectedNetworkId: clearSelectedNetworkId
          ? null
          : selectedNetworkId ?? this.selectedNetworkId,
      dateFilter: dateFilter ?? this.dateFilter,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearErrorMessage
          ? null
          : errorMessage ?? this.errorMessage,
      errorCode: clearErrorMessage
          ? null
          : errorCode ?? this.errorCode,
      errorDetail: clearErrorMessage
          ? null
          : errorDetail ?? this.errorDetail,
      selectedSessionIds: selectedSessionIds ?? this.selectedSessionIds,
      isUndoing: isUndoing ?? this.isUndoing,
    );
  }

  @override
  List<Object?> get props => [
    networks,
    sessions,
    selectedNetworkId,
    dateFilter,
    isLoading,
    errorMessage,
    errorCode,
    errorDetail,
    selectedSessionIds,
    isUndoing,
  ];
}
