import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/content_key_gateway.dart';

/// Refused: this device holds none of the account's keys (signed in without
/// them), so it opens none of the person's data and writes none (ADR 0033,
/// D5; as Taygete's ADR 0030, D15, and Halkyon's ADR 0019 have it).
final class KeysMissing() implements Exception {
  @override
  String toString() => "KeysMissing: the account's keys aren't on this device";
}

/// Refused: the shared space a row goes in has no key open on this device
/// yet (ADR 0052, D16): it is new here, or its key wasn't sealed to this
/// device's account yet. Nothing is written; the next upkeep may bring it.
final class SpaceKeyMissing(final String space) implements Exception {
  @override
  String toString() => "SpaceKeyMissing: no key of $space's is open here";
}

/// The person's key on this device (ADR 0033, D5; Taygete's `TaygeteKeys`, copied
/// with Todo's own IDs, ADR 0030, D15): one key, with which
/// everything of Todo's is sealed (ADR 0033, D5), kept in their synced `content_key`
/// rows sealed to the account, so their other devices open it.
///
/// A key's ID is sealed with it and signed by the account (halkyone_keys'
/// `sealDataKey` opens a key only under the ID it was sealed with), so the
/// instance can't relabel one, and only IDs of Todo's own form are opened:
/// a key the account sealed for another app (Learn's personal key) never
/// counts here. Two devices that each made a key while offline both write
/// with the older once they see both; every key that opens still reads.
class MyrmexKeys(
  final ContentKeyGateway _gateway,

  /// Seals and opens with the keys; [MyrmexKeys] owns it.
  final ContentCipher cipher,

  /// The account's keys on this device; null where none are.
  final Future<UnlockedAccountKeys?> Function() _accountKeys, {

  /// The keys of the shared spaces the person is a member of (ADR 0052,
  /// D16), opened into [cipher]; none: nothing is shared.
  final SharedSpaceKeys? spaces,
}) {
  var _unlocked = false;
  String? _writeKey;

  /// Reads the key rows again and opens the person's keys among them: as
  /// the person's data opens, and after a sync brought others' rows.
  Future<void> refresh() async {
    final account = await _accountKeys();
    if (account == null) {
      return;
    }
    if (!_unlocked) {
      await cipher.unlock(account);
      _unlocked = true;
    }
    for (final row in await _gateway.all()) {
      final id = row.dataKeyId;
      if (_madeAt(id) != null &&
          (cipher.has(id) || cipher.openKey(id, row.sealedKey)) &&
          _older(id, _writeKey)) {
        _writeKey = id;
      }
    }
  }

  /// Whether the account's keys are open here: [refresh] found them.
  bool get unlocked => _unlocked;

  /// The ID of the row named [name], keyed by the account (D57): the same
  /// on each of its devices, nothing of [name] read from it by the
  /// instance. Throws [KeysMissing] where [refresh] found no keys.
  String rowId(String name) =>
      _unlocked ? cipher.rowId(name) : throw KeysMissing();

  /// Whether what is sealed with the key [keyId] opens here.
  bool canOpen(String keyId) =>
      _unlocked && _madeAt(keyId) != null && cipher.has(keyId);

  /// The key to seal a row of the shared [space] with, its latest (ADR
  /// 0052, D16; ADR 0044, D22), or, for none, the person's own, made and
  /// kept the first time; throws [KeysMissing] without the account's keys
  /// and [SpaceKeyMissing] where no key of [space]'s is open here. The key
  /// rows are read first where none was chosen yet, so that no second key
  /// is made beside one already there.
  Future<String> keyToWrite({String? space}) async {
    if (space != null) {
      if (!_unlocked) {
        await refresh();
      }
      if (!_unlocked) {
        throw KeysMissing();
      }
      return spaces?.latestOf(space)?.value ?? (throw SpaceKeyMissing(space));
    }
    if (_writeKey == null) {
      await refresh();
    }
    if (_writeKey case final key?) {
      return key;
    }
    if (!_unlocked) {
      throw KeysMissing();
    }
    final random = Random.secure();
    final nonce = base64Url
        .encode([for (var i = 0; i < 12; i++) random.nextInt(256)])
        .replaceAll('=', '');
    final id = 'todo1.${clock.now().toUtc().millisecondsSinceEpoch}.$nonce';
    await _gateway.insert(dataKeyId: id, sealedKey: cipher.newKey(id));
    return _writeKey = id;
  }

  /// Wipes the keys kept open here.
  void dispose() => cipher.dispose();

  /// When the key [id] was made, as its ID says (`todo1.<ms>.<nonce>`);
  /// null for an ID of another form, which is never Todo's.
  static int? _madeAt(String id) => switch (id.split('.')) {
    ['todo1', final ms, final nonce] when nonce.isNotEmpty => int.tryParse(ms),
    _ => null,
  };

  /// Whether [id] was made before [other] (none at all: yes), ties going to
  /// the smaller ID, so every device picks the same.
  static bool _older(String id, String? other) {
    if (other == null) {
      return true;
    }
    final (a, b) = (_madeAt(id)!, _madeAt(other)!);
    return a < b || (a == b && id.compareTo(other) < 0);
  }
}
