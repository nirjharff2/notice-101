import 'package:connectivity_plus/connectivity_plus.dart';

/// Link availability, not a claim that an external server is reachable.
abstract interface class NetworkStatus {
  Future<bool> get isOnline;
}

class ConnectivityNetworkStatus implements NetworkStatus {
  ConnectivityNetworkStatus([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  @override
  Future<bool> get isOnline async {
    final results = await _connectivity.checkConnectivity();
    return results.any((result) => result != ConnectivityResult.none);
  }
}

class FixedNetworkStatus implements NetworkStatus {
  FixedNetworkStatus({this.online = true});

  bool online;

  @override
  Future<bool> get isOnline async => online;
}
