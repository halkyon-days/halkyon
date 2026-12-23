import 'dart:typed_data';

import 'package:halkyone_app/src/profile/data/avatar_image.dart';
import 'package:halkyone_app/src/profile/data/public_profile_gateway.dart';
import 'package:halkyone_app/src/profile/model/public_profile.dart';

/// The person's public profile (ADR 0005, rule 2). It lives on the
/// instance, not in the person's synced data, so it needs the instance to
/// be reachable. A picture becomes an avatar through [_drawAvatar]
/// ([avatarPng] unless a test gives another).
class PublicProfileRepository(
  final PublicProfileGateway _gateway, {
  final Future<Uint8List> Function(Uint8List picture) _drawAvatar = avatarPng,
}) {
  /// The person's public profile; null while they have none.
  Future<PublicProfile?> mine() => _gateway.mine();

  /// The public profile of whoever has [handle] (without its `@`) on the
  /// instance; null when nobody has.
  Future<PublicProfile?> byHandle(String handle) => _gateway.byHandle(handle);

  /// Saves the person's public profile, blank links left out. Throws
  /// [ProfileRefused] when the instance refuses it.
  Future<PublicProfile> save({
    required String handle,
    required String displayName,
    required String bio,
    required List<String> links,
  }) => _gateway.save(
    handle: handle.trim(),
    displayName: displayName.trim(),
    bio: bio.trim(),
    links: [
      for (final link in links)
        if (link.trim().isNotEmpty) link.trim(),
    ],
  );

  /// Why [handle] couldn't be the person's, as saving would refuse it: not
  /// a handle, reserved, someone else's, or a new one once they have
  /// published; null when it can, as their own can (decided 2026-10-12, to
  /// say so while it is typed).
  Future<ProfileProblem?> checkHandle(String handle) =>
      _gateway.checkHandle(handle.trim());

  /// Removes what the person's public profile shows, making it private
  /// again with its handle (ADR 0020, D27); returns what is left, null while
  /// they have none. Throws [ProfileRefused] once they have published.
  Future<PublicProfile?> remove() => _gateway.remove();

  /// Shows [picture] (a PNG, JPEG, WebP or GIF) as the person's avatar,
  /// drawn anew as a square PNG ([avatarPng]): metadata such as where a
  /// photo was taken never leaves the device. Throws [ProfileRefused] for
  /// a picture that can't be read.
  Future<PublicProfile> setAvatar(Uint8List picture) async {
    final Uint8List png;
    try {
      png = await _drawAvatar(picture);
    } on Object {
      throw ProfileRefused(ProfileProblem.avatarInvalid);
    }
    return await _gateway.setAvatar(png);
  }

  /// Shows no avatar any more.
  Future<PublicProfile> removeAvatar() => _gateway.removeAvatar();

  /// Has the instance check which of the person's links' pages link back to
  /// their profile page with `rel="me"` (ADR 0011). Throws [ProfileRefused]
  /// when it was asked too often.
  Future<PublicProfile> checkLinks() => _gateway.checkLinks();
}
