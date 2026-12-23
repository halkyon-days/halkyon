import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/enhydra_keys.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_row_gateway.dart';

/// The person's settings (ADR 0038, D7): one row of theirs, sealed, under
/// an ID keyed by the account, so every device writes the same one.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;
  late MemoryContentKeyGateway keyRows;
  late MemorySealedRowGateway rows;
  final opened = <EnhydraKeys>[];

  const woodBlock = EnhydraSettings(bell: Bell.woodBlock);

  Future<SettingsRepository> device(
    UnlockedAccountKeys? account, {
    MemoryContentKeyGateway? keysOf,
  }) async {
    final keys = EnhydraKeys(
      keysOf ?? keyRows,
      SodiumContentCipher(),
      () async => account,
    );
    opened.add(keys);
    await keys.refresh();
    return SettingsRepository.sealed(rows, keys);
  }

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
    bob = (await crypto.newAccount('bob password')).keys;
  });

  setUp(() {
    keyRows = MemoryContentKeyGateway();
    rows = MemorySealedRowGateway();
  });

  tearDown(() {
    for (final keys in opened) {
      keys.dispose();
    }
    opened.clear();
  });

  test('none kept reads as at first, and writes nothing', () async {
    final phone = await device(alice);
    expect(await phone.read(), const EnhydraSettings());
    expect(rows.byId, isEmpty);
  });

  test('written on one device, read on another, in one row sealed for its '
      'table', () async {
    final phone = await device(alice);
    await phone.write(woodBlock);
    await phone.write(woodBlock);

    final laptop = await device(alice);
    expect(await laptop.read(), woodBlock);
    expect(rows.byId, hasLength(1));
    expect(rows.byId.values.single.keyId, isNotNull);
  });

  test('two devices writing offline write one row, not two', () async {
    final phone = await device(alice);
    final laptop = await device(alice);
    await Future.wait([phone.write(woodBlock), laptop.write(woodBlock)]);
    expect(rows.byId, hasLength(1));
  });

  test(
    "another person's keys don't open them: they read as at first",
    () async {
      final phone = await device(alice);
      await phone.write(woodBlock);
      final id = rows.byId.keys.single;

      final mallory = await device(bob, keysOf: MemoryContentKeyGateway());
      // Moved under the ID Bob's account keys the row with.
      rows.byId[mallory.id] = rows.byId[id]!;
      expect(await mallory.read(), const EnhydraSettings());
    },
  );

  test('a device without the keys reads them as at first and writes '
      'nothing', () async {
    final locked = await device(null);
    expect(await locked.read(), const EnhydraSettings());
    await expectLater(locked.write(woodBlock), throwsA(isA<KeysMissing>()));
    expect(rows.byId, isEmpty);
  });
}
