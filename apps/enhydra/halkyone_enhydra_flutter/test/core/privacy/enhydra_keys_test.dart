import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/enhydra_keys.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';

import '../../support/memory_content_key_gateway.dart';

/// The person's key on Enhydra's devices (ADR 0038, D7, as Taygete's ADR 0030, D15), with libsodium as
/// its build hook compiles it.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;
  late MemoryContentKeyGateway rows;
  final opened = <EnhydraKeys>[];

  /// A device of the account whose keys are [account] (none: signed in
  /// without them), on [rows].
  Future<EnhydraKeys> device(UnlockedAccountKeys? account) async {
    final keys = EnhydraKeys(rows, SodiumContentCipher(), () async => account);
    opened.add(keys);
    await keys.refresh();
    return keys;
  }

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
    bob = (await crypto.newAccount('bob password')).keys;
  });

  setUp(() => rows = MemoryContentKeyGateway());

  tearDown(() {
    for (final keys in opened) {
      keys.dispose();
    }
    opened.clear();
  });

  test("the first write makes the person's key, which their other devices "
      'open', () async {
    final phone = await device(alice);
    expect(rows.rows, isEmpty);

    final keyId = await phone.keyToWrite();

    expect(rows.rows.map((row) => row.dataKeyId), [keyId]);
    expect(keyId, startsWith('meditate1.'));
    final laptop = await device(alice);
    expect(laptop.canOpen(keyId), isTrue);
    expect(await laptop.keyToWrite(), keyId);
    expect(rows.rows, hasLength(1));
  });

  test('a device that has read no key rows yet writes with the key already '
      'there, and makes none beside it', () async {
    final phone = await device(alice);
    final keyId = await phone.keyToWrite();
    final laptop = EnhydraKeys(rows, SodiumContentCipher(), () async => alice);
    opened.add(laptop);

    expect(await laptop.keyToWrite(), keyId);
    expect(rows.rows, hasLength(1));
  });

  test('two devices that made a key each, offline, both write with the '
      'older one once they see both', () async {
    final phone = await device(alice);
    final laptop = await device(alice);
    final older = await withClock(
      Clock.fixed(DateTime.utc(2026, 10, 28, 8)),
      phone.keyToWrite,
    );
    // The laptop hasn't seen the phone's yet: as offline.
    final row = rows.rows.removeLast();
    final newer = await withClock(
      Clock.fixed(DateTime.utc(2026, 10, 28, 9)),
      laptop.keyToWrite,
    );
    rows.rows.add(row);

    await phone.refresh();
    await laptop.refresh();

    expect(await phone.keyToWrite(), older);
    expect(await laptop.keyToWrite(), older);
    expect(laptop.canOpen(newer), isTrue);
    expect(phone.canOpen(newer), isTrue);
  });

  test("a device without the account's keys opens nothing and writes "
      'nothing', () async {
    final phone = await device(alice);
    final keyId = await phone.keyToWrite();

    final elsewhere = await device(null);

    expect(elsewhere.canOpen(keyId), isFalse);
    expect(elsewhere.keyToWrite, throwsA(isA<KeysMissing>()));
    expect(rows.rows, hasLength(1));
  });

  test("another account's key, put among the person's by the instance, is "
      'never opened or written with', () async {
    final bobs = await device(bob);
    final bobsKey = await bobs.keyToWrite();

    final phone = await device(alice);

    expect(phone.canOpen(bobsKey), isFalse);
    expect(await phone.keyToWrite(), isNot(bobsKey));
  });

  test('a key relabelled by the instance, or one the account sealed for '
      'another app, is never opened', () async {
    final phone = await device(alice);
    final keyId = await phone.keyToWrite();
    // The same sealed key under an ID that would sort before it.
    rows.rows.add((
      dataKeyId: 'meditate1.1.relabelled',
      sealedKey: rows.rows.single.sealedKey,
    ));
    // A key of the same account sealed under Learn's ID for its personal
    // key, which would open as what it was sealed for.
    final learn = SodiumContentCipher();
    await learn.unlock(alice);
    addTearDown(learn.dispose);
    rows.rows.add((
      dataKeyId: 'p1.1.learn',
      sealedKey: learn.newKey('p1.1.learn'),
    ));

    final laptop = await device(alice);

    expect(laptop.canOpen('meditate1.1.relabelled'), isFalse);
    expect(laptop.canOpen('p1.1.learn'), isFalse);
    expect(await laptop.keyToWrite(), keyId);
  });
}
