import 'dart:async';
import 'package:bloc/bloc.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

import '../../services/connectivity/connectivity_service.dart';

enum NetworkState {
  online,
  offline,
}

/// Listens to [ConnectivityService] and exposes a simple online/offline state.
class NetworkCubit extends Cubit<NetworkState> {
  NetworkCubit(this._connectivityService) : super(NetworkState.online) {
    _init();
  }

  final ConnectivityService _connectivityService;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  void _init() async {
    // Check initial state
    final results = await _connectivityService.checkConnectivity();
    _updateState(results);

    // Listen to changes
    _subscription = _connectivityService.onConnectivityChanged.listen(_updateState);
  }

  void _updateState(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.none) && results.length == 1) {
      emit(NetworkState.offline);
    } else {
      emit(NetworkState.online);
    }
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
