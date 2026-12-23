import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_app/src/passkey/passkeys.dart';

/// A password manager's passkeys in memory, as a device's [Passkeys] gives
/// them (ADR 0077): each passkey a secret whose PRF output for a salt is
/// HMAC-SHA-256 under it, the same each time. Its responses carry what
/// a fake server reads: the passkey's ID, the challenge and the user handle;
/// no signature, which halkyone_base_server's tests check.
class FakePasskeys() implements Passkeys {
  /// Whether it gives a PRF output at all; Proton Pass does, some don't.
  bool givesPrf = true;

  /// Whether it gives one already as it makes a passkey; many give it only on
  /// use.
  bool prfAtCreation = false;

  /// Whether passkeys can be made and used here.
  bool isSupported = true;

  /// What the next ask is refused with, as the sheet closed or no passkey;
  /// null to answer.
  PasskeyRefusal? refuse;

  /// What was asked of it, `create` or `get`, in order.
  final asked = <String>[];

  /// The passkeys the last sign-in's options allowed; empty for any.
  List<Uint8List> lastAllowed = [];

  final _keys = <_Key>[];
  final _random = Random.secure();

  Uint8List _bytes(int length) => Uint8List.fromList([
    for (var i = 0; i < length; i++) _random.nextInt(256),
  ]);

  static String _b64(List<int> bytes) =>
      base64Url.encode(bytes).replaceAll('=', '');

  static Uint8List _unb64(String encoded) =>
      base64Url.decode(base64Url.normalize(encoded));

  static Uint8List? _salt(Map<String, Object?> options) {
    final extensions = options['extensions'];
    if (extensions is! Map) {
      return null;
    }
    final first = ((extensions['prf'] as Map?)?['eval'] as Map?)?['first'];
    return first is String ? _unb64(first) : null;
  }

  Map<String, Object?> _prf(_Key key, Uint8List? salt, {required bool made}) =>
      {
        if (made) 'enabled': givesPrf,
        if (givesPrf && salt != null && (!made || prfAtCreation))
          'results': {
            'first': _b64(Hmac(sha256, key.secret).convert(salt).bytes),
          },
      };

  @override
  Future<bool> supported() async => isSupported;

  @override
  Future<PasskeyAnswer> create(String optionsJson) async {
    asked.add('create');
    if (refuse case final reason?) {
      throw PasskeyRefused(reason);
    }
    final options = (jsonDecode(optionsJson) as Map).cast<String, Object?>();
    final key = _Key(
      id: _bytes(16),
      rpId: (options['rp']! as Map)['id']! as String,
      userHandle: _unb64((options['user']! as Map)['id']! as String),
      secret: _bytes(32),
    );
    _keys.add(key);
    return PasskeyAnswer.of(
      jsonEncode({
        'id': _b64(key.id),
        'rawId': _b64(key.id),
        'type': 'public-key',
        'response': {
          'clientDataJSON': _b64(
            utf8.encode(
              jsonEncode({
                'type': 'webauthn.create',
                'challenge': options['challenge'],
              }),
            ),
          ),
          'userHandle': _b64(key.userHandle),
        },
        'clientExtensionResults': {
          'prf': _prf(key, _salt(options), made: true),
        },
      }),
    );
  }

  @override
  Future<PasskeyAnswer> get(String optionsJson) async {
    asked.add('get');
    if (refuse case final reason?) {
      throw PasskeyRefused(reason);
    }
    final options = (jsonDecode(optionsJson) as Map).cast<String, Object?>();
    lastAllowed = [
      for (final allowed in (options['allowCredentials'] as List?) ?? const [])
        _unb64((allowed as Map)['id']! as String),
    ];
    final candidates = [
      for (final key in _keys)
        if (key.rpId == options['rpId'] &&
            (lastAllowed.isEmpty ||
                lastAllowed.any((id) => _b64(id) == _b64(key.id))))
          key,
    ];
    if (candidates.isEmpty) {
      throw const PasskeyRefused(PasskeyRefusal.none);
    }
    // the person picks the latest made
    final key = candidates.last;
    return PasskeyAnswer.of(
      jsonEncode({
        'id': _b64(key.id),
        'rawId': _b64(key.id),
        'type': 'public-key',
        'response': {
          'clientDataJSON': _b64(
            utf8.encode(
              jsonEncode({
                'type': 'webauthn.get',
                'challenge': options['challenge'],
              }),
            ),
          ),
          'userHandle': _b64(key.userHandle),
        },
        'clientExtensionResults': {
          'prf': _prf(key, _salt(options), made: false),
        },
      }),
    );
  }
}

final class const _Key({
  required final Uint8List id,
  required final String rpId,
  required final Uint8List userHandle,
  required final Uint8List secret,
});
