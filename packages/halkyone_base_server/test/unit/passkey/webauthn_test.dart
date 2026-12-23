import 'dart:math';
import 'dart:typed_data';

import 'package:halkyone_base_server/src/passkey/webauthn.dart';
import 'package:pointycastle/export.dart'
    show
        FortunaRandom,
        KeyParameter,
        ParametersWithRandom,
        RSAKeyGenerator,
        RSAKeyGeneratorParameters;
import 'package:test/test.dart';

import '../../integration/support/soft_passkey.dart';

/// What a passkey's answer is held to (ADR 0077; ADR 0084, D15), against one
/// in software that lies where a test has it lie: every check refuses.
void main() {
  const origin = 'https://learn.example.org';
  const rpId = 'learn.example.org';
  final android = androidOrigin('AB' * 32);
  final party = RelyingParty(id: rpId, origins: {origin, android});
  final challenge = Uint8List.fromList(List.generate(32, (i) => i));
  final other = Uint8List.fromList(List.generate(32, (i) => i + 1));

  SoftPasskey passkey({SoftKey? key, int flags = 0x05, int? counter}) =>
      SoftPasskey(
        key ?? softEs256Key(),
        rpId: rpId,
        origin: origin,
        flags: flags,
        counter: counter,
      );

  MadePasskey made(
    SoftPasskey passkey,
    ({Uint8List clientData, Uint8List attestation}) answer, {
    Uint8List? rawId,
  }) => verifyPasskeyMade(
    rawId: rawId ?? passkey.id,
    clientDataJson: answer.clientData,
    attestationObject: answer.attestation,
    challenge: challenge,
    party: party,
  );

  Future<int> signedIn(
    MadePasskey kept,
    ({Uint8List clientData, Uint8List data, Uint8List signature}) answer, {
    int? signCount,
  }) => verifyPasskeyAnswer(
    clientDataJson: answer.clientData,
    authenticatorData: answer.data,
    signature: answer.signature,
    challenge: challenge,
    party: party,
    publicKey: kept.publicKey,
    signCount: signCount ?? kept.signCount,
    backupEligible: kept.backupEligible,
  );

  final refused = throwsA(isA<WebAuthnRefused>());

  group('taken', () {
    test('a passkey made and signed in with, by each kind of key', () async {
      final random = FortunaRandom()
        ..seed(
          KeyParameter(
            Uint8List.fromList(
              List.generate(32, (_) => Random.secure().nextInt(256)),
            ),
          ),
        );
      final rsa =
          (RSAKeyGenerator()..init(
                ParametersWithRandom(
                  RSAKeyGeneratorParameters(BigInt.from(65537), 2048, 64),
                  random,
                ),
              ))
              .generateKeyPair();
      for (final key in [
        softEs256Key(),
        await softEd25519Key(),
        softRs256Key(rsa),
      ]) {
        final one = passkey(key: key);
        final kept = made(one, one.make(challenge));
        expect(kept.id, one.id);
        expect(kept.aaguid, hasLength(16));
        expect(kept.publicKey, key.cose);
        expect(await signedIn(kept, await one.answer(challenge)), 0);
      }
    });

    test("an answer from the app's Android origin", () async {
      final one = passkey();
      final kept = made(one, one.make(challenge, origin: android));
      expect(
        await signedIn(kept, await one.answer(challenge, origin: android)),
        0,
      );
    });

    test('a counter going on, and a synced passkey counting none', () async {
      final counting = passkey(counter: 4);
      final kept = made(counting, counting.make(challenge));
      expect(kept.signCount, 4);
      expect(await signedIn(kept, await counting.answer(challenge)), 5);

      final synced = passkey(flags: 0x1d);
      final keptSynced = made(synced, synced.make(challenge));
      expect(keptSynced.backupEligible, isTrue);
      expect(await signedIn(keptSynced, await synced.answer(challenge)), 0);
    });
  });

  group('a passkey made is refused', () {
    late SoftPasskey one;
    setUp(() => one = passkey());

    test('for another challenge, ceremony, origin or domain', () {
      expect(
        () => verifyPasskeyMade(
          rawId: one.id,
          clientDataJson: one.make(challenge).clientData,
          attestationObject: one.make(challenge).attestation,
          challenge: other,
          party: party,
        ),
        refused,
      );
      expect(
        () => made(one, one.make(challenge, type: 'webauthn.get')),
        refused,
      );
      for (final from in [
        'https://evil.example.org',
        'http://learn.example.org',
        'https://learn.example.org:8443',
        'https://learn.example.org.evil.example',
        androidOrigin('CD' * 32),
        '',
      ]) {
        expect(
          () => made(one, one.make(challenge, origin: from)),
          refused,
          reason: from,
        );
      }
      expect(() => made(one, one.make(challenge, rpId: 'evil.org')), refused);
    });

    test("in another page's frame", () {
      for (final besides in [
        {'crossOrigin': true},
        {'topOrigin': 'https://evil.example'},
      ]) {
        expect(
          () => made(one, one.make(challenge, besides: besides)),
          refused,
        );
      }
    });

    test('with nobody there, or nobody verified', () {
      for (final flags in [0x00, 0x01, 0x04]) {
        expect(
          () => made(one, one.make(challenge, flags: flags)),
          refused,
          reason: '$flags',
        );
      }
    });

    test('backed up while it says it can not be', () {
      expect(() => made(one, one.make(challenge, flags: 0x15)), refused);
    });

    test('under another ID than it names', () {
      expect(() => made(one, one.make(challenge), rawId: other), refused);
    });

    test('with a key none could check: another algorithm, a point off the '
        'curve, too few bits', () {
      final x = Uint8List.fromList(List.filled(32, 1));
      for (final cose in [
        cborOf({1: 2, 3: -35, -1: 2, -2: x, -3: x}),
        cborOf({1: 2, 3: -7, -1: 1, -2: x, -3: x}),
        cborOf({
          1: 3,
          3: -257,
          -1: Uint8List.fromList(List.filled(128, 0xff)),
          -2: Uint8List.fromList([1, 0, 1]),
        }),
        cborOf({1: 1, 3: -8, -1: 6, -2: Uint8List(31)}),
        cborOf('no key'),
      ]) {
        expect(() => made(one, one.make(challenge, cose: cose)), refused);
      }
    });

    test('with more in it than there is, or cut short at any byte', () {
      expect(
        () => made(one, one.make(challenge, trailing: [0])),
        refused,
      );
      final whole = one.make(challenge);
      for (var length = 0; length < whole.attestation.length; length++) {
        expect(
          () => made(one, (
            clientData: whole.clientData,
            attestation: whole.attestation.sublist(0, length),
          )),
          refused,
          reason: '$length',
        );
      }
    });

    test('with client data that is none', () {
      for (final text in ['', 'null', '[]', '{}', '{"type":', '\u{0}']) {
        expect(
          () => made(one, (
            clientData: Uint8List.fromList(text.codeUnits),
            attestation: one.make(challenge).attestation,
          )),
          refused,
          reason: text,
        );
      }
    });
  });

  group('a sign-in is refused', () {
    late SoftPasskey one;
    late MadePasskey kept;
    setUp(() {
      one = passkey(counter: 7);
      kept = made(one, one.make(challenge));
    });

    test('for another challenge, ceremony, origin or domain, or in a '
        'frame', () async {
      for (final answer in [
        await one.answer(other),
        await one.answer(challenge, type: 'webauthn.create'),
        await one.answer(challenge, origin: 'https://evil.example.org'),
        await one.answer(challenge, rpId: 'evil.example.org'),
        await one.answer(challenge, besides: {'crossOrigin': true}),
      ]) {
        await expectLater(signedIn(kept, answer), refused);
      }
    });

    test('with nobody there or verified', () async {
      for (final flags in [0x00, 0x01, 0x04]) {
        await expectLater(
          signedIn(kept, await one.answer(challenge, flags: flags)),
          refused,
        );
      }
    });

    test('signed by another key, or changed since', () async {
      await expectLater(
        signedIn(kept, await one.answer(challenge, signedBy: softEs256Key())),
        refused,
      );
      final good = await one.answer(challenge);
      for (final at in [0, 5, good.signature.length - 1]) {
        final signature = Uint8List.fromList(good.signature);
        signature[at] ^= 1;
        await expectLater(
          signedIn(kept, (
            clientData: good.clientData,
            data: good.data,
            signature: signature,
          )),
          refused,
        );
      }
      await expectLater(
        signedIn(kept, (
          clientData: good.clientData,
          data: good.data,
          signature: Uint8List(0),
        )),
        refused,
      );
      // the counter is under the signature
      final data = Uint8List.fromList(good.data)..[36] = 200;
      await expectLater(
        signedIn(kept, (
          clientData: good.clientData,
          data: data,
          signature: good.signature,
        )),
        refused,
      );
    });

    test('with a counter that stands still or goes back, a copy', () async {
      final answer = await one.answer(challenge);
      expect(await signedIn(kept, answer), 8);
      await expectLater(signedIn(kept, answer, signCount: 8), refused);
      await expectLater(signedIn(kept, answer, signCount: 9), refused);
    });

    test('able to be backed up where it was not', () async {
      await expectLater(
        signedIn(kept, await one.answer(challenge, flags: 0x0d)),
        refused,
      );
    });
  });

  test("an app's Android origin is its certificate's SHA-256, unpadded", () {
    expect(
      androidOrigin(
        '27:E2:43:FC:BD:C8:26:FF:98:AB:7D:BB:10:43:6C:98:'
        'C3:BE:A2:4B:2A:01:5E:94:E4:CF:C7:D1:FC:2A:00:6C',
      ),
      'android:apk-key-hash:J-JD_L3IJv-Yq327EENsmMO-oksqAV6U5M_H0fwqAGw',
    );
    expect(() => androidOrigin('27:E2'), throwsArgumentError);
  });
}
