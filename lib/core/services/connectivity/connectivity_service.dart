import 'package:connectivity_plus/connectivity_plus.dart';

/// Wraps the `connectivity_plus` package to monitor network availability.
class ConnectivityService {
  final Connectivity _connectivity = Connectivity();

  /// Emits the current network state continuously.
  Stream<List<ConnectivityResult>> get onConnectivityChanged => _connectivity.onConnectivityChanged;

  /// Gets the current network status on demand.
  Future<List<ConnectivityResult>> checkConnectivity() => _connectivity.checkConnectivity();
}
