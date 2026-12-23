import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/enhydra_keys.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/data/sitting_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_row_gateway.dart';

/// The sittings the person kept (ADR 0038, D7): each a row sealed with
/// their key for its row, the newest first, none readable to the instance.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;
  late MemoryContentKeyGateway keyRows;
  late MemorySealedRowGateway rows;
  final opened = <EnhydraKeys>[];

  final morning = Sitting(
    practiceId: 'body-scan',
    startedAt: DateTime.utc(2026, 11, 3, 7),
    offsetMinutes: 60,
    plannedSeconds: 600,
    satSeconds: 600,
  );
  final evening = Sitting(
    startedAt: DateTime.utc(2026, 11, 3, 19),
    offsetMinutes: 60,
    plannedSeconds: 1200,
    satSeconds: 300,
  );

  Future<SittingRepository> device(UnlockedAccountKeys? account) async {
    final keys = EnhydraKeys(
      keyRows,
      SodiumContentCipher(),
      () async => account,
    );
    opened.add(keys);
    await keys.refresh();
    return SittingRepository.sealed(rows, keys);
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

  test('a sitting kept reads back, the newest first, on every device of '
      'the person', () async {
    final phone = await device(alice);
    await phone.keep(morning);
    await phone.keep(evening);

    final laptop = await device(alice);
    expect(
      [for (final stored in await laptop.all()) stored.sitting],
      [evening, morning],
    );
  });

  test(
    'sealed: the instance sees neither the practice nor the times',
    () async {
      final phone = await device(alice);
      await phone.keep(morning);

      final envelope = rows.byId.values.single;
      expect(envelope.keyId, isNotNull);
      expect(
        String.fromCharCodes(envelope.payload.buffer.asUint8List()),
        isNot(contains('body-scan')),
      );
    },
  );

  test("another person's sittings never open, and are left out", () async {
    final phone = await device(alice);
    await phone.keep(morning);

    final bobs = await device(bob);
    expect(await bobs.all(), isEmpty);
  });

  test('a device without the keys keeps nothing', () async {
    final keyless = await device(null);
    await expectLater(keyless.keep(morning), throwsA(isA<KeysMissing>()));
    expect(rows.byId, isEmpty);
  });

  test('a sitting deleted goes', () async {
    final phone = await device(alice);
    await phone.keep(morning);
    final id = (await phone.all()).single.id;

    await phone.delete(id);
    expect(await phone.all(), isEmpty);
  });
}
