import 'package:equatable/equatable.dart';

import '../../../../core/database/app_database.dart';

class NetworksState extends Equatable {
  final List<Network> networks;
  final int? pendingStartNetworkId;
  final bool isAddDialogOpen;
  final bool isChooseSheetOpen;

  const NetworksState({
    this.networks = const [],
    this.pendingStartNetworkId,
    this.isAddDialogOpen = false,
    this.isChooseSheetOpen = false,
  });

  NetworksState copyWith({
    List<Network>? networks,
    int? pendingStartNetworkId,
    bool clearPendingStartNetworkId = false,
    bool? isAddDialogOpen,
    bool? isChooseSheetOpen,
  }) {
    return NetworksState(
      networks: networks ?? this.networks,
      pendingStartNetworkId: clearPendingStartNetworkId
          ? null
          : pendingStartNetworkId ?? this.pendingStartNetworkId,
      isAddDialogOpen: isAddDialogOpen ?? this.isAddDialogOpen,
      isChooseSheetOpen: isChooseSheetOpen ?? this.isChooseSheetOpen,
    );
  }

  @override
  List<Object?> get props => [
        networks,
        pendingStartNetworkId,
        isAddDialogOpen,
        isChooseSheetOpen,
      ];
}