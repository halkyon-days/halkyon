import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

/// A P-256 key pair: the private key's 32 bytes, the public key's
/// uncompressed point (65 bytes, `0x04` first).
typedef P256Keys = ({Uint8List private, Uint8List public});

final _curve = ECCurve_secp256r1();

/// The record size each push names: one record holds it all.
const _recordSize = 4096;

/// [plaintext] encrypted to a device (RFC 8291, `aes128gcm` of RFC 8188), as
/// the body of its push: under a key pair and salt of its own for each push
/// ([senderKeys] and [salt] given only by tests), to the device's
/// [uaPublic] key and [authSecret] (16 bytes), as it registered them
/// (Halkyon's ADR 0054, D11). Throws [ArgumentError] for a device key that
/// is not a point on P-256, or a secret of another length.
Uint8List encryptWebPush(
  List<int> plaintext, {
  required Uint8List uaPublic,
  required Uint8List authSecret,
  P256Keys? senderKeys,
  Uint8List? salt,
}) {
  if (authSecret.length != 16) {
    throw ArgumentError.value(authSecret.length, 'authSecret', 'not 16 bytes');
  }
  final device = _pointOf(uaPublic);
  final sender = senderKeys ?? newVapidKeys();
  final saltBytes = salt ?? _random(16);
  // RFC 8291, section 3.4: the shared secret, combined with the device's
  // secret and both public keys.
  final agreement = ECDHBasicAgreement()
    ..init(ECPrivateKey(_integer(sender.private), _curve));
  final shared = _bytes32(
    agreement.calculateAgreement(ECPublicKey(device, _curve)),
  );
  final keyInfo = [
    ...utf8.encode('WebPush: info'),
    0,
    ...uaPublic,
    ...sender.public,
  ];
  final ikm = _hkdf(salt: authSecret, ikm: shared, info: keyInfo, length: 32);
  // RFC 8188, section 2.2: the content's key and nonce.
  final prk = _hmac(saltBytes, ikm);
  final cek = _expand(prk, [
    ...utf8.encode('Content-Encoding: aes128gcm'),
    0,
  ], 16);
  final nonce = _expand(prk, [
    ...utf8.encode('Content-Encoding: nonce'),
    0,
  ], 12);
  final cipher = GCMBlockCipher(AESEngine())
    ..init(true, AEADParameters(KeyParameter(cek), 128, nonce, Uint8List(0)));
  // The last record's delimiter, 0x02, and no padding.
  final sealed = cipher.process(Uint8List.fromList([...plaintext, 2]));
  final header = BytesBuilder()
    ..add(saltBytes)
    ..add((ByteData(4)..setUint32(0, _recordSize)).buffer.asUint8List())
    ..addByte(sender.public.length)
    ..add(sender.public);
  return (header..add(sealed)).toBytes();
}

/// Whether [publicKey] and [authSecret] are a device's keys pushes can be encrypted to: an
/// uncompressed point on P-256 and a 16-byte secret.
bool areDeviceKeys(Uint8List publicKey, Uint8List authSecret) {
  if (authSecret.length != 16) {
    return false;
  }
  return _pointOrNull(publicKey) != null;
}

/// Whether [bytes] are an uncompressed point on P-256, a public key's: of its
/// group, and not its identity.
bool isP256Point(Uint8List bytes) => _pointOrNull(bytes) != null;

/// A new P-256 key pair: an instance's VAPID keys, or a push's own.
P256Keys newVapidKeys() {
  final generator = ECKeyGenerator()
    ..init(
      ParametersWithRandom(ECKeyGeneratorParameters(_curve), _secureRandom()),
    );
  final pair = generator.generateKeyPair();
  final private = pair.privateKey;
  final public = pair.publicKey;
  return (
    private: _bytes32(private.d!),
    public: public.Q!.getEncoded(false),
  );
}

/// The key pair whose private key is [private] (32 bytes).
P256Keys vapidKeysOf(Uint8List private) => (
  private: private,
  public: (_curve.G * _integer(private))!.getEncoded(false),
);

/// The `Authorization` header of a push to [endpoint], signed with the
/// instance's VAPID [keys] (RFC 8292): its audience the endpoint's origin,
/// [subject] the instance's address, valid 12 hours from [now].
String vapidAuthorization({
  required Uri endpoint,
  required String subject,
  required P256Keys keys,
  DateTime? now,
}) {
  final expires = (now ?? DateTime.now()).add(const Duration(hours: 12));
  String part(Object json) => _base64(utf8.encode(jsonEncode(json)));
  final signed =
      '${part({'typ': 'JWT', 'alg': 'ES256'})}.'
      '${part({
        'aud': endpoint.origin,
        'exp': expires.millisecondsSinceEpoch ~/ 1000,
        'sub': subject,
      })}';
  final signature = _signEs256(utf8.encode(signed), keys.private);
  return 'vapid t=$signed.${_base64(signature)}, k=${_base64(keys.public)}';
}

/// Whether [signature] (`r` and `s`, 32 bytes each) is [publicKey]'s ES256
/// signature of [message].
bool verifyEs256(
  List<int> message,
  Uint8List signature, {
  required Uint8List publicKey,
}) {
  if (signature.length != 64) {
    return false;
  }
  final verifier = ECDSASigner(SHA256Digest())
    ..init(false, PublicKeyParameter(ECPublicKey(_pointOf(publicKey), _curve)));
  return verifier.verifySignature(
    Uint8List.fromList(message),
    ECSignature(
      _integer(signature.sublist(0, 32)),
      _integer(signature.sublist(32)),
    ),
  );
}

Uint8List _signEs256(List<int> message, Uint8List private) {
  // Deterministic (RFC 6979): no randomness to go wrong.
  final signer = ECDSASigner(SHA256Digest(), HMac(SHA256Digest(), 64))
    ..init(true, PrivateKeyParameter(ECPrivateKey(_integer(private), _curve)));
  final signature =
      signer.generateSignature(Uint8List.fromList(message)) as ECSignature;
  return Uint8List.fromList([
    ..._bytes32(signature.r),
    ..._bytes32(signature.s),
  ]);
}

/// [bytes] as a point on P-256; [ArgumentError] where they aren't one.
ECPoint _pointOf(Uint8List bytes) =>
    _pointOrNull(bytes) ?? (throw ArgumentError('not a point on P-256'));

/// [bytes] as an uncompressed point on P-256, of its group and not its
/// identity; null where they aren't one.
ECPoint? _pointOrNull(Uint8List bytes) {
  if (bytes.length != 65 || bytes.first != 4) {
    return null;
  }
  final point = _decoded(bytes);
  if (point == null || point.isInfinity || !(point * _curve.n)!.isInfinity) {
    return null;
  }
  return point;
}

/// [bytes] decoded as a point, or null where pointycastle can't.
ECPoint? _decoded(Uint8List bytes) {
  try {
    return _curve.curve.decodePoint(bytes);
    // pointycastle throws Errors and Exceptions alike for a malformed point.
  } catch (_) {
    return null;
  }
}

Uint8List _hmac(List<int> key, List<int> data) {
  final mac = HMac(SHA256Digest(), 64)
    ..init(KeyParameter(Uint8List.fromList(key)));
  return mac.process(Uint8List.fromList(data));
}

/// HKDF-Expand for one block (RFC 5869), as every length here fits one.
Uint8List _expand(Uint8List prk, List<int> info, int length) =>
    _hmac(prk, [...info, 1]).sublist(0, length);

Uint8List _hkdf({
  required List<int> salt,
  required List<int> ikm,
  required List<int> info,
  required int length,
}) => _expand(_hmac(salt, ikm), info, length);

BigInt _integer(List<int> bytes) =>
    bytes.fold(BigInt.zero, (value, byte) => (value << 8) | BigInt.from(byte));

Uint8List _bytes32(BigInt value) {
  final bytes = Uint8List(32);
  var rest = value;
  for (var i = 31; i >= 0; i--) {
    bytes[i] = (rest & BigInt.from(0xff)).toInt();
    rest >>= 8;
  }
  return bytes;
}

String _base64(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

final _secure = Random.secure();

Uint8List _random(int length) =>
    Uint8List.fromList([for (var i = 0; i < length; i++) _secure.nextInt(256)]);

SecureRandom _secureRandom() =>
    FortunaRandom()..seed(KeyParameter(_random(32)));
