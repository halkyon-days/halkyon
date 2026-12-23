import 'dart:typed_data';

/// What the instance keeps of where this device is woken (halkyone_base's
/// `push` endpoint; Halkyon's ADR 0054, D7), for the signed-in person.
abstract interface class PushGateway() {
  /// The instance's VAPID public key; null where it pushes to nobody.
  Future<String?> vapidKey();

  /// Keeps [address] as where this device is pushed to, encrypted to
  /// [p256dh] and [auth].
  Future<void> register({
    required String address,
    required Uint8List p256dh,
    required Uint8List auth,
  });

  /// Forgets where this device is pushed to.
  Future<void> forget();
}
