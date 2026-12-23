import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_app/src/push/push_distributor.dart';
import 'package:halkyone_app/src/push/push_gateway.dart';

/// A [PushDistributor] a test installs distributors on, and which gives
/// addresses and pushes as the test says.
class FakePush({
  /// The distributors installed, none chosen at first.
  var List<String> distributors = const [],
}) implements PushDistributor {
  final _events = StreamController<PushEvent>.broadcast(sync: true);

  /// The distributor chosen.
  String? choice;

  /// The registrations, by instance, with the VAPID key each was made with.
  final registered = <String, String>{};

  /// Every registration asked for, in order.
  final registrations = <String>[];

  @override
  Stream<PushEvent> get events => _events.stream;

  @override
  Future<List<String>> installed() async => [...distributors];

  @override
  Future<String?> chosen() async => choice;

  @override
  Future<void> choose(String distributor) async => choice = distributor;

  @override
  Future<void> register(String instance, {required String vapid}) async {
    registered[instance] = vapid;
    registrations.add(instance);
  }

  @override
  Future<void> unregister(String instance) async => registered.remove(instance);

  /// The distributor gives [instance] [address].
  void give(String instance, String address) => _events.add(
    PushAddressGiven(
      instance,
      address: address,
      p256dh: Uint8List(65),
      auth: Uint8List(16),
    ),
  );

  /// The distributor drops [instance].
  void drop(String instance) {
    registered.remove(instance);
    _events.add(PushAddressGone(instance));
  }

  /// A push comes for [instance].
  void push(String instance) => _events.add(PushReceived(instance));
}

/// A [PushGateway] keeping this device's address in memory, as the
/// instance would.
class FakePushGateway({final String? vapid = 'instance-vapid-key'})
    implements PushGateway {
  /// Where the instance pushes this device to.
  String? address;

  /// How often the key was asked for.
  int asked = 0;

  /// Whether asking fails, as without a connection.
  bool offline = false;

  @override
  Future<String?> vapidKey() async {
    asked++;
    if (offline) {
      throw Exception('offline');
    }
    return vapid;
  }

  @override
  Future<void> register({
    required String address,
    required Uint8List p256dh,
    required Uint8List auth,
  }) async => this.address = address;

  @override
  Future<void> forget() async => address = null;
}
