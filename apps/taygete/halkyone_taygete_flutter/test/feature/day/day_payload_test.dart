import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';

/// A day, a night and a day's heart rate as their rows' payloads (ADR 0030,
/// D37): versioned JSON, gzipped before sealing.
void main() {
  final date = DateTime.utc(2026, 10, 27);
  final day = DayContent(
    date: date,
    steps: 9876,
    metres: 7012.5,
    activityCalories: 420,
    trainingCalories: 120,
    bmrCalories: 1500,
    goal: 100,
    achieved: 87.5,
    times: const {
      ActivityClass.sleep: Duration(hours: 7, minutes: 30),
      ActivityClass.light: Duration(hours: 3),
    },
    recharge: const Recharge(ansStatus: 2.5, recovery: 4, rri: 1050, rmssd: 48),
    skin: const [(Duration.zero, 33.1), (Duration(minutes: 1), 33.3)],
  );
  final night = NightContent(
    date: date,
    start: DateTime.utc(2026, 10, 26, 22, 15),
    end: DateTime.utc(2026, 10, 27, 6, 5),
    goalMinutes: 480,
    phases: const [
      (Duration.zero, SleepState.wake),
      (Duration(minutes: 10), SleepState.light),
      (Duration(hours: 2), SleepState.deep),
    ],
    cycles: const [(Duration(minutes: 10), 1.5)],
    rating: SleepRating.somewhatWell,
    batteryRanOut: false,
    skinCelsius: 33.4,
    skinDeviation: -0.2,
  );
  const heart = [
    HeartRun(
      at: Duration(minutes: 10),
      trigger: HeartTrigger.timed,
      bpm: [58, 57, 59],
    ),
    HeartRun(
      at: Duration(hours: 2),
      trigger: HeartTrigger.highActivity,
      bpm: [141],
    ),
  ];

  Map<String, Object?> json(ByteData payload) => jsonDecode(
    utf8.decode(GZipCodec().decode(Uint8List.sublistView(payload))),
  ) as Map<String, Object?>;

  test('a day, a night and heart rate come back as they were written', () {
    expect(decodeDay(encodeDay(day)), day);
    expect(decodeNight(encodeNight(night)), night);
    expect(decodeHeart(encodeHeart(heart)), heart);
  });

  test('a day kept with its skin temperature out of order comes back in '
      'order, a time given twice once (D65)', () {
    final kept = DayContent(
      date: date,
      skin: const [
        (Duration(minutes: 2), 33.5),
        (Duration.zero, 33.1),
        (Duration(minutes: 1), 33.3),
        (Duration.zero, 33.1),
      ],
    );

    expect(decodeDay(encodeDay(kept))!.skin, const [
      (Duration.zero, 33.1),
      (Duration(minutes: 1), 33.3),
      (Duration(minutes: 2), 33.5),
    ]);
  });

  test('a day with nothing but its date comes back so', () {
    final bare = DayContent(date: date);

    expect(decodeDay(encodeDay(bare)), bare);
    expect(
      decodeNight(encodeNight(NightContent(date: date))),
      NightContent(date: date),
    );
  });

  test('each is gzipped JSON with its schema version and the date', () {
    expect(
      json(encodeDay(day)),
      containsPair('schemaVersion', daySchemaVersion),
    );
    expect(json(encodeDay(day)), containsPair('date', '2026-10-27'));
    expect(json(encodeNight(night)), containsPair('date', '2026-10-27'));
    expect(
      json(encodeHeart(heart)),
      containsPair('schemaVersion', daySchemaVersion),
    );
  });

  test('a blank payload, a newer schema and garbage are skipped', () {
    ByteData gzipped(Map<String, Object?> json) => ByteData.sublistView(
      Uint8List.fromList(GZipCodec().encode(utf8.encode(jsonEncode(json)))),
    );
    final newer = gzipped({
      'schemaVersion': daySchemaVersion + 1,
      'date': '2026-10-27',
    });

    for (final payload in [ByteData(0), newer, ByteData(3)]) {
      expect(decodeDay(payload), isNull);
      expect(decodeNight(payload), isNull);
      expect(decodeHeart(payload), isNull);
    }
  });

  test("a state, a class or a trigger this app doesn't know is unknown or "
      'left out, the rest read', () {
    final payload = ByteData.sublistView(
      Uint8List.fromList(
        GZipCodec().encode(
          utf8.encode(
            jsonEncode({
              'schemaVersion': daySchemaVersion,
              'date': '2026-10-27',
              'phases': [
                [0, 'dreaming'],
              ],
              'rating': 'blissfully',
            }),
          ),
        ),
      ),
    );

    expect(
      decodeNight(payload),
      NightContent(
        date: date,
        phases: const [(Duration.zero, SleepState.unknown)],
      ),
    );
  });
}
