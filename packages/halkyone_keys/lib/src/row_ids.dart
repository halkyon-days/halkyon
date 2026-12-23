import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_keys/src/account_keys.dart';
import 'package:sodium/sodium_sumo.dart';

/// Row IDs keyed by the account (Taygete's ADR 0030, D57): a row that
/// every device of the account must name alike without asking each other
/// (a day's, by its date) takes its ID from its name under a key only the
/// account holds, so that two devices offline still write the same row, and
/// the instance, which sees the ID, learns nothing of the name. A name
/// hashed in the open (a UUID of version 5) would tell it: the instance can
/// hash every date itself.

/// What the ID's hash binds itself to before the name: a label naming the
/// format, so that no other use of the key meets it.
final _rowIdLabel = utf8.encode('halkyon row id v1');

/// The ID of the row named [name] for the account of [keys]: BLAKE2b keyed
/// with the account's X25519 secret key (16 bytes, over the label and the
/// name), as a UUID of version 8 (RFC 9562, for IDs of one's own making).
/// The same on every device of the account, another for any other name or
/// account, and nothing of [name] read from it without the key. Throws an
/// [ArgumentError] for an empty name.
String keyedRowId(SodiumSumo sodium, AccountKeys keys, String name) {
  if (name.isEmpty) {
    throw ArgumentError.value(name, 'name', 'A row ID needs a name');
  }
  final hash = sodium.crypto.genericHash(
    message: Uint8List.fromList([..._rowIdLabel, 0, ...utf8.encode(name)]),
    key: keys.encryption.secretKey,
    outLen: 16,
  );
  hash[6] = hash[6] & 0x0f | 0x80;
  hash[8] = hash[8] & 0x3f | 0x80;
  final hex = [
    for (final byte in hash) byte.toRadixString(16).padLeft(2, '0'),
  ].join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
