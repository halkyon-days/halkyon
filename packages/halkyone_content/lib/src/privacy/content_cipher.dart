import 'dart:developer';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:halkyone_content/src/privacy/off_thread.dart';
import 'package:halkyone_content/src/privacy/unlocked_account_keys.dart';
import 'package:halkyone_keys/halkyone_keys.dart';
import 'package:sodium/sodium_sumo.dart';

/// A row's content sealed with a data key (ADR 0019): what goes into ADR
/// 0002's envelope, `keyId`, `nonce` and `payload`, the payload holding the
/// author's signature (64 bytes), then the ciphertext.
final class const SealedPayload({
  /// The data key's ID.
  required final String keyId,

  /// XChaCha20-Poly1305's nonce, random for every sealing.
  required final Uint8List nonce,

  /// The signature, then the ciphertext.
  required final Uint8List payload,
}) with Equatable {
  @override
  List<Object?> get props => [keyId, nonce, payload];
}

/// Seals and opens content with the person's data keys (ADR 0019), each
/// sealed to their account and kept open here, in libsodium's guarded
/// memory, while their data is open. Every key is the account's own, so
/// content is signed by the account and checked against it. A fake in
/// tests.
abstract interface class ContentCipher() {
  /// Gets ready to work for the account whose keys are [account]; once,
  /// before anything else.
  Future<void> unlock(UnlockedAccountKeys account);

  /// A new data key named [keyId], kept open here, and sealed to the
  /// account (signed by it), as its row keeps it.
  Uint8List newKey(String keyId);

  /// Opens [sealed] as the data key [keyId], kept open here from then on;
  /// false where it doesn't open (another account's, sealed under another
  /// ID, changed). Throws a [StateError] before [unlock].
  bool openKey(String keyId, Uint8List sealed);

  /// Whether the key [keyId] is open here.
  bool has(String keyId);

  /// The account's own public keys. Throws a [StateError] before [unlock].
  PublicKeys get ownKeys;

  /// The open key [keyId] sealed to another account, whose public keys are
  /// [to], and signed by this one (Halkyon's ADR 0044, D3): for a member of
  /// a space shared with them. Throws a [StateError] for a key not open
  /// here.
  Uint8List sealKeyTo(String keyId, PublicKeys to);

  /// Opens [sealed] as the data key [keyId] another account sealed to this
  /// one, checked against that account's signing key [sealedBy], kept open
  /// here from then on; false where it doesn't open (not sealed to this
  /// account, sealed or signed by another, changed). Throws a [StateError]
  /// before [unlock].
  bool openSharedKey(
    String keyId,
    Uint8List sealed, {
    required Uint8List sealedBy,
  });

  /// The safety code of this account and the one whose public keys are
  /// [other] (halkyone_keys' `safetyCode`, ADR 0044, D18), the same on both
  /// sides. Throws a [StateError] before [unlock].
  String safetyCodeWith(PublicKeys other);

  /// [plain] sealed with the key [keyId] for the [context] it is stored in
  /// (its table, row and column), so it opens nowhere else. Throws a
  /// [StateError] for a key not open here.
  SealedPayload seal(
    Uint8List plain, {
    required String keyId,
    required List<int> context,
  });

  /// What [sealed] holds, for the [context] it is stored in; null where it
  /// doesn't open: its key isn't open here, its signature isn't the
  /// account's (or, for a key with signers trusted, none of theirs), it was
  /// changed, or it belongs to another row.
  Uint8List? unseal(SealedPayload sealed, {required List<int> context});

  /// Each of [items] opened as [unseal] opens it, in order, off this
  /// isolate where there is another (the developer's, 18 Nov 2026): a
  /// library's rows, too many to open on the isolate that draws the screen.
  Future<List<Uint8List?>> unsealAll(
    List<({SealedPayload sealed, List<int> context})> items,
  );

  /// Whether each of [items]' signature is the account's over its message,
  /// as [verify] answers, in order, off this isolate where there is another.
  Future<List<bool>> verifyAll(
    List<({List<int> message, List<int> signature})> items,
  );

  /// Takes content sealed with the key [keyId] as genuine when any of
  /// [signers] (signing public keys) signed it, in place of the account
  /// alone (Halkyon's ADR 0044, D20): a shared space's key, with which
  /// every member writes. Replaces what was trusted for it before.
  void trustSigners(String keyId, List<Uint8List> signers);

  /// The account's signature (64 bytes) over [message]: a readable row's,
  /// which tells a row a device of the account wrote from one the instance
  /// made up (ADR 0019, the reading). Throws a [StateError] before
  /// [unlock].
  Uint8List sign(List<int> message);

  /// Whether [signature] is the account's over [message], or the signing
  /// public key [by]'s where given (a shared space's member's, Myrmex's ADR
  /// 0052, D8); false before [unlock].
  bool verify(List<int> message, List<int> signature, {Uint8List? by});

  /// The ID of the row named [name], keyed by the account (halkyone_keys'
  /// `keyedRowId`, Taygete's ADR 0030, D57): the same on each of its
  /// devices, and nothing of [name] read from it by the instance. Throws a
  /// [StateError] before [unlock].
  String rowId(String name);

  /// Wipes every key kept open here.
  void dispose();
}

/// [ContentCipher] with libsodium (halkyone_keys), on the isolate it is used
/// on: rows are sealed and opened one by one as they are read and written,
/// too many for an isolate each.
class SodiumContentCipher() implements ContentCipher {
  SodiumSumo? _sodium;
  AccountKeys? _account;
  final _keys = <String, DataKey>{};

  /// The signers trusted for each shared key, by its ID ([trustSigners]).
  final _signers = <String, List<Uint8List>>{};

  @override
  Future<void> unlock(UnlockedAccountKeys account) async {
    final sodium = _sodium ??= await SodiumSumoInit.init();
    _account?.dispose();
    _account = AccountKeys.fromSecretKeys(
      sodium,
      encryptionSecretKey: account.encryptionSecretKey,
      signingSecretKey: account.signingSecretKey,
    );
  }

  @override
  Uint8List newKey(String keyId) {
    final (sodium, account) = _unlocked();
    final key = DataKey.generate(sodium, keyId);
    _keys.remove(keyId)?.dispose();
    _keys[keyId] = key;
    return sealDataKey(
      sodium,
      key,
      to: account.encryptionPublicKey,
      sealer: account,
    );
  }

  @override
  bool openKey(String keyId, Uint8List sealed) {
    final (sodium, account) = _unlocked();
    try {
      final key = openDataKey(
        sodium,
        sealed,
        keyId: keyId,
        keys: account,
        sealedBy: account.signingPublicKey,
      );
      _keys.remove(keyId)?.dispose();
      _keys[keyId] = key;
      return true;
    } on KeyRefused catch (refused) {
      log('A data key not opened: ${refused.reason.name}', name: 'Privacy');
      return false;
    }
  }

  @override
  bool has(String keyId) => _keys.containsKey(keyId);

  @override
  PublicKeys get ownKeys {
    final (_, account) = _unlocked();
    return (
      encryption: account.encryptionPublicKey,
      signing: account.signingPublicKey,
    );
  }

  @override
  Uint8List sealKeyTo(String keyId, PublicKeys to) {
    final (sodium, account) = _unlocked();
    final key = _keys[keyId];
    if (key == null) {
      throw StateError('The data key $keyId is not open');
    }
    return sealDataKey(sodium, key, to: to.encryption, sealer: account);
  }

  @override
  bool openSharedKey(
    String keyId,
    Uint8List sealed, {
    required Uint8List sealedBy,
  }) {
    final (sodium, account) = _unlocked();
    try {
      final key = openDataKey(
        sodium,
        sealed,
        keyId: keyId,
        keys: account,
        sealedBy: sealedBy,
      );
      _keys.remove(keyId)?.dispose();
      _keys[keyId] = key;
      return true;
    } on KeyRefused catch (refused) {
      log(
        'A shared data key not opened: ${refused.reason.name}',
        name: 'Privacy',
      );
      return false;
    }
  }

  @override
  String safetyCodeWith(PublicKeys other) {
    final (sodium, _) = _unlocked();
    return safetyCode(sodium, ownKeys, other);
  }

  @override
  SealedPayload seal(
    Uint8List plain, {
    required String keyId,
    required List<int> context,
  }) {
    final (sodium, account) = _unlocked();
    final key = _keys[keyId];
    if (key == null) {
      throw StateError('The data key $keyId is not open');
    }
    final sealed = sealContent(
      sodium,
      plainText: plain,
      dataKey: key,
      author: account,
      context: context,
    );
    return SealedPayload(
      keyId: keyId,
      nonce: Uint8List.fromList(sealed.nonce),
      payload: Uint8List(sealed.signature.length + sealed.payload.length)
        ..setAll(0, sealed.signature)
        ..setAll(sealed.signature.length, sealed.payload),
    );
  }

  @override
  Uint8List? unseal(SealedPayload sealed, {required List<int> context}) {
    final sodium = _sodium;
    final account = _account;
    final key = _keys[sealed.keyId];
    if (sodium == null || account == null || key == null) {
      return null;
    }
    final signatureBytes = sodium.crypto.sign.bytes;
    if (sealed.payload.length < signatureBytes) {
      return null;
    }
    final content = SealedContent(
      keyId: sealed.keyId,
      nonce: sealed.nonce,
      payload: Uint8List.sublistView(sealed.payload, signatureBytes),
      signature: Uint8List.sublistView(sealed.payload, 0, signatureBytes),
    );
    for (final signer in _signers[sealed.keyId] ?? [account.signingPublicKey]) {
      try {
        return openContent(
          sodium,
          content,
          dataKey: key,
          authorSigningPublicKey: signer,
          context: context,
        );
      } on KeyRefused {
        // Another signer may have signed it.
      }
    }
    return null;
  }

  /// Up to how many items open here rather than on an isolate of their own,
  /// which takes some milliseconds to start.
  static const _openedHere = 64;

  @override
  Future<List<Uint8List?>> unsealAll(
    List<({SealedPayload sealed, List<int> context})> items,
  ) async {
    final sodium = _sodium;
    final account = _account;
    if (sodium == null || account == null) {
      return [for (final _ in items) null];
    }
    final signatureBytes = sodium.crypto.sign.bytes;
    final toOpen = <ContentToOpen>[];
    final at = <int>[];
    for (final (index, (:sealed, :context)) in items.indexed) {
      if (sealed.payload.length >= signatureBytes &&
          _keys.containsKey(sealed.keyId)) {
        at.add(index);
        toOpen.add((
          sealed: SealedContent(
            keyId: sealed.keyId,
            nonce: sealed.nonce,
            payload: Uint8List.sublistView(sealed.payload, signatureBytes),
            signature: Uint8List.sublistView(sealed.payload, 0, signatureBytes),
          ),
          context: context,
        ));
      }
    }
    final opened = List<Uint8List?>.filled(items.length, null);
    if (toOpen.isEmpty) {
      return opened;
    }
    final keyIds = {for (final (:sealed, context: _) in toOpen) sealed.keyId};
    // Copies of the keys for this batch, wiped once it is done.
    final dataKeys = {
      for (final keyId in keyIds) keyId: _keys[keyId]!.key.extractBytes(),
    };
    final signers = {
      for (final keyId in keyIds)
        keyId: _signers[keyId] ?? [account.signingPublicKey],
    };
    try {
      final results = toOpen.length <= _openedHere
          ? openContents(
              sodium,
              toOpen,
              dataKeys: dataKeys,
              signers: signers,
            )
          : await _openElsewhere(toOpen, dataKeys, signers);
      for (final (index, result) in results.indexed) {
        opened[at[index]] = result;
      }
      return opened;
    } finally {
      for (final bytes in dataKeys.values) {
        bytes.fillRange(0, bytes.length, 0);
      }
    }
  }

  /// [items] opened on an isolate of their own, which knows nothing of this
  /// cipher but the keys and signers it is given.
  static Future<List<Uint8List?>> _openElsewhere(
    List<ContentToOpen> items,
    Map<String, Uint8List> dataKeys,
    Map<String, List<Uint8List>> signers,
  ) => offThread(
    () async => openContents(
      await SodiumSumoInit.init(),
      items,
      dataKeys: dataKeys,
      signers: signers,
    ),
  );

  @override
  Future<List<bool>> verifyAll(
    List<({List<int> message, List<int> signature})> items,
  ) async {
    final sodium = _sodium;
    final account = _account;
    if (sodium == null || account == null) {
      return [for (final _ in items) false];
    }
    final signatures = [
      for (final (:message, :signature) in items)
        (message: message, signature: signature),
    ];
    final publicKey = account.signingPublicKey;
    if (signatures.length <= _openedHere) {
      return verifySignatures(sodium, signatures, publicKey: publicKey);
    }
    return await _verifyElsewhere(signatures, publicKey);
  }

  /// [signatures] checked on an isolate of their own against [publicKey].
  static Future<List<bool>> _verifyElsewhere(
    List<SignatureToCheck> signatures,
    Uint8List publicKey,
  ) => offThread(
    () async => verifySignatures(
      await SodiumSumoInit.init(),
      signatures,
      publicKey: publicKey,
    ),
  );

  @override
  void trustSigners(String keyId, List<Uint8List> signers) => _signers[keyId] =
      [for (final signer in signers) Uint8List.fromList(signer)];

  @override
  Uint8List sign(List<int> message) {
    final (sodium, account) = _unlocked();
    return Uint8List.fromList(
      sodium.crypto.sign.detached(
        message: Uint8List.fromList(message),
        secretKey: account.signing.secretKey,
      ),
    );
  }

  @override
  bool verify(List<int> message, List<int> signature, {Uint8List? by}) {
    final sodium = _sodium;
    final account = _account;
    if (sodium == null ||
        account == null ||
        signature.length != sodium.crypto.sign.bytes) {
      return false;
    }
    return sodium.crypto.sign.verifyDetached(
      message: Uint8List.fromList(message),
      signature: Uint8List.fromList(signature),
      publicKey: by ?? account.signingPublicKey,
    );
  }

  @override
  String rowId(String name) {
    final (sodium, account) = _unlocked();
    return keyedRowId(sodium, account, name);
  }

  @override
  void dispose() {
    for (final key in _keys.values) {
      key.dispose();
    }
    _keys.clear();
    _signers.clear();
    _account?.dispose();
    _account = null;
  }

  (SodiumSumo, AccountKeys) _unlocked() => switch ((_sodium, _account)) {
    (final sodium?, final account?) => (sodium, account),
    _ => throw StateError('Not unlocked'),
  };
}
