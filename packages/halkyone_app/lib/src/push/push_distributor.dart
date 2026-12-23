import 'dart:typed_data';

/// What the device's push distributor tells an app (Halkyon's ADR 0054),
/// each for one of the app's registrations, its [instance]: the instance's
/// URL.
sealed class PushEvent(final String instance);

/// The distributor gave [instance] an address to push to, with the keys a
/// push is encrypted to (RFC 8291): the device's P-256 public key and its
/// authentication secret.
final class PushAddressGiven(
  super.instance, {
  required final String address,
  required final Uint8List p256dh,
  required final Uint8List auth,
}) extends PushEvent;

/// The distributor dropped [instance]'s registration: nothing is pushed to
/// it any more.
final class PushAddressGone(super.instance) extends PushEvent;

/// A push came for [instance]: something changed there.
final class PushReceived(super.instance) extends PushEvent;

/// The distributor app on the device that wakes apps for their servers
/// (UnifiedPush on Android, D3): one connection of its own for every app.
abstract interface class PushDistributor() {
  /// What it tells, for every registration of the app.
  Stream<PushEvent> get events;

  /// The distributors installed, by their package names.
  Future<List<String>> installed();

  /// The distributor the app uses, if one was chosen.
  Future<String?> chosen();

  /// Uses [distributor] from now on.
  Future<void> choose(String distributor);

  /// Registers [instance], whose pushes are signed with [vapid] (the
  /// instance's public key, D11); the address comes as a
  /// [PushAddressGiven]. Asked again at every start, as the distributor
  /// wants it.
  Future<void> register(String instance, {required String vapid});

  /// Ends [instance]'s registration.
  Future<void> unregister(String instance);
}
