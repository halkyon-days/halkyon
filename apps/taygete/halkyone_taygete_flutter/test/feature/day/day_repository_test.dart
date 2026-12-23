import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    show Namespace, Uuid;
import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/loop_lines.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_day_gateway.dart';

/// The person's days and nights from the Loop (ADR 0030, D37), sealed on the
/// way to the instance and opened on the way back (D7), with libsodium as
/// its build hook compiles it.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late MemoryContentKeyGateway keyRows;
  late MemoryDayGateway rows;
  final opened = <TaygeteKeys>[];

  final monday = DateTime.utc(2026, 10, 26);
  final tuesday = DateTime.utc(2026, 10, 27);

  Map<String, Object?> summary(DateTime date, int steps) => {
    'kind': 'summary',
    'date': dayKey(date),
    'steps': steps,
  };
  Map<String, Object?> heart(DateTime date, List<int> hours) => {
    'kind': 'heart',
    'date': dayKey(date),
    'runs': [
      for (final hour in hours)
        {
          'at': hour * 3600,
          'trigger': 'timed',
          'bpm': [60 + hour],
        },
    ],
  };
  final sleep = {
    'kind': 'sleep',
    'date': dayKey(tuesday),
    'start': '2026-10-26T22:00:00Z',
    'end': '2026-10-27T06:00:00Z',
    'rating': 'well',
  };
  final recharge = {'kind': 'recharge', 'date': dayKey(tuesday), 'rmssd': 48};
  final skin = {
    'kind': 'skin',
    'date': dayKey(tuesday),
    'samples': [
      [0, 33.1],
    ],
  };

  LoopLines linesOf(List<Map<String, Object?>> lines) {
    final read = LoopLines();
    lines.forEach(read.add);
    return read;
  }

  /// A device of the account whose keys are [account] (none: signed in
  /// without them), on the shared rows.
  Future<DayRepository> device(UnlockedAccountKeys? account) async {
    final keys = TaygeteKeys(
      keyRows,
      SodiumContentCipher(),
      () async => account,
    );
    opened.add(keys);
    await keys.refresh();
    return DayRepository.sealed(rows, keys);
  }

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
  });

  setUp(() {
    keyRows = MemoryContentKeyGateway();
    rows = MemoryDayGateway();
  });

  tearDown(() {
    for (final keys in opened) {
      keys.dispose();
    }
    opened.clear();
  });

  test('what a read brought is kept, one day and one night a date, and '
      'reads on another device', () async {
    final phone = await device(alice);
    await phone.take(
      linesOf([
        summary(tuesday, 9876),
        heart(tuesday, [1, 2, 7]),
        sleep,
        recharge,
        skin,
      ]),
    );

    final laptop = await device(alice);
    final [day] = await laptop.all();

    expect(day.date, tuesday);
    expect(day.day?.steps, 9876);
    expect(day.day?.recharge?.rmssd, 48);
    expect(day.day?.skin, const [(Duration.zero, 33.1)]);
    expect(day.night?.rating, SleepRating.well);
    expect((await laptop.heart(tuesday)).map((run) => run.at.inHours), [
      1,
      2,
      7,
    ]);
  });

  test("a day's heart rate goes in chunks of three hours, made from the "
      "day's ID, so a read again rewrites the same rows", () async {
    final phone = await device(alice);
    await phone.take(
      linesOf([
        heart(tuesday, [1, 2, 7, 23]),
      ]),
    );
    final ids = rows.seriesRows.keys.toSet();

    await phone.take(
      linesOf([
        heart(tuesday, [1, 2, 7, 23, 8]),
      ]),
    );

    expect(ids, hasLength(3));
    expect(rows.seriesRows.keys.toSet(), ids);
    expect((await phone.heart(tuesday)).map((run) => run.at.inHours), [
      1,
      2,
      7,
      8,
      23,
    ]);
  });

  test('a chunk the day no longer has goes', () async {
    final phone = await device(alice);
    await phone.take(
      linesOf([
        heart(tuesday, [1, 7]),
      ]),
    );

    await phone.take(
      linesOf([
        heart(tuesday, [1]),
      ]),
    );

    expect(rows.seriesRows, hasLength(1));
  });

  test('a later read replaces what it brought and keeps what it '
      "didn't", () async {
    final phone = await device(alice);
    await phone.take(
      linesOf([
        summary(tuesday, 5000),
        heart(tuesday, [1]),
        recharge,
        skin,
      ]),
    );

    await phone.take(linesOf([summary(tuesday, 9876)]));

    final [day] = await phone.all();
    expect(day.day?.steps, 9876);
    expect(day.day?.recharge?.rmssd, 48);
    expect(day.day?.skin, isNotEmpty);
    expect(await phone.heart(tuesday), hasLength(1));
  });

  test('nothing is written where a read brought nothing new', () async {
    final phone = await device(alice);
    final lines = linesOf([
      summary(tuesday, 9876),
      heart(tuesday, [1]),
      sleep,
    ]);
    await phone.take(lines);
    final writes = rows.written.length;

    await phone.take(lines);

    expect(rows.written, hasLength(writes));
  });

  test('days come newest first, each with the night it ended', () async {
    final phone = await device(alice);
    await phone.take(linesOf([summary(monday, 1), summary(tuesday, 2), sleep]));

    final days = await phone.all();

    expect(days.map((day) => day.date), [tuesday, monday]);
    expect(days.map((day) => day.night != null), [true, false]);
  });

  test('nothing the instance gets is readable: every row is sealed, no '
      'JSON', () async {
    final phone = await device(alice);
    await phone.take(
      linesOf([
        summary(tuesday, 9876),
        heart(tuesday, [1]),
        sleep,
      ]),
    );

    expect(rows.written, hasLength(3));
    for (final envelope in rows.written) {
      expect(envelope.keyId, startsWith('train1.'));
      expect(envelope.nonce, isNotNull);
      final bytes = Uint8List.sublistView(envelope.payload);
      expect(utf8.decode(bytes, allowMalformed: true), isNot(contains('2026')));
      expect(bytes.take(2), isNot([0x1f, 0x8b]));
    }
  });

  test("no row's ID tells its date: the instance, hashing every date as an "
      'ID of version 5 would be, finds none of them (D57); another phone of '
      'the account names the rows alike', () async {
    final phone = await device(alice);
    await phone.take(
      linesOf([
        summary(tuesday, 9876),
        heart(tuesday, [1, 4]),
        sleep,
      ]),
    );
    final ids = {
      ...rows.dayRows.keys,
      ...rows.nightRows.keys,
      ...rows.seriesRows.keys,
    };
    expect(ids, hasLength(4));

    String v5(String path) => const Uuid().v5(
      Namespace.url.value,
      'https://halkyon.app/train/$path',
    );
    final guesses = {
      for (final person in ['alice', ''])
        for (final kind in ['day', 'night'])
          for (final date in [monday, tuesday]) ...[
            v5('$kind/$person/${dayKey(date)}'),
            for (var i = 0; i < 8; i++)
              v5('$kind/$person/${dayKey(date)}/heart/$i'),
          ],
    };
    expect(ids.intersection(guesses), isEmpty);
    for (final id in ids) {
      expect(id[14], '8', reason: 'a UUID of version 8, keyed: $id');
    }

    final other = await device(alice);
    await other.take(linesOf([summary(tuesday, 9877)]));
    expect(rows.dayRows.keys, hasLength(1));
    expect((await other.day(tuesday))!.steps, 9877);
  });

  test(
    "a device without the account's keys sees no day and keeps none",
    () async {
      final phone = await device(alice);
      await phone.take(linesOf([summary(tuesday, 9876)]));
      final writes = rows.written.length;

      final elsewhere = await device(null);

      expect(await elsewhere.all(), isEmpty);
      await expectLater(
        elsewhere.take(linesOf([summary(monday, 1)])),
        throwsA(isA<KeysMissing>()),
      );
      expect(rows.written, hasLength(writes));
    },
  );

  test("a row the instance moved, made up or changed doesn't open: a day "
      'as a night, a chunk on another day, a readable day', () async {
    final phone = await device(alice);
    await phone.take(
      linesOf([
        summary(monday, 1),
        heart(monday, [1]),
        summary(tuesday, 2),
        sleep,
      ]),
    );
    final tuesdayId = (await phone.all()).first.id;
    final mondayId = (await phone.all()).last.id;
    final nightId = rows.nightRows.keys.single;
    final chunk = rows.seriesRows.values.single;

    rows.nightRows[nightId] = rows.dayRows[tuesdayId]!;
    rows.seriesRows[chunk.id] = (
      id: chunk.id,
      dayId: tuesdayId,
      envelope: chunk.envelope,
    );
    rows.dayRows[mondayId] = (
      keyId: null,
      nonce: null,
      payload: ByteData.sublistView(
        Uint8List.fromList(
          utf8.encode('{"schemaVersion":1,"date":"2026-10-26"}'),
        ),
      ),
    );

    final days = await phone.all();
    expect(days.map((day) => day.date), [tuesday]);
    expect(days.single.night, isNull);
    expect(await phone.heart(tuesday), isEmpty);
    expect(await phone.heart(monday), isEmpty);
  });

  test('changes, here and from other devices, are announced', () async {
    final phone = await device(alice);
    final announced = expectLater(phone.changes, emitsInOrder([null, null]));

    await phone.take(linesOf([summary(tuesday, 1)]));
    rows.bringRemoteChanges();

    await announced;
  });
}
