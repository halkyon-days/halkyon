import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hashes;
import 'package:cryptography/cryptography.dart';
import 'package:halkyone_base_server/src/push/web_push_crypto.dart'
    show isP256Point, verifyEs256;
import 'package:pointycastle/export.dart'
    show
        PublicKeyParameter,
        RSAPublicKey,
        RSASignature,
        RSASigner,
        SHA256Digest;

// What a relying party checks of a passkey (WebAuthn Level 3, sections 7.1
// and 7.2; ADR 0077; ADR 0084, D15), in our own Dart: serverpod_auth_idp's
// passkey provider checks the challenge and the signature alone. Nothing here
// touches a database; `passkeys.dart` keeps what these answer.
//
// Attestation is asked for as `none` and its statement never read: which
// make of authenticator a passkey lives in decides nothing here.

/// A passkey's answer that doesn't hold; what is wrong, for the log alone.
/// Whoever answered hears only that it doesn't verify.
final class const WebAuthnRefused(final String message) implements Exception {
  @override
  String toString() => 'WebAuthnRefused($message)';
}

/// What a passkey's answers are held to: the domain they are for and where
/// they may come from.
final class const RelyingParty({
  /// The instance's host, which every passkey made for it is bound to.
  required final String id,

  /// The origins taken, exactly: the instance's own, and its app's
  /// `android:apk-key-hash:…`.
  required final Set<String> origins,
});

/// The signature algorithms taken, by their COSE number, in the order they
/// are offered: Ed25519, ES256 and RS256, which between them every
/// authenticator speaks.
const passkeyAlgorithms = [-8, -7, -257];

/// A passkey as it was made: what every later answer of it is held to.
final class const MadePasskey({
  /// The credential's ID (WebAuthn's rawId, 1 to 1023 bytes).
  required final Uint8List id,

  /// Its public key, as the COSE key it came as.
  required final Uint8List publicKey,

  /// Its signature counter; zero where it keeps none, as synced ones do.
  required final int signCount,

  /// The 16 bytes that may name its password manager.
  required final Uint8List aaguid,

  /// Whether it may be backed up (synced), which never changes.
  required final bool backupEligible,
});

const _userPresent = 0x01;
const _userVerified = 0x04;
const _backupEligible = 0x08;
const _backedUp = 0x10;
const _attestedData = 0x40;
const _extensionData = 0x80;

/// The longest credential ID (WebAuthn, section 5.8.3).
const maxCredentialIdLength = 1023;

/// Checks a passkey just made for [challenge] (section 7.1): made, not
/// signed in with; for this [challenge], from one of [party]'s origins and
/// in no frame of another's page; for [party]'s domain; the person there and
/// verified (their finger, face or PIN); and its key one of
/// [passkeyAlgorithms]. [rawId] is the ID the answer names.
///
/// Throws [WebAuthnRefused] where any of it doesn't hold.
MadePasskey verifyPasskeyMade({
  required Uint8List rawId,
  required Uint8List clientDataJson,
  required Uint8List attestationObject,
  required Uint8List challenge,
  required RelyingParty party,
}) {
  _checkClientData(
    clientDataJson,
    type: 'webauthn.create',
    challenge: challenge,
    party: party,
  );
  final Object? attestation;
  try {
    attestation = _Cbor(attestationObject).whole();
  } on FormatException catch (error) {
    throw WebAuthnRefused('attestation object: ${error.message}');
  }
  final Uint8List authData;
  if (attestation case {
    'fmt': String _,
    'attStmt': Map<Object?, Object?> _,
    'authData': final Uint8List data,
  }) {
    authData = data;
  } else {
    throw const WebAuthnRefused('attestation object: not one');
  }
  final data = _AuthenticatorData.read(authData, party: party);
  final attested = data.attested;
  if (attested == null) {
    throw const WebAuthnRefused('no credential in it');
  }
  if (!_same(attested.id, rawId)) {
    throw const WebAuthnRefused('another credential than it names');
  }
  // Read once now, so that no key is kept that could never check anything.
  _PublicKey.read(attested.publicKey);
  return MadePasskey(
    id: attested.id,
    publicKey: attested.publicKey,
    signCount: data.signCount,
    aaguid: attested.aaguid,
    backupEligible: data.has(_backupEligible),
  );
}

/// Checks a sign-in for [challenge] by the passkey kept with [publicKey],
/// [signCount] and [backupEligible] (section 7.2), and returns its counter
/// now: signed in with, not made; for this [challenge], from one of
/// [party]'s origins and in no frame of another's page; for [party]'s
/// domain; the person there and verified; signed by the passkey's key; and,
/// where it counts its signatures, counted on: a counter that stands still
/// or goes back is a copy's, so refused.
///
/// Throws [WebAuthnRefused] where any of it doesn't hold.
Future<int> verifyPasskeyAnswer({
  required Uint8List clientDataJson,
  required Uint8List authenticatorData,
  required Uint8List signature,
  required Uint8List challenge,
  required RelyingParty party,
  required Uint8List publicKey,
  required int signCount,
  required bool backupEligible,
}) async {
  _checkClientData(
    clientDataJson,
    type: 'webauthn.get',
    challenge: challenge,
    party: party,
  );
  final data = _AuthenticatorData.read(authenticatorData, party: party);
  if (data.has(_backupEligible) != backupEligible) {
    throw const WebAuthnRefused('its backup eligibility changed');
  }
  final signed = Uint8List.fromList([
    ...authenticatorData,
    ...hashes.sha256.convert(clientDataJson).bytes,
  ]);
  if (!await _PublicKey.read(publicKey).verifies(signed, signature)) {
    throw const WebAuthnRefused('its signature is another key’s');
  }
  if ((data.signCount != 0 || signCount != 0) && data.signCount <= signCount) {
    throw const WebAuthnRefused('its counter did not go on');
  }
  return data.signCount;
}

/// The Android origin of an app signed with the certificate whose SHA-256 is
/// [certificateSha256] (as keytool prints it, with colons or without):
/// what Credential Manager gives a passkey's answer. Throws an
/// [ArgumentError] for what is no SHA-256.
String androidOrigin(String certificateSha256) {
  final hex = certificateSha256.replaceAll(':', '');
  if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(hex)) {
    throw ArgumentError.value(
      certificateSha256,
      'certificateSha256',
      'is no SHA-256',
    );
  }
  final digest = [
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ];
  return 'android:apk-key-hash:${base64UrlOf(digest)}';
}

/// [bytes] in base64url without padding, as WebAuthn's JSON writes them.
String base64UrlOf(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

/// The bytes [text] is in base64url, unpadded as WebAuthn's JSON has it;
/// throws a [FormatException] for anything else.
Uint8List bytesOfBase64Url(String text) {
  if (!RegExp(r'^[A-Za-z0-9_-]*$').hasMatch(text)) {
    throw const FormatException('not base64url');
  }
  return base64Url.decode(base64Url.normalize(text));
}

/// Checks the client data, what the browser or the system says of the
/// ceremony it ran, which the passkey signed.
void _checkClientData(
  Uint8List json, {
  required String type,
  required Uint8List challenge,
  required RelyingParty party,
}) {
  final Object? data;
  try {
    data = jsonDecode(utf8.decode(json));
  } on FormatException {
    throw const WebAuthnRefused('client data: not JSON');
  }
  if (data is! Map<String, Object?>) {
    throw const WebAuthnRefused('client data: not an object');
  }
  if (data['type'] != type) {
    throw const WebAuthnRefused('client data: of another ceremony');
  }
  final Uint8List answered;
  try {
    answered = switch (data['challenge']) {
      final String text => bytesOfBase64Url(text),
      _ => throw const FormatException(),
    };
  } on FormatException {
    throw const WebAuthnRefused('client data: no challenge');
  }
  if (challenge.isEmpty || !_same(answered, challenge)) {
    throw const WebAuthnRefused('client data: another challenge');
  }
  if (!party.origins.contains(data['origin'])) {
    throw const WebAuthnRefused('client data: from another origin');
  }
  if (data['crossOrigin'] == true || data['topOrigin'] != null) {
    throw const WebAuthnRefused("client data: in another page's frame");
  }
}

/// What the authenticator says (section 6.1).
class _AuthenticatorData._({
  required final int _flags,
  required final int signCount,
  required final ({Uint8List aaguid, Uint8List id, Uint8List publicKey})?
  attested,
}) {
  /// Reads [bytes], held to [party]'s domain, with the person present and
  /// verified; refused with anything left over.
  factory read(Uint8List bytes, {required RelyingParty party}) {
    if (bytes.length < 37) {
      throw const WebAuthnRefused('authenticator data: too short');
    }
    final hash = hashes.sha256.convert(utf8.encode(party.id)).bytes;
    if (!_same(Uint8List.sublistView(bytes, 0, 32), hash)) {
      throw const WebAuthnRefused("authenticator data: another domain's");
    }
    final flags = bytes[32];
    if (flags & _userPresent == 0) {
      throw const WebAuthnRefused('authenticator data: nobody there');
    }
    if (flags & _userVerified == 0) {
      throw const WebAuthnRefused('authenticator data: nobody verified');
    }
    if (flags & _backedUp != 0 && flags & _backupEligible == 0) {
      throw const WebAuthnRefused('authenticator data: backed up, not able to');
    }
    final signCount = ByteData.sublistView(bytes, 33, 37).getUint32(0);
    var at = 37;
    ({Uint8List aaguid, Uint8List id, Uint8List publicKey})? attested;
    try {
      if (flags & _attestedData != 0) {
        if (bytes.length < at + 18) {
          throw const FormatException('cut short');
        }
        final aaguid = bytes.sublist(at, at + 16);
        final length = ByteData.sublistView(bytes, at + 16).getUint16(0);
        at += 18;
        if (length < 1 ||
            length > maxCredentialIdLength ||
            bytes.length < at + length) {
          throw const FormatException("the credential's ID");
        }
        final id = bytes.sublist(at, at + length);
        at += length;
        final key = _Cbor(bytes, at)..value();
        attested = (
          aaguid: aaguid,
          id: id,
          publicKey: bytes.sublist(at, key.at),
        );
        at = key.at;
      }
      if (flags & _extensionData != 0) {
        final extensions = _Cbor(bytes, at);
        if (extensions.value() is! Map) {
          throw const FormatException('its extensions');
        }
        at = extensions.at;
      }
    } on FormatException catch (error) {
      throw WebAuthnRefused('authenticator data: ${error.message}');
    }
    if (at != bytes.length) {
      throw const WebAuthnRefused('authenticator data: more than there is');
    }
    return _AuthenticatorData._(
      flags: flags,
      signCount: signCount,
      attested: attested,
    );
  }

  bool has(int flag) => _flags & flag != 0;
}

/// A passkey's public key, one of [passkeyAlgorithms].
sealed class const _PublicKey() {
  /// Reads the COSE key [cose] (RFC 9052, 9053); refused for any other kind,
  /// a point off its curve or a weak RSA key.
  factory read(Uint8List cose) {
    final Object? key;
    try {
      key = _Cbor(cose).whole();
    } on FormatException catch (error) {
      throw WebAuthnRefused('public key: ${error.message}');
    }
    switch (key) {
      case {
            1: 2,
            3: -7,
            -1: 1,
            -2: final Uint8List x,
            -3: final Uint8List y,
          }
          when x.length == 32 && y.length == 32:
        final point = Uint8List.fromList([4, ...x, ...y]);
        if (isP256Point(point)) {
          return _Es256Key(point);
        }
      case {1: 1, 3: -8, -1: 6, -2: final Uint8List x} when x.length == 32:
        return _Ed25519Key(x);
      case {1: 3, 3: -257, -1: final Uint8List n, -2: final Uint8List e}
          when n.length >= 256 && n.length <= 1024 && e.isNotEmpty:
        final (modulus, exponent) = (_integer(n), _integer(e));
        if (modulus.bitLength >= 2048 &&
            modulus.isOdd &&
            exponent.isOdd &&
            exponent > BigInt.two &&
            exponent.bitLength <= 32) {
          return _Rs256Key(modulus, exponent);
        }
    }
    throw const WebAuthnRefused('public key: none taken here');
  }

  /// Whether [signature] is this key's over [message].
  Future<bool> verifies(Uint8List message, Uint8List signature);
}

final class const _Es256Key(final Uint8List _point) extends _PublicKey {
  @override
  Future<bool> verifies(Uint8List message, Uint8List signature) async {
    final plain = _plainEcdsa(signature);
    return plain != null && verifyEs256(message, plain, publicKey: _point);
  }
}

final class const _Ed25519Key(final Uint8List _x) extends _PublicKey {
  @override
  Future<bool> verifies(Uint8List message, Uint8List signature) async {
    if (signature.length != 64) {
      return false;
    }
    try {
      return await Ed25519().verify(
        message,
        signature: Signature(
          signature,
          publicKey: SimplePublicKey(_x, type: KeyPairType.ed25519),
        ),
      );
    } on Object {
      // A key that is no point of the curve.
      return false;
    }
  }
}

final class const _Rs256Key(final BigInt _modulus, final BigInt _exponent)
    extends _PublicKey {
  @override
  Future<bool> verifies(Uint8List message, Uint8List signature) async {
    // SHA-256's identifier, as PKCS #1 v1.5 signs it (RFC 8017, 9.2).
    final signer = RSASigner(SHA256Digest(), '0609608648016503040201')
      ..init(
        false,
        PublicKeyParameter<RSAPublicKey>(RSAPublicKey(_modulus, _exponent)),
      );
    try {
      return signer.verifySignature(message, RSASignature(signature));
    } on Object {
      return false;
    }
  }
}

/// An ECDSA signature as WebAuthn has it (ASN.1 DER, two integers) as `r`
/// and `s`, 32 bytes each; null for anything else, a longer form of the same
/// numbers too.
Uint8List? _plainEcdsa(Uint8List der) {
  if (der.length < 8 || der[0] != 0x30 || der[1] != der.length - 2) {
    return null;
  }
  final plain = Uint8List(64);
  var at = 2;
  for (final end in const [32, 64]) {
    if (at + 2 > der.length || der[at] != 0x02) {
      return null;
    }
    final length = der[at + 1];
    at += 2;
    if (length < 1 || length > 33 || at + length > der.length) {
      return null;
    }
    var number = Uint8List.sublistView(der, at, at + length);
    at += length;
    if (number[0] & 0x80 != 0) {
      return null; // negative
    }
    if (number[0] == 0) {
      if (number.length == 1 || number[1] & 0x80 == 0) {
        return null; // zero, or a zero more than it needs
      }
      number = Uint8List.sublistView(number, 1);
    }
    if (number.length > 32) {
      return null;
    }
    plain.setRange(end - number.length, end, number);
  }
  return at == der.length ? plain : null;
}

BigInt _integer(Uint8List bytes) => bytes.fold(
  BigInt.zero,
  (number, byte) => (number << 8) | BigInt.from(byte),
);

/// Whether [a] and [b] are the same bytes, compared in the same time
/// wherever they differ.
bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) {
    return false;
  }
  var differs = 0;
  for (var i = 0; i < a.length; i++) {
    differs |= a[i] ^ b[i];
  }
  return differs == 0;
}

/// Reads CBOR (RFC 8949) as CTAP2 writes it: whole lengths alone, no tags,
/// no floats, no key twice. Anything else, or more nested than an
/// authenticator's answer ever is, is a [FormatException].
class _Cbor(final Uint8List _bytes, [var int at = 0]) {
  static const _deepest = 8;

  /// The one value the bytes are, nothing after it.
  Object? whole() {
    final read = value();
    if (at != _bytes.length) {
      throw const FormatException('more after it');
    }
    return read;
  }

  /// The value at [at], which moves past it.
  Object? value([int depth = 0]) {
    if (depth > _deepest) {
      throw const FormatException('nested too deep');
    }
    final head = _byte();
    final major = head >> 5;
    if (major == 7) {
      return switch (head & 0x1f) {
        20 => false,
        21 => true,
        22 => null,
        _ => throw const FormatException('a value not taken'),
      };
    }
    final length = _length(head & 0x1f);
    switch (major) {
      case 0:
        return length;
      case 1:
        return -1 - length;
      case 2:
        return _take(length);
      case 3:
        return utf8.decode(_take(length));
      case 4:
        _fits(length);
        return [for (var i = 0; i < length; i++) value(depth + 1)];
      case 5:
        _fits(length);
        final map = <Object?, Object?>{};
        for (var i = 0; i < length; i++) {
          final key = value(depth + 1);
          if ((key is! int && key is! String) || map.containsKey(key)) {
            throw const FormatException('a key not taken');
          }
          map[key] = value(depth + 1);
        }
        return map;
      default:
        throw const FormatException('a tag');
    }
  }

  int _byte() {
    if (at >= _bytes.length) {
      throw const FormatException('cut short');
    }
    return _bytes[at++];
  }

  int _length(int info) {
    if (info < 24) {
      return info;
    }
    final size = switch (info) {
      24 => 1,
      25 => 2,
      26 => 4,
      _ => throw const FormatException('a length not taken'),
    };
    var length = 0;
    for (var i = 0; i < size; i++) {
      length = length << 8 | _byte();
    }
    return length;
  }

  /// Refuses a count of more than the bytes left could hold.
  void _fits(int count) {
    if (count > _bytes.length - at) {
      throw const FormatException('cut short');
    }
  }

  Uint8List _take(int length) {
    _fits(length);
    final taken = _bytes.sublist(at, at + length);
    at += length;
    return taken;
  }
}
