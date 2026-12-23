import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/firmware_relay_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/polar_loop.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/model/loop_figures.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

import '../../support/fake_firmware_relay.dart';
import '../../support/fake_loop_platform.dart';
import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_day_gateway.dart';
import '../../support/memory_profile_gateway.dart';
import '../../support/memory_workout_gateway.dart';

/// The person's Loop on this phone (ADR 0030, D34, D35): set up with their
/// profile, remembered, connected while the app is open, its clock set at
/// each connection; a change of the profile offered to the band, never
/// sent by itself; let go only through a factory reset.
void main() {
  final today = DateTime.utc(2026, 10, 28);
  final body = ProfileContent(
    sex: Sex.female,
    birthDate: DateTime.utc(1990, 11, 2),
    heightCm: 172,
    weightKg: 64.5,
    trainingBackground: TrainingBackground.frequent,
    typicalDay: TypicalDay.mostlyMoving,
    sleepGoal: const Duration(hours: 8),
  );
  const band = FoundDevice(address: 'A1', name: 'Polar Loop A1', rssi: -50);

  late Directory folder;
  late TaygeteKeys keys;
  late ProfileRepository profile;
  late DayRepository days;
  late WorkoutRepository workouts;
  late FakeLoopPlatform platform;
  var now = DateTime.utc(2026, 10, 28, 9);
  var day = today;
  final opened = <PolarLoop>[];

  /// What was asked of the band but its days, which their own group checks.
  List<String> bandCalls() => [
    for (final call in platform.calls)
      if (!call.startsWith('readDays') &&
          !call.startsWith('background') &&
          !call.startsWith('checkFirmware'))
        call,
  ];

  /// The reads of the band's days asked for, in order.
  List<String> reads() => [
    for (final call in platform.calls)
      if (call.startsWith('readDays')) call,
  ];

  LoopStore store() => LoopStore(File('${folder.path}/loop.json'));

  PolarLoop open({FirmwareRelayGateway? relay}) {
    final loop = PolarLoop(
      platform,
      store(),
      profile,
      days: days,
      workouts: workouts,
      backgroundLines: File('${folder.path}/loop_days.txt'),
      relay: relay,
      today: () => day,
      now: () => now,
    )..start();
    opened.add(loop);
    return loop;
  }

  Future<void> settled(PolarLoop loop) async {
    await pumpEventQueue();
    await loop.idle;
    await pumpEventQueue();
  }

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('loop');
    keys = TaygeteKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => FakeAccountCrypto().keysNumbered(1),
    );
    profile = ProfileRepository.sealed(
      MemoryProfileGateway(),
      keys,
      person: 'person',
    );
    await profile.save(body);
    days = DayRepository.sealed(MemoryDayGateway(), keys);
    workouts = WorkoutRepository.sealed(MemoryWorkoutGateway(), keys);
    now = DateTime.utc(2026, 10, 28, 9);
    day = today;
    platform = FakeLoopPlatform()..inReach.add('A1');
  });

  tearDown(() async {
    for (final loop in opened) {
      await loop.dispose();
    }
    opened.clear();
    await profile.dispose();
    await days.dispose();
    await workouts.dispose();
    keys.dispose();
    folder.deleteSync(recursive: true);
  });

  test('without a band, nothing is connected', () async {
    final loop = open();
    await settled(loop);

    expect(loop.status.loop, isNull);
    expect(platform.calls, isEmpty);
  });

  test('a band set up gets the figures and its clock, and is '
      'remembered', () async {
    final loop = open();
    await loop.setUp(band, loopFiguresOf(body, today)!);
    await settled(loop);

    expect(platform.calls, containsAllInOrder(['connect A1', 'setUp A1']));
    expect(platform.setUpWith['A1'], loopFiguresOf(body, today));
    expect(loop.status.connected, isTrue);
    expect(loop.status.profileChanged, isFalse);
    final known = store().read()!;
    expect(known.id, 'A1');
    expect(known.name, 'Polar Loop A1');
    expect(known.figures, loopFiguresOf(body, today));
  });

  test('a band out of reach or refusing is not remembered', () async {
    platform.refusing.add('A1');
    final loop = open();

    await expectLater(
      loop.setUp(band, loopFiguresOf(body, today)!),
      throwsA(isA<LoopFailed>()),
    );
    expect(store().read(), isNull);
    expect(loop.status.loop, isNull);
    expect(platform.calls, contains('disconnect A1'));
  });

  test('as the app opens, the band remembered connects and gets its '
      'clock, each time it comes in reach', () async {
    await open().setUp(band, loopFiguresOf(body, today)!);
    await opened.removeLast().dispose();
    platform.calls.clear();

    final loop = open();
    await settled(loop);
    expect(bandCalls(), ['connect A1', 'setClock A1']);

    platform.goAway('A1');
    await settled(loop);
    expect(loop.status.connected, isFalse);
    expect(loop.status.loop!.lastSeen, isNotNull);

    platform.comeInReach('A1');
    await settled(loop);
    expect(bandCalls(), ['connect A1', 'setClock A1', 'setClock A1']);
    expect(loop.status.connected, isTrue);
  });

  test('what the band tells is kept', () async {
    final loop = open();
    await loop.setUp(band, loopFiguresOf(body, today)!);
    platform
      ..tell(LoopBattery('A1', 76))
      ..tell(LoopCharging('A1', charging: true))
      ..tell(LoopFirmware('A1', '1.2.3'))
      ..tell(LoopBattery('another', 5));
    await settled(loop);

    final known = store().read()!;
    expect(
      (known.battery, known.charging, known.firmware),
      (
        76,
        true,
        '1.2.3',
      ),
    );
  });

  test('a change of the profile is offered, not sent; sent when '
      'asked', () async {
    final loop = open();
    await loop.setUp(band, loopFiguresOf(body, today)!);
    platform.calls.clear();

    final heavier = ProfileContent(
      sex: body.sex,
      birthDate: body.birthDate,
      heightCm: body.heightCm,
      weightKg: 66,
      trainingBackground: body.trainingBackground,
      typicalDay: body.typicalDay,
      sleepGoal: body.sleepGoal,
    );
    await profile.save(heavier);
    await settled(loop);

    expect(loop.status.profileChanged, isTrue);
    expect(bandCalls(), isEmpty);

    await loop.sendProfile();
    await settled(loop);

    expect(platform.setUpWith['A1']!.weightKg, 66);
    expect(loop.status.profileChanged, isFalse);
    expect(store().read()!.figures, loopFiguresOf(heavier, today));
  });

  test('a profile lacking what the band needs offers nothing', () async {
    final loop = open();
    await loop.setUp(band, loopFiguresOf(body, today)!);
    await profile.save(const ProfileContent());
    await settled(loop);

    expect(loop.status.profileChanged, isFalse);
  });

  test('letting the band go resets it and forgets it', () async {
    final loop = open();
    await loop.setUp(band, loopFiguresOf(body, today)!);

    await loop.letGo();

    expect(platform.calls, containsAllInOrder(['reset A1', 'disconnect A1']));
    expect(store().read(), isNull);
    expect(loop.status.loop, isNull);
  });

  test('a band out of reach is not let go, and stays', () async {
    final loop = open();
    await loop.setUp(band, loopFiguresOf(body, today)!);
    platform.goAway('A1');
    await settled(loop);

    await expectLater(loop.letGo(), throwsA(isA<LoopFailed>()));
    expect(store().read(), isNotNull);
    expect(loop.status.loop, isNotNull);
  });

  test("each connection reads the band's own detection of training "
      '(ADR 0037, D2), which is set when the person says, its sensitivity '
      'as it was', () async {
    final loop = open();
    await loop.setUp(band, loopFiguresOf(body, today)!);
    await settled(loop);
    expect(
      loop.status.detection,
      const LoopTrainingDetection(
        on: false,
        minimumSeconds: 600,
        sensitivity: 1,
      ),
    );

    await loop.setTrainingDetection(on: true, minimumSeconds: 900);
    expect(platform.detectionSet, [(on: true, minimumSeconds: 900)]);
    expect(
      loop.status.detection,
      const LoopTrainingDetection(
        on: true,
        minimumSeconds: 900,
        sensitivity: 1,
      ),
    );
  });

  test(
    'a band out of reach has its detection of training left alone',
    () async {
      final loop = open();
      await loop.setUp(band, loopFiguresOf(body, today)!);
      platform.goAway('A1');
      await settled(loop);

      await expectLater(
        loop.setTrainingDetection(on: true, minimumSeconds: 600),
        throwsA(isA<LoopFailed>()),
      );
      expect(platform.detectionSet, isEmpty);
    },
  );

  test('closed with the person, the band is disconnected', () async {
    final loop = open();
    await loop.setUp(band, loopFiguresOf(body, today)!);

    await opened.removeLast().dispose();

    expect(platform.calls.last, 'disconnect A1');
  });

  group("the band's days (D37, D38)", () {
    final yesterday = DateTime.utc(2026, 10, 27);
    Map<String, Object?> summary(String date, int steps) => {
      'kind': 'summary',
      'date': date,
      'steps': steps,
    };

    /// A band set up and remembered, as the app opens again.
    Future<PolarLoop> setUpBand() async {
      final first = open();
      await first.setUp(band, loopFiguresOf(body, today)!);
      await settled(first);
      await opened.removeLast().dispose();
      platform.calls.clear();
      return open();
    }

    test(
      'as the band is ready, its days are read from four weeks back, '
      'kept sealed, and from then on deleted on it up to yesterday',
      () async {
        platform.days.add([
          summary('2026-10-27', 9876),
          summary('2026-10-28', 1200),
        ]);
        final loop = await setUpBand();
        await settled(loop);

        expect(platform.calls, contains('readDays A1 2026-09-30 -'));
        final all = await days.all();
        expect(all.map((day) => day.day?.steps), [1200, 9876]);
        expect(loop.status.loop?.keptUntil, yesterday);
        expect(store().read()?.keptUntil, yesterday);

        await loop.readDays();

        expect(reads().last, 'readDays A1 2026-10-28 2026-10-27');
      },
    );

    test('the band is read again on a connection only after half an hour, '
        'or when asked', () async {
      final loop = await setUpBand();
      await settled(loop);
      platform
        ..goAway('A1')
        ..comeInReach('A1');
      await settled(loop);

      expect(
        reads(),
        hasLength(1),
      );

      now = now.add(const Duration(minutes: 31));
      platform
        ..goAway('A1')
        ..comeInReach('A1');
      await settled(loop);

      expect(
        reads(),
        hasLength(2),
      );
    });

    test("what wasn't sealed isn't deleted: a read without the keys keeps "
        'nothing, and the next deletes nothing', () async {
      final keyless = TaygeteKeys(
        MemoryContentKeyGateway(),
        FakeContentCipher(),
        () async => null,
      );
      addTearDown(keyless.dispose);
      await keyless.refresh();
      days = DayRepository.sealed(MemoryDayGateway(), keyless);
      platform.days.add([summary('2026-10-27', 9876)]);
      final loop = await setUpBand();
      await settled(loop);

      expect(loop.status.loop?.keptUntil, isNull);
      await loop.readDays();
      expect(reads().last, 'readDays A1 2026-09-30 -');
    });

    test('the background job reads into the file what the app keeps as it '
        'opens; the file goes once kept', () async {
      final loop = await setUpBand();
      await settled(loop);
      await opened.removeLast().dispose();
      platform.inReach.remove('A1');
      File('${folder.path}/loop_days.txt').writeAsStringSync(
        '{"kind":"read","on":"2026-10-30","from":"2026-10-28","to":"2026-10-30"}\n'
        '{"kind":"summary","date":"2026-10-29","steps":4321}\n',
      );

      final again = open();
      await settled(again);

      expect((await days.all()).first.day?.steps, 4321);
      expect(again.status.loop?.keptUntil, DateTime.utc(2026, 10, 29));
      expect(File('${folder.path}/loop_days.txt').existsSync(), isFalse);
      expect(platform.backgroundConfig?.toMap(), {
        'folder': folder.path,
        'id': 'A1',
        'from': '2026-10-30',
        'keptUntil': '2026-10-29',
      });
    });

    test("a read that fails keeps what was kept, and isn't counted", () async {
      final loop = await setUpBand();
      await settled(loop);
      final before = loop.status.loop;
      platform.inReach.remove('A1');
      now = now.add(const Duration(hours: 1));

      await loop.readDays();

      expect(reads().last, startsWith('readDays'));
      expect(loop.status.loop?.lastRead, before?.lastRead);
      expect(loop.status.loop?.keptUntil, before?.keptUntil);
    });

    test('a session the band recorded becomes a workout once, and is '
        'remembered, so that a read again brings it no more (D39)', () async {
      final line = {
        'kind': 'session',
        'date': '2026-10-27',
        'id': '/U/0/20261027/E/173000#0',
        'start': '2026-10-27T17:30+01:00',
        'seconds': 2700,
        'sport': 1,
        'interval': 1,
        'heart': [120, 125],
      };
      platform.days.addAll([
        [line],
        [line],
      ]);
      final loop = await setUpBand();
      await settled(loop);
      final [workout] = await workouts.all();
      expect(workout.content?.activity, Activity.running);
      expect(loop.status.loop?.takenSessions.keys, [
        '/U/0/20261027/E/173000#0',
      ]);

      await workouts.delete(workout.id);
      await loop.readDays();

      expect(await workouts.all(), isEmpty);
      expect(store().read()?.takenSessions, {
        '/U/0/20261027/E/173000#0': DateTime.utc(2026, 10, 27),
      });
    });

    test('letting the band go stops the background job', () async {
      final loop = await setUpBand();
      await settled(loop);
      expect(platform.backgroundConfig, isNotNull);

      await loop.letGo();

      expect(platform.backgroundConfig, isNull);
    });
  });

  group("the band's firmware (D10, D40)", () {
    List<String> firmwareCalls() => [
      for (final call in platform.calls)
        if (call.contains('irmware')) call,
    ];

    Future<PolarLoop> setUpBand({FirmwareRelayGateway? relay}) async {
      final loop = open(relay: relay);
      await loop.setUp(band, loopFiguresOf(body, today)!);
      await settled(loop);
      return loop;
    }

    test("Polar is asked on the day's first connection, not again that "
        'day; an update found is remembered, never started', () async {
      platform.firmwareOffered = '2.1.0';
      final loop = await setUpBand();
      expect(firmwareCalls(), ['checkFirmware A1']);
      expect(store().read()?.firmwareOffered, '2.1.0');

      platform
        ..goAway('A1')
        ..comeInReach('A1');
      await settled(loop);
      expect(firmwareCalls(), ['checkFirmware A1']);

      day = today.add(const Duration(days: 1));
      platform
        ..goAway('A1')
        ..comeInReach('A1');
      await settled(loop);
      expect(firmwareCalls(), ['checkFirmware A1', 'checkFirmware A1']);
      expect(
        platform.calls.where((c) => c.startsWith('updateFirmware')),
        isEmpty,
      );
    });

    test('asked for, Polar is asked again; none offered then forgets '
        'the update', () async {
      platform.firmwareOffered = '2.1.0';
      final loop = await setUpBand();
      platform.firmwareOffered = null;

      expect(await loop.checkFirmware(), isNull);
      expect(firmwareCalls(), ['checkFirmware A1', 'checkFirmware A1']);
      expect(loop.status.loop?.firmwareOffered, isNull);
    });

    test('a band not connected is not asked', () async {
      final loop = await setUpBand();
      platform.goAway('A1');
      await settled(loop);

      await expectLater(loop.checkFirmware(), throwsA(isA<LoopFailed>()));
    });

    test('through the instance, the relay is asked and Polar never '
        'directly', () async {
      final relay = FakeFirmwareRelay()..version = '2.1.0';
      final loop = await setUpBand(relay: relay);
      expect(firmwareCalls(), ['checkFirmware A1']);

      loop.setFirmwareVia(FirmwareVia.instance);
      expect(await loop.checkFirmware(), '2.1.0');
      expect(relay.checked, [
        (uuid: 'uuid-A1', version: '1.0.0', hardwareCode: 'hw-1'),
      ]);
      expect(firmwareCalls(), ['checkFirmware A1', 'firmwareInfo A1']);
      expect(store().read()?.firmwareVia, FirmwareVia.instance);
    });

    test('a relay switched off refuses, and Polar is not asked in its '
        'place', () async {
      final relay = FakeFirmwareRelay()..on = false;
      final loop = await setUpBand(relay: relay);
      expect(loop.status.relayOffered, isFalse);
      loop.setFirmwareVia(FirmwareVia.instance);
      platform.calls.clear();

      await expectLater(loop.checkFirmware(), throwsA(isA<LoopFailed>()));
      expect(firmwareCalls(), ['firmwareInfo A1']);
    });

    test('the instance offering a relay is told', () async {
      final loop = await setUpBand(relay: FakeFirmwareRelay());
      expect(loop.status.relayOffered, isTrue);
    });

    test('an update reads and keeps the band first, then writes it and '
        'sets the band up again with the figures it had', () async {
      platform.firmwareOffered = '2.1.0';
      final loop = await setUpBand();
      platform.calls.clear();
      final stages = <String?>[];
      final following = loop.changes.listen(
        (status) => stages.add(status.firmwareStage),
      );

      await loop.updateFirmware();
      await settled(loop);
      await following.cancel();

      expect(
        platform.calls,
        containsAllInOrder([
          'readDays A1 2026-09-30 -',
          'updateFirmware A1',
          'connect A1',
          'setUp A1',
          'setClock A1',
        ]),
      );
      expect(platform.setUpWith['A1'], loopFiguresOf(body, today));
      expect(
        stages,
        containsAllInOrder([
          'reading',
          'fetching',
          'writing',
          'done',
          'restarting',
          null,
        ]),
      );
      expect(loop.status.firmwareStage, isNull);
      final known = store().read()!;
      expect(known.firmware, '2.1.0');
      expect(known.firmwareOffered, isNull);
    });

    test('through the instance, the file relayed is written and gone '
        'afterwards', () async {
      final relay = FakeFirmwareRelay()..version = '2.1.0';
      final loop = await setUpBand(relay: relay);
      loop.setFirmwareVia(FirmwareVia.instance);
      await loop.checkFirmware();
      platform.calls.clear();

      await loop.updateFirmware();

      expect(relay.downloaded, ['hw-1/2.1.0']);
      expect(platform.calls, contains('updateFirmware A1 file'));
      expect(File('${folder.path}/loop_firmware.zip').existsSync(), isFalse);
    });

    test('through the instance, another version than the one agreed to is '
        'never written: it is offered instead', () async {
      final relay = FakeFirmwareRelay()..version = '2.1.0';
      final loop = await setUpBand(relay: relay);
      loop.setFirmwareVia(FirmwareVia.instance);
      await loop.checkFirmware();
      relay.version = '2.2.0';
      platform.calls.clear();

      await expectLater(loop.updateFirmware(), throwsA(isA<LoopFailed>()));

      expect(relay.downloaded, isEmpty);
      expect(
        platform.calls.where((c) => c.startsWith('updateFirmware')),
        isEmpty,
      );
      expect(store().read()?.firmwareOffered, '2.2.0');
      expect(store().read()?.firmware, isNot('2.2.0'));
    });

    test('a read failing leaves the band untouched', () async {
      platform.firmwareOffered = '2.1.0';
      final loop = await setUpBand();
      platform.readFails = true;

      await expectLater(loop.updateFirmware(), throwsA(isA<LoopFailed>()));
      expect(
        platform.calls.where((c) => c.startsWith('updateFirmware')),
        isEmpty,
      );
      expect(loop.status.firmwareStage, isNull);
    });

    test('an update failing keeps the update offered', () async {
      platform
        ..firmwareOffered = '2.1.0'
        ..firmwareFails = true;
      final loop = await setUpBand();

      await expectLater(loop.updateFirmware(), throwsA(isA<LoopFailed>()));
      expect(loop.status.firmwareStage, isNull);
      expect(store().read()?.firmwareOffered, '2.1.0');
    });
  });
}
