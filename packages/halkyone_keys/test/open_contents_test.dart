import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_keys/halkyone_keys.dart';
import 'package:halkyone_keys/src/open_contents_ffi.dart' as ffi;
import 'package:halkyone_keys/src/open_contents_portable.dart' as portable;
import 'package:sodium/sodium_sumo.dart';
import 'package:test/test.dart';

// Many sealed contents opened at once, as a library's rows are read
// (the developer's, 18 Nov 2026): each exactly as openContent opens it,
// without libsodium's guarded memory for each, the keys alone in it.
Future<void> main() async {
  final sodium = await SodiumSumoInit.init();
  for (final (name, openContents, verifySignatures) in [
    (
      'libsodium called directly (the VM)',
      ffi.openContents,
      ffi.verifySignatures,
    ),
    (
      "libsodium's API (a browser)",
      portable.openContents,
      portable.verifySignatures,
    ),
  ]) {
    group(name, () => _cases(sodium, openContents, verifySignatures));
  }
}

void _cases(
  SodiumSumo sodium,
  List<Uint8List?> Function(
    SodiumSumo,
    List<ContentToOpen>, {
    required Map<String, Uint8List> dataKeys,
    required Map<String, List<Uint8List>> signers,
  })
  openContents,
  List<bool> Function(
    SodiumSumo,
    List<SignatureToCheck>, {
    required Uint8List publicKey,
  })
  verifySignatures,
) {
  final alice = AccountKeys.generate(sodium);
  final bob = AccountKeys.generate(sodium);
  final notes = DataKey.generate(sodium, 'notes');
  final shared = DataKey.generate(sodium, 'shared');
  final context = utf8.encode('card_revision|r1');

  SealedContent seal(
    String text, {
    DataKey? key,
    AccountKeys? author,
    List<int>? at,
  }) => sealContent(
    sodium,
    plainText: Uint8List.fromList(utf8.encode(text)),
    dataKey: key ?? notes,
    author: author ?? alice,
    context: at ?? context,
  );

  /// [sealed] with its [part] changed in its last byte.
  SealedContent changed(SealedContent sealed, String part) {
    Uint8List flipped(Uint8List bytes) =>
        Uint8List.fromList(bytes)..[bytes.length - 1] ^= 1;
    return SealedContent(
      keyId: sealed.keyId,
      nonce: part == 'nonce' ? flipped(sealed.nonce) : sealed.nonce,
      payload: part == 'payload' ? flipped(sealed.payload) : sealed.payload,
      signature: part == 'signature'
          ? flipped(sealed.signature)
          : sealed.signature,
    );
  }

  List<String?> open(
    List<(SealedContent, List<int>)> items, {
    Map<String, List<Uint8List>>? signers,
  }) => [
    for (final opened in openContents(
      sodium,
      [for (final (sealed, at) in items) (sealed: sealed, context: at)],
      dataKeys: {
        'notes': notes.key.extractBytes(),
        'shared': shared.key.extractBytes(),
      },
      signers:
          signers ??
          {
            'notes': [alice.signingPublicKey],
            'shared': [bob.signingPublicKey, alice.signingPublicKey],
          },
    ))
      if (opened == null) null else utf8.decode(opened),
  ];

  test('opens each as openContent does, in order', () {
    final first = seal('猫');
    final second = seal('dog', key: shared, author: bob);
    final third = seal('', key: shared);

    expect(open([(first, context), (second, context), (third, context)]), [
      '猫',
      'dog',
      '',
    ]);
    expect(
      utf8.decode(
        openContent(
          sodium,
          first,
          dataKey: notes,
          authorSigningPublicKey: alice.signingPublicKey,
          context: context,
        ),
      ),
      '猫',
    );
  });

  test('refuses, each alone, what openContent refuses', () {
    final good = seal('good');
    final results = open([
      (changed(good, 'payload'), context),
      (changed(good, 'nonce'), context),
      (changed(good, 'signature'), context),
      (good, utf8.encode('card_revision|r2')),
      (seal('bob is no signer of notes', author: bob), context),
      (seal('a key not given', key: DataKey.generate(sodium, 'x')), context),
      (good, context),
    ]);

    expect(results, [null, null, null, null, null, null, 'good']);
  });

  test('refuses a signature or nonce of the wrong length', () {
    final good = seal('good');
    SealedContent cut(String part) => SealedContent(
      keyId: good.keyId,
      nonce: part == 'nonce' ? good.nonce.sublist(1) : good.nonce,
      payload: part == 'payload' ? good.payload.sublist(0, 4) : good.payload,
      signature: part == 'signature'
          ? good.signature.sublist(1)
          : good.signature,
    );

    expect(
      open([
        (cut('nonce'), context),
        (cut('signature'), context),
        (cut('payload'), context),
      ]),
      [null, null, null],
    );
  });

  test('none for a key whose signers are not given', () {
    expect(open([(seal('x'), context)], signers: const {}), [null]);
  });

  test("checks signatures by the account's signing key, each alone", () {
    final message = utf8.encode('readable|v2|card_revision|r1');
    final signature = sodium.crypto.sign.detached(
      message: Uint8List.fromList(message),
      secretKey: alice.signing.secretKey,
    );

    expect(
      verifySignatures(
        sodium,
        [
          (message: message, signature: signature),
          (message: [...message, 0], signature: signature),
          (message: message, signature: signature.sublist(1)),
        ],
        publicKey: alice.signingPublicKey,
      ),
      [true, false, false],
    );
  });
}
