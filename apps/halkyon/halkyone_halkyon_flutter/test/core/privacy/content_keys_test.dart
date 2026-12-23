import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/content_key_gateway.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/content_keys.dart';

import '../../support/fake_content_key_gateway.dart';

void main() {
  final crypto = FakeAccountCrypto();
  final alice = crypto.keysNumbered(1);
  final bob = crypto.keysNumbered(2);
  late FakeContentKeyGateway synced;

  setUp(() => synced = FakeContentKeyGateway());

  /// A device of the person whose keys are [account] (none on it with
  /// null), on the keys [synced] holds.
  Future<ContentKeys> device(UnlockedAccountKeys? account) async {
    final keys = ContentKeys(
      synced,
      FakeContentCipher(),
      () async => account,
    );
    addTearDown(keys.dispose);
    await keys.refresh();
    return keys;
  }

  ByteData bytes(String text) => ByteData.sublistView(utf8.encode(text));

  test("a studyset's key made on one device opens on the person's others, "
      'and what it seals opens there for its row alone', () async {
    final laptop = await device(alice);
    final keyId = await laptop.newStudysetKey('studyset-1');
    final sealed = PayloadEnvelope(laptop.cipher).seal(
      bytes('{"title":"Diary"}'),
      keyId: keyId,
      table: 'studyset',
      id: 'studyset-1',
    );

    final phone = await device(alice);
    final envelope = PayloadEnvelope(phone.cipher);

    expect(synced.rows.single.kind, ContentKeyKind.studyset);
    expect(synced.rows.single.studysetId, 'studyset-1');
    expect(phone.canOpen(keyId), isTrue);
    expect(sealed.keyId, keyId);
    expect(sealed.nonce, isNotNull);
    expect(
      envelope.open(sealed, table: 'studyset', id: 'studyset-1'),
      Readable(bytes('{"title":"Diary"}')),
    );
    expect(
      envelope.open(sealed, table: 'studyset', id: 'studyset-2'),
      const Locked(),
    );
    expect(
      envelope.open(sealed, table: 'card_revision', id: 'studyset-1'),
      const Locked(),
    );
  });

  test('a device holding the keys never asks the instance whether the '
      'account has them, which reads would otherwise wait on (offline: '
      'minutes); one without asks at every refresh', () async {
    var asked = 0;
    Future<bool?> register() async {
      asked++;
      return false;
    }

    final laptop = ContentKeys(
      synced,
      FakeContentCipher(),
      () async => alice,
      registerHasKeys: register,
    );
    addTearDown(laptop.dispose);
    await laptop.refresh();
    await laptop.refresh();
    expect(asked, 0);
    expect(laptop.accountHasKeys, isTrue);

    final keyless = ContentKeys(
      FakeContentKeyGateway(),
      FakeContentCipher(),
      () async => null,
      registerHasKeys: register,
    );
    addTearDown(keyless.dispose);
    await keyless.refresh();
    await keyless.refresh();
    expect(asked, 2);
  });

  test("another account's device opens nothing of it", () async {
    final laptop = await device(alice);
    final keyId = await laptop.newStudysetKey('studyset-1');
    final sealed = PayloadEnvelope(laptop.cipher).seal(
      bytes('secret'),
      keyId: keyId,
      table: 'studyset',
      id: 'studyset-1',
    );

    final bobs = await device(bob);

    expect(bobs.canOpen(keyId), isFalse);
    expect(
      PayloadEnvelope(bobs.cipher).open(
        sealed,
        table: 'studyset',
        id: 'studyset-1',
      ),
      const Locked(),
    );
  });

  test('a device without the account keys makes nothing private and opens '
      'nothing', () async {
    final laptop = await device(alice);
    final keyId = await laptop.newStudysetKey('studyset-1');
    final signedInElsewhere = await device(null);

    expect(signedInElsewhere.canEncrypt, isFalse);
    expect(signedInElsewhere.canOpen(keyId), isFalse);
    expect(await signedInElsewhere.personalKey(), isNull);
    await expectLater(
      signedInElsewhere.newStudysetKey('studyset-2'),
      throwsStateError,
    );
  });

  test('the personal key is made once, and of two made at once on two '
      'devices the oldest is written with', () async {
    final laptop = await device(alice);
    final phone = await device(alice);
    final first = await laptop.personalKey();
    await Future<void>.delayed(const Duration(milliseconds: 2));
    final second = await phone.personalKey();

    expect(await laptop.personalKey(), first);
    expect(synced.rows, hasLength(2));
    await phone.refresh();
    expect(await phone.personalKey(), first);
    expect(second, isNot(first));
  });

  test('readable and blank payloads pass as they are; a key not open here '
      'leaves the row locked', () async {
    final keys = await device(alice);
    final envelope = PayloadEnvelope(keys.cipher);

    final readable = envelope.seal(
      bytes('plain'),
      keyId: null,
      table: 'tag',
      id: 't',
    );
    expect(readable.keyId, isNull);
    expect(readable.nonce, isNull);
    expect(utf8.decode(Uint8List.sublistView(readable.payload)), 'plain');
    expect(
      envelope.open(
        (keyId: 'some-key', nonce: null, payload: ByteData(0)),
        table: 'tag',
        id: 't',
      ),
      Readable(ByteData(0)),
    );
    expect(
      envelope.open(
        (keyId: 'unknown', nonce: ByteData(24), payload: bytes('xyz')),
        table: 'tag',
        id: 't',
      ),
      const Locked(),
    );
    expect(
      () => envelope.seal(bytes('x'), keyId: 'unknown', table: 'tag', id: 't'),
      throwsStateError,
    );
  });
}
