import 'dart:convert';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_content/testing.dart';
import 'package:test/test.dart';

/// What a writer signs of what they write, to be told apart from whoever
/// rewrites the row after them (a comment, reacted to by others: Myrmex's
/// ADR 0052, D8): signed by the person, checked against the signing keys
/// this device pinned for the writer it names in a shared space, and the
/// account's own in the person's own space.
void main() {
  late UnlockedAccountKeys aliceAccount;
  late UnlockedAccountKeys bobAccount;
  late UnlockedAccountKeys malloryAccount;
  final message = utf8.encode('comment|c1|Oak, not pine');

  setUpAll(() async {
    aliceAccount = await newAccountKeys();
    bobAccount = await newAccountKeys();
    malloryAccount = await newAccountKeys();
  });

  PublicKeys keysOf(UnlockedAccountKeys account) => (
    encryption: account.encryptionPublicKey,
    signing: account.signingPublicKey,
  );

  Future<SpaceSignatures> deviceOf(
    String me,
    UnlockedAccountKeys account, {
    KeyPins? pins,
  }) async {
    final cipher = SodiumContentCipher();
    await cipher.unlock(account);
    addTearDown(cipher.dispose);
    return SpaceSignatures(
      cipher,
      pins ?? KeyPins(MemoryKeyPinStore()),
      me: me,
    );
  }

  test('a writer seen in the space, by a key pinned for them, now or '
      'before, signed it', () async {
    final pins = KeyPins(MemoryKeyPinStore());
    await pins.check('bob', keysOf(bobAccount));
    await pins.sawIn('space', ['alice', 'bob']);
    final alice = await deviceOf('alice', aliceAccount, pins: pins);
    final bob = await deviceOf('bob', bobAccount);

    final signed = bob.sign(message);
    expect(signed.writer, 'bob');
    expect(
      await alice.signedBy('bob', message, signed.signature, space: 'space'),
      isTrue,
    );

    // Bob's keys changed, and Alice trusted the new ones: what he signed
    // before still counts.
    await pins.trustAnew('bob', keysOf(malloryAccount));
    expect(
      await alice.signedBy('bob', message, signed.signature, space: 'space'),
      isTrue,
    );
  });

  test("another's signature, a changed message, a writer not seen in the "
      "space or not pinned, doesn't count", () async {
    final pins = KeyPins(MemoryKeyPinStore());
    await pins.check('bob', keysOf(bobAccount));
    await pins.check('mallory', keysOf(malloryAccount));
    await pins.sawIn('space', ['alice', 'bob', 'mallory']);
    await pins.check('carol', keysOf(bobAccount));
    final alice = await deviceOf('alice', aliceAccount, pins: pins);
    final bob = await deviceOf('bob', bobAccount);
    final mallory = await deviceOf('mallory', malloryAccount);

    final bobs = bob.sign(message).signature;
    // Mallory signs and names Bob as the writer.
    expect(
      await alice.signedBy(
        'bob',
        message,
        mallory.sign(message).signature,
        space: 'space',
      ),
      isFalse,
    );
    expect(
      await alice.signedBy('bob', [...message, 0], bobs, space: 'space'),
      isFalse,
    );
    expect(
      await alice.signedBy('bob', message, bobs, space: 'elsewhere'),
      isFalse,
    );
    // Carol, never seen in the space, under Bob's keys.
    expect(
      await alice.signedBy('carol', message, bobs, space: 'space'),
      isFalse,
    );
    expect(
      await alice.signedBy('dave', message, bobs, space: 'space'),
      isFalse,
    );
  });

  test("in the person's own space, they alone signed it, by their "
      "account's key", () async {
    final pins = KeyPins(MemoryKeyPinStore());
    await pins.check('bob', keysOf(bobAccount));
    final alice = await deviceOf('alice', aliceAccount, pins: pins);
    final bob = await deviceOf('bob', bobAccount);

    final mine = alice.sign(message);
    expect(await alice.signedBy('alice', message, mine.signature), isTrue);
    expect(
      await alice.signedBy('bob', message, bob.sign(message).signature),
      isFalse,
    );
    expect(await alice.signedBy('bob', message, mine.signature), isFalse);
  });
}
