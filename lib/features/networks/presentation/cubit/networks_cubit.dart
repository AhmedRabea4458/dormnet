import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/database/app_database.dart';
import '../../data/repositories/networks_repository.dart';
import 'networks_state.dart';

class NetworksCubit extends Cubit<NetworksState> {
  NetworksCubit({
    required NetworksRepository repository,
  }) : _repository = repository,
       super(const NetworksState());

  final NetworksRepository _repository;
  bool _disposed = false;

  Future<void> load() async {
    try {
      final networks = await _repository.getAllNetworks();
      await _repository.syncSavedNetworks();
      if (!_disposed) {
        emit(state.copyWith(networks: networks));
      }
    } catch (_) {
      // Preserve the previously loaded networks.
    }
  }

  Future<Network> addNetwork(String name) async {
    final created = await _repository.addNetwork(name);
    await load();
    return created;
  }

  void selectForStart(int? networkId) {
    if (_disposed || state.pendingStartNetworkId == networkId) return;

    emit(
      state.copyWith(
        pendingStartNetworkId: networkId,
        clearPendingStartNetworkId: networkId == null,
      ),
    );
  }

  void clearStartSelection() {
    if (_disposed || state.pendingStartNetworkId == null) return;

    emit(state.copyWith(clearPendingStartNetworkId: true));
  }

  bool beginAddDialog() {
    if (_disposed || state.isAddDialogOpen) return false;

    emit(state.copyWith(isAddDialogOpen: true));
    return true;
  }

  void endAddDialog() {
    if (_disposed || !state.isAddDialogOpen) return;

    emit(state.copyWith(isAddDialogOpen: false));
  }

  bool beginChooseSheet() {
    if (_disposed || state.isChooseSheetOpen) return false;

    emit(state.copyWith(isChooseSheetOpen: true));
    return true;
  }

  void endChooseSheet() {
    if (_disposed || !state.isChooseSheetOpen) return;

    emit(state.copyWith(isChooseSheetOpen: false));
  }

  @override
  Future<void> close() {
    _disposed = true;
    return super.close();
  }
}
