import 'dart:typed_data';

import 'package:halkyone_app/src/profile/model/public_profile.dart';

/// The boundary to the person's public profile on the instance. Tests
/// replace it with a fake.
abstract interface class PublicProfileGateway() {
  /// The person's public profile; null while they have none.
  Future<PublicProfile?> mine();

  /// The public profile of whoever has [handle] on the instance; null
  /// when nobody has.
  Future<PublicProfile?> byHandle(String handle);

  /// Saves the person's public profile, making it if they have none.
  /// Throws [ProfileRefused] when the instance refuses it.
  Future<PublicProfile> save({
    required String handle,
    required String displayName,
    required String bio,
    required List<String> links,
  });

  /// Why [handle] couldn't be the person's, as saving would refuse it; null
  /// when it can.
  Future<ProfileProblem?> checkHandle(String handle);

  /// Removes what the person's public profile shows, making it private
  /// again with its handle (ADR 0020, D27); returns what is left, null while
  /// they have none. Throws [ProfileRefused] once they have published.
  Future<PublicProfile?> remove();

  /// Shows [png] as the person's avatar; returns the profile with it.
  /// Throws [ProfileRefused] for anything but a PNG of at most 1 MB.
  Future<PublicProfile> setAvatar(Uint8List png);

  /// Shows no avatar any more; returns the profile without it.
  Future<PublicProfile> removeAvatar();

  /// Has the instance check which of the person's links' pages link back to
  /// their profile page; returns the profile with the answer. Throws
  /// [ProfileRefused] when it was asked too often.
  Future<PublicProfile> checkLinks();
}
