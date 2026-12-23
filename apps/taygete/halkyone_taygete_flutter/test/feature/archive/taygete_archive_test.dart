import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/archive/data/taygete_archive_file.dart';
import 'package:halkyone_taygete_flutter/src/feature/archive/data/taygete_exporter.dart';
import 'package:halkyone_taygete_flutter/src/feature/archive/data/taygete_importer.dart';
import 'package:halkyone_taygete_flutter/src/feature/archive/model/taygete_archive.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/weight_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/model/weight.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_day_gateway.dart';
import '../../support/memory_profile_gateway.dart';
import '../../support/memory_sealed_rows.dart';
import '../../support/memory_workout_gateway.dart';

/// An account's rows, as its devices share them.
class _Rows() {
  final keys = MemoryContentKeyGateway();
  final profile = MemoryProfileGateway();
  final workouts = MemoryWorkoutGateway();
  final days = MemoryDayGateway();
  final weights = MemorySealedRows();
  final plans = MemorySealedRows();
  final routes = MemorySealedRows();
  final places = MemorySealedRows();
  final strengthPlans = MemorySealedRows();
}

/// A person's repositories on a Serverpod instance's device, in memory.
class _Person(final UnlockedAccountKeys? _account, final _Rows _rows) {
  late final TaygeteKeys keys = TaygeteKeys(
    _rows.keys,
    SodiumContentCipher(),
    () async => _account,
  );
  late final profile = ProfileRepository.sealed(
    _rows.profile,
    keys,
    person: 'person',
  );
  late final workouts = WorkoutRepository.sealed(_rows.workouts, keys);
  late final days = DayRepository.sealed(_rows.days, keys);
  late final weights = WeightRepository.sealed(_rows.weights, keys);
  late final plans = PlanRepository.sealed(_rows.plans, keys);
  late final routes = RouteRepository.sealed(_rows.routes, keys);
  late final places = PlaceRepository.sealed(_rows.places, keys);
  late final strengthPlans = StrengthPlanRepository.sealed(
    _rows.strengthPlans,
    keys,
  );

  late final exporter = TaygeteExporter(
    profile: profile,
    workouts: workouts,
    days: days,
    weights: weights,
    plans: plans,
    routes: routes,
    places: places,
    strengthPlans: strengthPlans,
  );
  late final importer = TaygeteImporter(
    profile: profile,
    workouts: workouts,
    days: days,
    weights: weights,
    plans: plans,
    routes: routes,
    places: places,
    strengthPlans: strengthPlans,
  );
}

Matcher _refused(ArchiveRefusal reason) => throwsA(
  isA<ArchiveRefused>().having((e) => e.reason, 'reason', reason),
);

/// Everything a person keeps in Taygete as one file, and back (ADR 0075,
/// D3 to D6): the profile, workouts with their series, days with their
/// heart rate and nights, weights, plans, routes, places and strength
/// plans, each under the ID it had, taken whole or not at all.
void main() {
  final crypto = SodiumAccountCrypto();
  late UnlockedAccountKeys alice;
  late UnlockedAccountKeys bob;
  final opened = <_Person>[];

  setUpAll(() async {
    alice = (await crypto.newAccount('alice password')).keys;
    bob = (await crypto.newAccount('bob password')).keys;
  });

  tearDown(() {
    for (final person in opened) {
      person.keys.dispose();
    }
    opened.clear();
  });

  Future<_Person> personOf(UnlockedAccountKeys? account, [_Rows? rows]) async {
    final person = _Person(account, rows ?? _Rows());
    opened.add(person);
    await person.keys.refresh();
    return person;
  }

  const profile = ProfileContent(heightCm: 181, restingHeartRate: 52);
  final start = DateTime.utc(2026, 10, 28, 7, 30);
  final run = WorkoutContent(
    activity: Activity.running,
    startedAt: start,
    endedAt: start.add(const Duration(minutes: 25)),
    name: 'Along the river',
    distanceMetres: 5100,
  );
  final heartRate = chunksOf(
    SeriesKind.heartRate,
    start: start,
    times: [for (var s = 0; s < 25 * 60; s += 10) s * 1000],
    columns: {
      'bpm': [for (var s = 0; s < 25 * 60; s += 10) 110 + s % 50],
    },
  );
  final walk = WorkoutContent(
    activity: Activity.walking,
    startedAt: start.add(const Duration(days: 1)),
    endedAt: start.add(const Duration(days: 1, minutes: 40)),
  );
  final date = DateTime.utc(2026, 10, 27);
  final day = DayContent(
    date: date,
    steps: 9876,
    metres: 7012.5,
    times: const {ActivityClass.light: Duration(hours: 3)},
    skin: const [(Duration.zero, 33.1)],
  );
  const dayHeart = [
    HeartRun(at: Duration.zero, trigger: HeartTrigger.timed, bpm: [58, 60]),
    HeartRun(
      at: Duration(hours: 9),
      trigger: HeartTrigger.timed,
      bpm: [72, 0, 75],
    ),
  ];
  final quiet = DayContent(date: DateTime.utc(2026, 10, 28), steps: 1200);
  final night = NightContent(
    date: date,
    start: DateTime.utc(2026, 10, 26, 22, 15),
    end: DateTime.utc(2026, 10, 27, 6, 5),
    goalMinutes: 480,
    phases: const [
      (Duration.zero, SleepState.wake),
      (Duration(minutes: 10), SleepState.light),
    ],
  );
  final weight = WeightContent(at: start, kilograms: 74.5);
  const plan = PlanContent(name: 'Intervals', blocks: []);
  const route = RouteContent(
    name: 'Loop',
    profile: RouteProfile.gravel,
    waypoints: [LatLng(48, 11), LatLng(48.01, 11.02)],
  );
  final place = PlaceContent.home('Home');
  const strength = StrengthPlanContent(name: 'Day A');

  /// How many records [seed] keeps.
  const seeded = 11;

  /// Everything of a kind kept on [person].
  Future<void> seed(_Person person) async {
    await person.profile.save(profile);
    await person.workouts.save(run, heartRate);
    await person.workouts.save(walk, const []);
    await person.days.restoreDay(day, dayHeart);
    await person.days.restoreDay(quiet, const []);
    await person.days.restoreNight(night);
    await person.weights.save(weight);
    await person.plans.save(plan);
    await person.routes.save(route);
    await person.places.save(place);
    await person.strengthPlans.save(strength);
  }

  Future<Uint8List> fileOf(_Person person) async =>
      zipTaygeteArchive((await person.exporter.export()).archive);

  /// What [person] keeps reads as what [before] kept, ID for ID.
  Future<void> expectAs(
    ({
      ProfileRepository profile,
      WorkoutRepository workouts,
      DayRepository days,
      WeightRepository weights,
      PlanRepository plans,
      RouteRepository routes,
      PlaceRepository places,
      StrengthPlanRepository strengthPlans,
    })
    person,
    _Person before,
  ) async {
    expect(await person.profile.read(), profile);
    final workouts = await person.workouts.all();
    expect(workouts, await before.workouts.all());
    expect([for (final w in workouts) w.content], [run, walk]);
    expect(await person.workouts.series(workouts.first.id), heartRate);
    expect(await person.workouts.series(workouts.last.id), isEmpty);
    expect(await person.days.day(date), day);
    expect(await person.days.heart(date), dayHeart);
    expect(await person.days.day(quiet.date), quiet);
    expect(await person.days.heart(quiet.date), isEmpty);
    expect(await person.days.night(date), night);
    expect(await person.weights.all(), await before.weights.all());
    expect((await person.weights.all()).single.content, weight);
    expect(await person.plans.all(), await before.plans.all());
    expect(await person.routes.all(), await before.routes.all());
    expect((await person.routes.all()).single.content, route);
    expect(await person.places.all(), await before.places.all());
    expect((await person.places.all()).single.content, place);
    expect(await person.strengthPlans.all(), await before.strengthPlans.all());
  }

  group('the file', () {
    test('keeps everything as it was, each record under its ID, a '
        "workout's series and a day's heart rate as files beside the "
        'index', () async {
      final person = await personOf(alice);
      await seed(person);

      final exported = await person.exporter.export();
      expect(exported.leftOut, 0);
      final file = zipTaygeteArchive(exported.archive);
      final read = readTaygeteArchive(file);

      expect(read.profile, profile);
      final stored = await person.workouts.all();
      expect(
        [for (final w in read.workouts) (w.id, w.content)],
        [(stored.first.id, run), (stored.last.id, walk)],
      );
      expect(read.workouts.first.series, heartRate);
      expect(read.workouts.last.series, isEmpty);
      expect([for (final d in read.days) d.day], [day, quiet]);
      expect(read.days.first.heart, dayHeart);
      expect(read.days.last.heart, isEmpty);
      expect(read.nights, [night]);
      expect(
        [for (final w in read.weights) (w.id, w.content)],
        [for (final w in await person.weights.all()) (w.id, w.content)],
      );
      expect(read.plans.single.content, plan);
      expect(read.routes.single.content, route);
      expect(read.places.single.content, place);
      expect(read.strengthPlans.single.content, strength);

      final names = {
        for (final file in ZipDecoder().decodeBytes(file).files) file.name,
      };
      expect(names, contains('taygete.json'));
      expect(names, contains('heart/2026-10-27'));
      expect(
        names.where((name) => name.startsWith('series/${stored.first.id}/')),
        hasLength(heartRate.length),
      );
    });

    test('of someone who wrote no profile has none', () async {
      final person = await personOf(alice);
      await person.weights.save(weight);

      expect(readTaygeteArchive(await fileOf(person)).profile, isNull);
    });

    test('leaves out what does not open on the device, and says how '
        'many', () async {
      final rows = _Rows();
      await seed(await personOf(alice, rows));
      // their rows on a device whose key opens none of them
      final other = await personOf(bob, rows);

      final exported = await other.exporter.export();

      expect(
        exported.leftOut,
        7,
        reason:
            'two workouts, a weight, a plan, a route, a place and a '
            "strength plan; days and nights that don't open aren't told",
      );
      expect(exported.archive.workouts, isEmpty);
      expect(exported.archive.days, isEmpty);
      expect(exported.archive.nights, isEmpty);
      expect(exported.archive.weights, isEmpty);
      expect(exported.archive.profile, isNull);
    });

    test('of something else is no archive', () {
      expect(
        () => readTaygeteArchive(Uint8List.fromList(utf8.encode('a text'))),
        _refused(ArchiveRefusal.notAnArchive),
      );
      expect(
        () => readTaygeteArchive(
          ZipEncoder().encodeBytes(
            Archive()..add(ArchiveFile.string('notes.txt', 'a text')),
          ),
        ),
        _refused(ArchiveRefusal.notAnArchive),
      );
      expect(
        () => readTaygeteArchive(
          ZipEncoder().encodeBytes(
            Archive()..add(
              ArchiveFile.string(
                'taygete.json',
                jsonEncode({'format': 'enhydra.all', 'version': 1}),
              ),
            ),
          ),
        ),
        _refused(ArchiveRefusal.notAnArchive),
      );
    });

    test('of a newer version, with a record of a newer schema, or lacking a '
        'file it names, is not read', () async {
      final person = await personOf(alice);
      await seed(person);
      final contents = ZipDecoder().decodeBytes(await fileOf(person));
      final index = jsonDecode(
        utf8.decode(contents.findFile('taygete.json')!.content),
      ) as Map<String, Object?>;
      Uint8List zipped(
        Map<String, Object?> index, {
        bool Function(String name)? without,
      }) {
        final zip = Archive()
          ..add(ArchiveFile.string('taygete.json', jsonEncode(index)));
        for (final file in contents.files) {
          if (file.name != 'taygete.json' &&
              !(without?.call(file.name) ?? false)) {
            zip.add(ArchiveFile.bytes(file.name, file.content));
          }
        }
        return ZipEncoder().encodeBytes(zip);
      }

      expect(readTaygeteArchive(zipped(index)).workouts, hasLength(2));

      expect(
        () => readTaygeteArchive(zipped({...index, 'version': 2})),
        _refused(ArchiveRefusal.unreadable),
      );
      final kept =
          (index['weights']! as List<Object?>).single! as Map<String, Object?>;
      expect(
        () => readTaygeteArchive(
          zipped({
            ...index,
            'weights': [
              {
                ...kept,
                'payload': {
                  ...kept['payload']! as Map<String, Object?>,
                  'schemaVersion': 99,
                },
              },
            ],
          }),
        ),
        _refused(ArchiveRefusal.unreadable),
      );
      expect(
        () => readTaygeteArchive(
          zipped(index, without: (name) => name.startsWith('series/')),
        ),
        _refused(ArchiveRefusal.fileMissing),
      );
      expect(
        () => readTaygeteArchive(
          zipped(index, without: (name) => name.startsWith('heart/')),
        ),
        _refused(ArchiveRefusal.fileMissing),
      );
    });
  });

  group('the import', () {
    test("writes everything under the IDs it had, into another account's "
        'empty Taygete', () async {
      final before = await personOf(alice);
      await seed(before);
      final archive = readTaygeteArchive(await fileOf(before));
      final after = await personOf(bob);

      expect(await after.importer.import(archive), seeded);

      await expectAs(
        (
          profile: after.profile,
          workouts: after.workouts,
          days: after.days,
          weights: after.weights,
          plans: after.plans,
          routes: after.routes,
          places: after.places,
          strengthPlans: after.strengthPlans,
        ),
        before,
      );
    });

    test('a second time changes nothing, and what is there stays: a record '
        'changed since, the profile written here', () async {
      final before = await personOf(alice);
      await seed(before);
      final archive = readTaygeteArchive(await fileOf(before));
      final after = await personOf(bob);
      await after.importer.import(archive);

      final kept = (await after.weights.all()).single;
      final corrected = WeightContent(at: start, kilograms: 75);
      await after.weights.update(kept.id, corrected);
      const mine = ProfileContent(heightCm: 182);
      await after.profile.save(mine);

      expect(await after.importer.import(archive), 0);

      expect((await after.weights.all()).single.content, corrected);
      expect(await after.profile.read(), mine);
      expect(await after.workouts.all(), hasLength(2));
      expect(
        await after.workouts.series((await after.workouts.all()).first.id),
        heartRate,
        reason: 'no series twice',
      );
    });

    test('adds what the account lacks beside what it has', () async {
      final before = await personOf(alice);
      await seed(before);
      final archive = readTaygeteArchive(await fileOf(before));
      final after = await personOf(bob);
      await after.weights.save(WeightContent(at: start, kilograms: 80));
      await after.days.restoreDay(DayContent(date: date, steps: 1), const []);

      expect(await after.importer.import(archive), seeded - 1);

      expect(await after.weights.all(), hasLength(2));
      expect((await after.days.day(date))?.steps, 1, reason: 'the day stays');
    });
  });
}
