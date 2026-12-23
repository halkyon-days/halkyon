import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_content/src/privacy/content_cipher.dart';
import 'package:halkyone_content/src/privacy/unlocked_account_keys.dart';
import 'package:halkyone_keys/halkyone_keys.dart' show PublicKeys;

/// [ContentCipher] without libsodium, for tests: a key opens only on a
/// device unlocked for the account it was made for, and content only under
/// its key and for its context, as the real one; but nothing here keeps it
/// secret (each byte is flipped, so the plain text doesn't show).
class FakeContentCipher() implements ContentCipher {
  String? _account;
  PublicKeys? _ownKeys;

  /// The keys open here, by their ID, with the account they belong to.
  final Map<String, String> opened = {};

  /// The signers trusted for each shared key, by its ID ([trustSigners]),
  /// as their signing keys in base64.
  final _signers = <String, Set<String>>{};

  @override
  Future<void> unlock(UnlockedAccountKeys account) async {
    _account = base64Encode(account.signingPublicKey);
    _ownKeys = (
      encryption: account.encryptionPublicKey,
      signing: account.signingPublicKey,
    );
  }

  @override
  Uint8List newKey(String keyId) {
    final account = _unlocked();
    opened[keyId] = account;
    return Uint8List.fromList(utf8.encode('key|$account|$keyId'));
  }

  @override
  bool openKey(String keyId, Uint8List sealed) {
    final account = _unlocked();
    if (utf8.decode(sealed, allowMalformed: true) != 'key|$account|$keyId') {
      return false;
    }
    opened[keyId] = account;
    return true;
  }

  @override
  bool has(String keyId) => opened.containsKey(keyId);

  @override
  PublicKeys get ownKeys => _ownKeys ?? (throw StateError('Not unlocked'));

  @override
  Uint8List sealKeyTo(String keyId, PublicKeys to) {
    final account = _unlocked();
    if (!has(keyId)) {
      throw StateError('The data key $keyId is not open');
    }
    return Uint8List.fromList(
      utf8.encode('shared|${base64Encode(to.encryption)}|$keyId|$account'),
    );
  }

  @override
  bool openSharedKey(
    String keyId,
    Uint8List sealed, {
    required Uint8List sealedBy,
  }) {
    if (utf8.decode(sealed, allowMalformed: true) !=
        'shared|${base64Encode(ownKeys.encryption)}|$keyId|'
            '${base64Encode(sealedBy)}') {
      return false;
    }
    opened[keyId] = _unlocked();
    return true;
  }

  /// Both accounts' signing keys, in one order: alike on both sides, but
  /// not the real code's digits.
  @override
  String safetyCodeWith(PublicKeys other) => ([
    base64Encode(ownKeys.signing),
    base64Encode(other.signing),
  ]..sort()).join(' ');

  @override
  SealedPayload seal(
    Uint8List plain, {
    required String keyId,
    required List<int> context,
  }) {
    if (!has(keyId)) {
      throw StateError('The data key $keyId is not open');
    }
    final tag = _tag(keyId, _unlocked(), context);
    return SealedPayload(
      keyId: keyId,
      nonce: Uint8List(24),
      payload: Uint8List.fromList([
        tag.length >> 8,
        tag.length & 0xff,
        ...tag,
        for (final byte in plain) byte ^ 0xff,
      ]),
    );
  }

  @override
  Future<List<Uint8List?>> unsealAll(
    List<({SealedPayload sealed, List<int> context})> items,
  ) async => [
    for (final (:sealed, :context) in items) unseal(sealed, context: context),
  ];

  @override
  Future<List<bool>> verifyAll(
    List<({List<int> message, List<int> signature})> items,
  ) async => [
    for (final (:message, :signature) in items) verify(message, signature),
  ];

  @override
  Uint8List? unseal(SealedPayload sealed, {required List<int> context}) {
    final payload = sealed.payload;
    if (!has(sealed.keyId) || payload.length < 2) {
      return null;
    }
    final length = payload[0] << 8 | payload[1];
    if (payload.length < 2 + length) {
      return null;
    }
    final found = Uint8List.sublistView(payload, 2, 2 + length);
    final signed = (_signers[sealed.keyId] ?? {_unlocked()}).any((signer) {
      final tag = _tag(sealed.keyId, signer, context);
      return length == tag.length && _same(found, tag);
    });
    if (!signed) {
      return null;
    }
    return Uint8List.fromList([
      for (final byte in payload.skip(2 + length)) byte ^ 0xff,
    ]);
  }

  @override
  void trustSigners(String keyId, List<Uint8List> signers) =>
      _signers[keyId] = {for (final signer in signers) base64Encode(signer)};

  @override
  Uint8List sign(List<int> message) => _signatureOf(_unlocked(), message);

  /// [account]'s signature (its signing key in base64) over [message].
  Uint8List _signatureOf(String account, List<int> message) {
    final tag = utf8.encode('sig|$account|${base64Encode(message)}');
    // 64 bytes, as a real signature: a digest of what it signs, folded.
    final signature = Uint8List(64);
    for (var i = 0; i < tag.length; i++) {
      signature[i % 64] = (signature[i % 64] * 31 + tag[i]) & 0xff;
    }
    return signature;
  }

  @override
  bool verify(List<int> message, List<int> signature, {Uint8List? by}) =>
      _account != null &&
      signature.length == 64 &&
      _same(
        Uint8List.fromList(signature),
        _signatureOf(by == null ? _unlocked() : base64Encode(by), message),
      );

  /// A UUID of version 8 made from the account and [name], as the real
  /// one's form; but nothing here keys it.
  @override
  String rowId(String name) {
    final account = _unlocked();
    final bytes = Uint8List(16);
    final tag = utf8.encode('row|$account|$name');
    for (var i = 0; i < tag.length; i++) {
      bytes[i % 16] = (bytes[i % 16] * 31 + tag[i]) & 0xff;
    }
    bytes[6] = bytes[6] & 0x0f | 0x80;
    bytes[8] = bytes[8] & 0x3f | 0x80;
    final hex = [
      for (final byte in bytes) byte.toRadixString(16).padLeft(2, '0'),
    ].join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  @override
  void dispose() {
    opened.clear();
    _signers.clear();
  }

  String _unlocked() => _account ?? (throw StateError('Not unlocked'));

  /// What binds a payload to its key, the account that sealed it (its
  /// signing key in base64) and its context.
  Uint8List _tag(String keyId, String author, List<int> context) =>
      utf8.encode('$keyId|$author|${base64Encode(context)}');

  static bool _same(Uint8List a, Uint8List b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }
}
