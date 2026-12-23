import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';

/// The fewest characters of `mapKeySecret`: whoever has it makes keys for
/// the instance's tiles.
const mapKeySecretMinLength = 32;

/// Keys for the instance's own tiles (ADR 0030, D50): the last day a key is
/// valid, counted from 1970, and an HMAC-SHA256 of it under the instance's
/// secret, `m1.<day>.<mac>`. A key names no one, so that the tiles asked
/// with it point at no person; every key issued on a day is the same.
class MapKeys(final String _secret) {
  /// How long a key is valid.
  static const lifetime = Duration(days: 30);

  /// A key valid for [lifetime] from now.
  String issue() {
    final day = _today() + lifetime.inDays;
    return 'm1.$day.${_mac(day)}';
  }

  /// Whether [key] is one of [issue]'s still valid.
  bool valid(String key) {
    final parts = key.split('.');
    if (parts.length != 3 || parts[0] != 'm1') {
      return false;
    }
    final day = int.tryParse(parts[1]);
    if (day == null || day < _today() || day > _today() + lifetime.inDays) {
      return false;
    }
    final expected = utf8.encode(_mac(day));
    final given = utf8.encode(parts[2]);
    if (expected.length != given.length) {
      return false;
    }
    // In constant time, so that no answer's time gives a byte away.
    var difference = 0;
    for (var i = 0; i < expected.length; i++) {
      difference |= expected[i] ^ given[i];
    }
    return difference == 0;
  }

  /// The key in an `Authorization` header's [values], if it is a bearer's.
  static String? bearerOf(Iterable<String>? values) {
    for (final value in values ?? const <String>[]) {
      final match = RegExp(r'^Bearer\s+(\S+)$').firstMatch(value.trim());
      if (match != null) {
        return match[1];
      }
    }
    return null;
  }

  String _mac(int day) => base64Url
      .encode(
        Hmac(
          sha256,
          utf8.encode(_secret),
        ).convert(utf8.encode('m1.$day')).bytes,
      )
      .replaceAll('=', '');

  static int _today() =>
      clock.now().toUtc().millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
}
