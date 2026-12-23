import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hashes;
import 'package:cryptography/cryptography.dart';
import 'package:halkyone_base_server/src/passkey/webauthn.dart';
import 'package:halkyone_base_server/src/push/web_push_crypto.dart';
import 'package:pointycastle/ecc/curves/secp256r1.dart';
import 'package:pointycastle/export.dart'
    show
        AsymmetricKeyPair,
        ECDSASigner,
        ECPrivateKey,
        ECSignature,
        HMac,
        PrivateKeyParameter,
        RSAPrivateKey,
        RSAPublicKey,
        RSASigner,
        SHA256Digest;

/// Present and verified, as every good answer is.
const presentAndVerified = 0x05;

/// The bytes of a CBOR value: whole numbers, text, bytes, lists and maps.
Uint8List cborOf(Object? value) {
  List<int> head(int major, int length) => switch (length) {
    < 24 => [major << 5 | length],
    < 256 => [major << 5 | 24, length],
    < 65536 => [major << 5 | 25, length >> 8, length & 0xff],
    _ => throw UnimplementedError(),
  };
  return Uint8List.fromList(switch (value) {
    final int number when number >= 0 => head(0, number),
    final int number => head(1, -1 - number),
    final Uint8List bytes => [...head(2, bytes.length), ...bytes],
    final String text => [
      ...head(3, utf8.encode(text).length),
      ...utf8.encode(text),
    ],
    final Map<Object?, Object?> map => [
      ...head(5, map.length),
      for (final MapEntry(:key, :value) in map.entries) ...[
        ...cborOf(key),
        ...cborOf(value),
      ],
    ],
    false => [0xf4],
    true => [0xf5],
    null => [0xf6],
    _ => throw UnimplementedError(),
  });
}

/// A signing key of an authenticator: its COSE key, and how it signs.
typedef SoftKey = ({
  Uint8List cose,
  Future<Uint8List> Function(Uint8List message) sign,
});

/// An ES256 key, as most passkeys have.
SoftKey softEs256Key() {
  final pair = newVapidKeys();
  return (
    cose: cborOf({
      1: 2,
      3: -7,
      -1: 1,
      -2: pair.public.sublist(1, 33),
      -3: pair.public.sublist(33),
    }),
    sign: (message) async {
      final signer = ECDSASigner(SHA256Digest(), HMac(SHA256Digest(), 64))
        ..init(
          true,
          PrivateKeyParameter(
            ECPrivateKey(_integer(pair.private), ECCurve_secp256r1()),
          ),
        );
      final signature = signer.generateSignature(message) as ECSignature;
      final numbers = [..._der(signature.r), ..._der(signature.s)];
      return Uint8List.fromList([0x30, numbers.length, ...numbers]);
    },
  );
}

/// An Ed25519 key.
Future<SoftKey> softEd25519Key() async {
  final pair = await Ed25519().newKeyPair();
  final public = await pair.extractPublicKey();
  return (
    cose: cborOf({1: 1, 3: -8, -1: 6, -2: Uint8List.fromList(public.bytes)}),
    sign: (Uint8List message) async => Uint8List.fromList(
      (await Ed25519().sign(message, keyPair: pair)).bytes,
    ),
  );
}

/// [pair] as an RS256 key.
SoftKey softRs256Key(AsymmetricKeyPair<RSAPublicKey, RSAPrivateKey> pair) {
  final signer = RSASigner(SHA256Digest(), '0609608648016503040201')
    ..init(true, PrivateKeyParameter<RSAPrivateKey>(pair.privateKey));
  return (
    cose: cborOf({
      1: 3,
      3: -257,
      -1: _bytes(pair.publicKey.modulus!),
      -2: _bytes(pair.publicKey.exponent!),
    }),
    sign: (message) async => signer.generateSignature(message).bytes,
  );
}

/// What a device sends of a passkey just made, in WebAuthn's JSON, with
/// [extensions] as its extensions' results.
String madeJson(
  SoftPasskey passkey,
  ({Uint8List clientData, Uint8List attestation}) made, {
  Map<String, Object?> extensions = const {
    'prf': {'enabled': true},
  },
}) => jsonEncode({
  'id': base64UrlOf(passkey.id),
  'rawId': base64UrlOf(passkey.id),
  'type': 'public-key',
  'response': {
    'clientDataJSON': base64UrlOf(made.clientData),
    'attestationObject': base64UrlOf(made.attestation),
  },
  'clientExtensionResults': extensions,
});

/// What a device sends of [passkey]'s answer for the account whose ID is
/// [userHandle].
String answerJson(
  SoftPasskey passkey,
  ({Uint8List clientData, Uint8List data, Uint8List signature}) answer, {
  required Uint8List userHandle,
  Map<String, Object?> extensions = const {},
}) => jsonEncode({
  'id': base64UrlOf(passkey.id),
  'rawId': base64UrlOf(passkey.id),
  'type': 'public-key',
  'response': {
    'clientDataJSON': base64UrlOf(answer.clientData),
    'authenticatorData': base64UrlOf(answer.data),
    'signature': base64UrlOf(answer.signature),
    'userHandle': base64UrlOf(userHandle),
  },
  'clientExtensionResults': extensions,
});

/// The challenge [options] (WebAuthn's JSON) ask a passkey to answer.
Uint8List challengeOf(String options) => bytesOfBase64Url(
  (jsonDecode(options) as Map<String, Object?>)['challenge']! as String,
);

/// A passkey in software, for the domain [rpId] and used from [origin]: it
/// answers as an authenticator does, or as one that lies where a call says
/// so.
class SoftPasskey(
  final SoftKey key, {
  required final String rpId,
  required final String origin,
  Uint8List? id,

  /// Its flags besides the credential's own: present, verified, and able to
  /// be backed up or not.
  final int flags = presentAndVerified,

  /// How often it signed; null for one that keeps no counter.
  var int? counter,
}) {
  final Uint8List id = id ?? _random(32);
  final Uint8List aaguid = Uint8List(16);

  Uint8List _clientData(
    String type,
    Uint8List challenge, {
    String? origin,
    Map<String, Object?> besides = const {},
  }) => utf8.encode(
    jsonEncode({
      'type': type,
      'challenge': base64UrlOf(challenge),
      'origin': origin ?? this.origin,
      'crossOrigin': false,
      ...besides,
    }),
  );

  Uint8List _data({String? rpId, int? flags, List<int> after = const []}) {
    final count = counter ?? 0;
    return Uint8List.fromList([
      ...hashes.sha256.convert(utf8.encode(rpId ?? this.rpId)).bytes,
      flags ?? this.flags,
      ...(ByteData(4)..setUint32(0, count)).buffer.asUint8List(),
      ...after,
    ]);
  }

  /// The credential made for [challenge].
  ({Uint8List clientData, Uint8List attestation}) make(
    Uint8List challenge, {
    String type = 'webauthn.create',
    String? origin,
    String? rpId,
    int? flags,
    Uint8List? cose,
    List<int> trailing = const [],
    Map<String, Object?> besides = const {},
  }) => (
    clientData: _clientData(type, challenge, origin: origin, besides: besides),
    attestation: cborOf({
      'fmt': 'none',
      'attStmt': const <Object?, Object?>{},
      'authData': _data(
        rpId: rpId,
        flags: (flags ?? this.flags) | 0x40,
        after: [
          ...aaguid,
          id.length >> 8,
          id.length & 0xff,
          ...id,
          ...cose ?? key.cose,
          ...trailing,
        ],
      ),
    }),
  );

  /// The sign-in for [challenge], counted.
  Future<({Uint8List clientData, Uint8List data, Uint8List signature})> answer(
    Uint8List challenge, {
    String type = 'webauthn.get',
    String? origin,
    String? rpId,
    int? flags,
    SoftKey? signedBy,
    Map<String, Object?> besides = const {},
  }) async {
    if (counter case final count?) {
      counter = count + 1;
    }
    final client = _clientData(
      type,
      challenge,
      origin: origin,
      besides: besides,
    );
    final data = _data(rpId: rpId, flags: flags);
    return (
      clientData: client,
      data: data,
      signature: await (signedBy ?? key).sign(
        Uint8List.fromList([...data, ...hashes.sha256.convert(client).bytes]),
      ),
    );
  }
}

List<int> _der(BigInt number) {
  final bytes = _bytes(number);
  final padded = bytes.first & 0x80 == 0 ? bytes : [0, ...bytes];
  return [0x02, padded.length, ...padded];
}

BigInt _integer(List<int> bytes) =>
    bytes.fold(BigInt.zero, (value, byte) => (value << 8) | BigInt.from(byte));

Uint8List _bytes(BigInt number) {
  final bytes = <int>[];
  for (var rest = number; rest > BigInt.zero; rest >>= 8) {
    bytes.add((rest & BigInt.from(0xff)).toInt());
  }
  return Uint8List.fromList(bytes.reversed.toList());
}

final _secure = Random.secure();

Uint8List _random(int length) =>
    Uint8List.fromList([for (var i = 0; i < length; i++) _secure.nextInt(256)]);
