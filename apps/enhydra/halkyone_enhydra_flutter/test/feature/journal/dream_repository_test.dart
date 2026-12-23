import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/enhydra_keys.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/data/dream_payload.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/data/dream_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/dream.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_row_gateway.dart';

/// The dreams the person wrote down (ADR 0038, D14): each a row sealed with
/// their key for its row, as the sittings, the newest night first, none
/// readable to the instance, changed and deleted by the person alone.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;
  late MemoryContentKeyGateway keyRows;
  late MemorySealedRowGateway rows;
  final opened = <EnhydraKeys>[];

  final lighthouse = Dream(
    night: DateTime.utc(2026, 11, 3),
    title: 'The lighthouse',
    text: 'I flew over the sea to my grandmother.',
    marks: const {DreamMark.lucid, DreamMark.recurring},
    clarity: 4,
    mood: WakingMood.glad,
    labels: const ['Grandmother', 'Sea'],
    writtenAt: DateTime.utc(2026, 11, 3, 6, 40),
  );
  final exam = Dream(
    night: DateTime.utc(2026, 11),
    text: 'Late for an exam.',
    writtenAt: DateTime.utc(2026, 11, 3, 7),
  );

  Future<DreamRepository> device(UnlockedAccountKeys? account) async {
    final keys = EnhydraKeys(
      keyRows,
      SodiumContentCipher(),
      () async => account,
    );
    opened.add(keys);
    await keys.refresh();
    return DreamRepository.sealed(rows, keys);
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

  test('a dream written reads back whole, the newest night first, on every '
      'device of the person', () async {
    final phone = await device(alice);
    await phone.add(exam);
    await phone.add(lighthouse);

    final laptop = await device(alice);
    expect(
      [for (final stored in await laptop.all()) stored.dream],
      [lighthouse, exam],
    );
  });

  test('sealed: the instance reads neither its words, its labels nor its '
      'marks', () async {
    final phone = await device(alice);
    await phone.add(lighthouse);

    final envelope = rows.byId.values.single;
    expect(envelope.keyId, isNotNull);
    final bytes = String.fromCharCodes(envelope.payload.buffer.asUint8List());
    for (final word in ['lighthouse', 'grandmother', 'Sea', 'lucid']) {
      expect(bytes, isNot(contains(word)));
    }
  });

  test("another person's dreams never open, and are left out", () async {
    final phone = await device(alice);
    await phone.add(lighthouse);

    final bobs = await device(bob);
    expect(await bobs.all(), isEmpty);
  });

  test('a device without the keys writes nothing', () async {
    final keyless = await device(null);
    await expectLater(keyless.add(lighthouse), throwsA(isA<KeysMissing>()));
    expect(rows.byId, isEmpty);
  });

  test('a dream changed keeps its row; deleted, it goes', () async {
    final phone = await device(alice);
    final id = await phone.add(exam);

    final changed = exam.copyWith(title: 'Exams again', clarity: () => 2);
    await phone.update(id, changed);
    expect(await phone.all(), [(id: id, dream: changed)]);

    await phone.delete(id);
    expect(await phone.all(), isEmpty);
    expect(rows.byId, isEmpty);
  });

  test("a row the instance moved to another's ID doesn't open", () async {
    final phone = await device(alice);
    final id = await phone.add(lighthouse);
    rows.byId['019a0000-0000-7000-8000-000000000000'] = rows.byId.remove(id)!;

    expect(await phone.all(), isEmpty);
  });

  group('its payload (schema 1)', () {
    Map<String, Object?> json(ByteData payload) =>
        jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
            as Map<String, Object?>;

    ByteData payload(Map<String, Object?> json) => ByteData.sublistView(
      Uint8List.fromList(utf8.encode(jsonEncode(json))),
    );

    test('a bare dream is its night, text and time alone', () {
      expect(json(encodeDream(exam)), {
        'schemaVersion': dreamSchemaVersion,
        'night': '2026-11-01',
        'text': 'Late for an exam.',
        'writtenAt': '2026-11-03T07:00:00.000Z',
      });
    });

    test('a value this version does not know reads as none', () {
      expect(
        decodeDream(
          payload({
            'schemaVersion': 1,
            'night': '2026-11-01',
            'text': 'Late for an exam.',
            'writtenAt': '2026-11-03T07:00:00.000Z',
            'marks': ['lucid', 'flying'],
            'clarity': 9,
            'mood': 'elated',
            'labels': ['School', 3],
          }),
        ),
        exam.copyWith(marks: {DreamMark.lucid}, labels: ['School']),
      );
    });

    test('a newer schema is not read half', () {
      expect(
        decodeDream(payload({'schemaVersion': dreamSchemaVersion + 1})),
        isNull,
      );
    });
  });
}
