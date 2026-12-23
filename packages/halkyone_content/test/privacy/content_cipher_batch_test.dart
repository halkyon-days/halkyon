import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_content/testing.dart';
import 'package:test/test.dart';

// Many payloads opened, and signatures checked, at once, off the isolate
// that asks where it can (the developer's, 18 Nov 2026): each exactly as
// unseal and verify answer it alone.
void main() {
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;

  final plain = Uint8List.fromList(utf8.encode('{"front":"火"}'));
  List<int> at(String row) => utf8.encode('card_revision/$row/payload');

  setUpAll(() async {
    alice = await newAccountKeys();
    bob = await newAccountKeys();
  });

  for (final (name, make) in [
    ('libsodium', SodiumContentCipher.new),
    ('the fake', FakeContentCipher.new),
  ]) {
    group(name, () {
      late ContentCipher device;

      Future<ContentCipher> deviceOf(UnlockedAccountKeys account) async {
        final cipher = make();
        await cipher.unlock(account);
        addTearDown(cipher.dispose);
        return cipher;
      }

      setUp(() async => device = await deviceOf(alice));

      test(
        'opens each as unseal does, in order, a batch of any size',
        () async {
          device
            ..newKey('person')
            ..newKey('shared');
          final bobs = await deviceOf(bob);
          expect(
            bobs.openSharedKey(
              'shared',
              device.sealKeyTo('shared', (
                encryption: bob.encryptionPublicKey,
                signing: bob.signingPublicKey,
              )),
              sealedBy: alice.signingPublicKey,
            ),
            isTrue,
          );
          device.trustSigners('shared', [
            alice.signingPublicKey,
            bob.signingPublicKey,
          ]);
          final mine = device.seal(plain, keyId: 'person', context: at('r1'));
          final bobsOwn = bobs.seal(plain, keyId: 'shared', context: at('r2'));
          final changed = SealedPayload(
            keyId: mine.keyId,
            nonce: mine.nonce,
            payload: Uint8List.fromList(mine.payload)..[70] ^= 1,
          );
          final short = SealedPayload(
            keyId: mine.keyId,
            nonce: mine.nonce,
            payload: mine.payload.sublist(0, 10),
          );
          final items = [
            (sealed: mine, context: at('r1')),
            (sealed: bobsOwn, context: at('r2')),
            (sealed: mine, context: at('r2')),
            (sealed: changed, context: at('r1')),
            (sealed: short, context: at('r1')),
            (
              sealed: SealedPayload(
                keyId: 'unknown',
                nonce: mine.nonce,
                payload: mine.payload,
              ),
              context: at('r1'),
            ),
          ];
          final alone = [
            for (final (:sealed, :context) in items)
              device.unseal(sealed, context: context),
          ];
          expect(alone, [plain, plain, null, null, null, null]);

          expect(await device.unsealAll(items), alone);
          // Past what is opened where it is asked.
          final many = [for (var i = 0; i < 300; i++) ...items];
          expect(await device.unsealAll(many), [
            for (var i = 0; i < 300; i++) ...alone,
          ]);
          expect(await device.unsealAll(const []), isEmpty);
        },
      );

      test('checks each signature as verify does, in order', () async {
        final message = utf8.encode('readable|v2|card_revision|r1');
        final signature = device.sign(message);
        final items = [
          (message: message, signature: signature),
          (message: [...message, 0], signature: signature),
          (message: message, signature: signature.sublist(1)),
          (message: message, signature: (await deviceOf(bob)).sign(message)),
        ];

        expect(await device.verifyAll(items), [true, false, false, false]);
        expect(
          await device.verifyAll([for (var i = 0; i < 300; i++) ...items]),
          [
            for (var i = 0; i < 300; i++) ...[true, false, false, false],
          ],
        );
      });

      test("checks a signature against another's signing key where named: "
          "a shared space's member's (Myrmex's ADR 0052, D8)", () async {
        final message = utf8.encode('comment|c1|Oak, not pine');
        final bobs = (await deviceOf(bob)).sign(message);

        expect(device.verify(message, bobs, by: bob.signingPublicKey), isTrue);
        expect(device.verify(message, bobs), isFalse);
        expect(
          device.verify(message, bobs, by: alice.signingPublicKey),
          isFalse,
        );
        expect(
          device.verify([...message, 0], bobs, by: bob.signingPublicKey),
          isFalse,
        );
        expect(
          device.verify(
            message,
            device.sign(message),
            by: bob.signingPublicKey,
          ),
          isFalse,
        );
      });

      test('opens nothing before it is unlocked', () async {
        final locked = make();
        addTearDown(locked.dispose);
        device.newKey('person');
        final mine = device.seal(plain, keyId: 'person', context: at('r1'));

        expect(await locked.unsealAll([(sealed: mine, context: at('r1'))]), [
          null,
        ]);
        expect(
          await locked.verifyAll([
            (message: plain, signature: device.sign(plain)),
          ]),
          [false],
        );
      });
    });
  }
}
