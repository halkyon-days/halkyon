import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';

/// A shared space's data key's ID (Halkyon's ADR 0044, D21, D22): the space
/// it is for and when it was made. The ID is sealed with the key to each
/// member (halkyone_keys' `sealDataKey` opens a key only under the ID it was
/// sealed with), so the instance can't hand one space's key out as
/// another's. Never a `content_key` row's: those are the person's own
/// (`ContentKeyId` reads this form as none of its own).
final class const SpaceKeyId({
  /// The shared space the key is for.
  required final String space,

  /// When it was made, in milliseconds since the epoch (UTC), on the device
  /// that made it: the latest is the one new writes take (D22).
  required final int madeAt,

  /// The ID as it is stored.
  required final String value,
}) with Equatable {
  /// A new ID for [space]'s key, made now, later than [after] (milliseconds,
  /// the latest key known of the space) whatever this device's clock says.
  factory next(String space, {int? after}) {
    final random = Random.secure();
    final nonce = base64Url
        .encode([for (var i = 0; i < 12; i++) random.nextInt(256)])
        .replaceAll('=', '');
    final now = clock.now().toUtc().millisecondsSinceEpoch;
    final ms = after != null && after >= now ? after + 1 : now;
    return SpaceKeyId(space: space, madeAt: ms, value: 'h1.$space.$ms.$nonce');
  }

  /// [value] read as a space key's ID; null for any other form.
  static SpaceKeyId? parse(String? value) {
    if (value case final value?) {
      if (value.split('.') case ['h1', final space, final ms, final nonce]
          when space.isNotEmpty && nonce.isNotEmpty) {
        if (int.tryParse(ms) case final madeAt?) {
          return SpaceKeyId(space: space, madeAt: madeAt, value: value);
        }
      }
    }
    return null;
  }

  @override
  List<Object?> get props => [space, madeAt, value];

  @override
  String toString() => value;
}
