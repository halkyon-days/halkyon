import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// The network the device is on: `id` tells one connection from the next
/// (Android's network handle), `metered` whether data on it costs, as the
/// system says (Halkyon's ADR 0042, D2).
typedef NetworkState = ({String id, bool metered});

/// Where the device says which network it is on and whether it is metered.
abstract interface class NetworkWatch() {
  /// The network now.
  Future<NetworkState> current();

  /// Every change of network, or of whether it is metered; may repeat one.
  Stream<NetworkState> get changes;
}

/// A device that is never on a metered network: a desktop's (ADR 0042, D2),
/// and every test that doesn't say.
class const NeverMetered() implements NetworkWatch {
  static const NetworkState _state = (id: 'unmetered', metered: false);

  @override
  Future<NetworkState> current() async => _state;

  @override
  Stream<NetworkState> get changes => const Stream.empty();
}

/// Android's, through halkyone_app's plugin (`HalkyonAppPlugin.java`): the
/// default network and whether it lacks `NET_CAPABILITY_NOT_METERED`, which
/// takes in cellular, a phone's hotspot and Wi-Fi marked metered.
class AndroidNetworkWatch() implements NetworkWatch {
  static const _methods = MethodChannel('one.halky/network');
  static const _events = EventChannel('one.halky/network/changes');

  @override
  Future<NetworkState> current() async =>
      _stateOf(await _methods.invokeMethod<Object?>('current'));

  @override
  Stream<NetworkState> get changes =>
      _events.receiveBroadcastStream().map(_stateOf);

  static NetworkState _stateOf(Object? value) => switch (value) {
    {'id': final String id, 'metered': final bool metered} => (
      id: id,
      metered: metered,
    ),
    _ => throw FormatException('Not a network: $value'),
  };
}

/// The device's own: Android's, else [NeverMetered]; iOS joins once its
/// builds ship (ADR 0042, D2).
NetworkWatch deviceNetworkWatch() => !kIsWeb && Platform.isAndroid
    ? AndroidNetworkWatch()
    : const NeverMetered();
