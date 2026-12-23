import 'dart:async';

import 'package:halkyone_app/src/sync/network/network_watch.dart';

/// A [NetworkWatch] a test moves between networks: on Wi-Fi at first.
class FakeNetworkWatch() implements NetworkWatch {
  /// The home Wi-Fi.
  static const NetworkState wifi = (id: 'wifi', metered: false);

  /// A phone's mobile data.
  static const NetworkState mobile = (id: 'mobile', metered: true);

  final _changes = StreamController<NetworkState>.broadcast(sync: true);

  /// The network now.
  NetworkState state = wifi;

  @override
  Future<NetworkState> current() async => state;

  @override
  Stream<NetworkState> get changes => _changes.stream;

  /// The device moves to [network].
  void moveTo(NetworkState network) {
    state = network;
    _changes.add(network);
  }
}
