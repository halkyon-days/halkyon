import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/cadence_model.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/recorder_music.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/bloc/recording_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/device_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/live_recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

import '../../support/fake_recorder_platform.dart';
import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_workout_gateway.dart';

/// Recording a workout (ADR 0030, D16, D18, D19, D21): permissions asked as
/// it starts, the service's lines followed, stopped, saved or discarded, and
/// a recording cut off or still running found as the app opens.
void main() {
  final start = DateTime.utc(2026, 10, 28, 7, 30);
  late Directory folder;
  late File file;
  late FakeRecorderPlatform platform;
  late WorkoutRepository workouts;
  late StreamController<void> ticks;
  late UnlockedAccountKeys alice;
  final opened = <RecordingBloc>[];
  final keys = <TaygeteKeys>[];

  /// The person's workouts on this device, with the account's keys or
  /// without them.
  Future<WorkoutRepository> workoutsOf(UnlockedAccountKeys? account) async {
    final held = TaygeteKeys(
      MemoryContentKeyGateway(),
      SodiumContentCipher(),
      () async => account,
    );
    keys.add(held);
    await held.refresh();
    return WorkoutRepository.sealed(MemoryWorkoutGateway(), held);
  }

  RecorderNotice notice(LiveRecording live) => RecorderNotice(
    title: live.paused ? '${live.activity.name} paused' : live.activity.name,
    text: '${live.distanceMetres ?? ''} m',
    moving: live.paused ? null : live.movingTime,
    shownAt: clock.now(),
    pause: 'Pause',
    resume: 'Resume',
    channelName: 'Recording',
  );

  /// The person's Loop, where they have one (D41).
  String? loop;

  /// What a recording plays, as the app makes it (D48); none by default.
  RecorderMusic? Function(MusicChoice choice, Activity activity)? music;

  /// The bloc as the screen opens it.
  Future<RecordingBloc> open() async {
    final bloc = RecordingBloc(
      platform,
      workouts,
      file,
      {
        for (final kind in DeviceKind.values)
          kind: DeviceStore(File('${folder.path}/${kind.name}.json')),
      },
      notice: notice,
      ticks: ticks.stream,
      loop: () => loop,
      planOf: (plan, {cadence}) async => {
        'name': plan.name,
        if (cadence != null) 'cadence': cadence.usual,
      },
      musicOf: (choice, activity) async => music?.call(choice, activity),
      announcementsOf: (activity) => {'activity': activity.name},
      routeOf: (route, activity) => {
        'name': route.name,
        'activity': activity.name,
      },
    )..add(const RecordingEventOpened());
    opened.add(bloc);
    await bloc.stream.firstWhere((s) => s.phase != RecordingPhase.loading);
    return bloc;
  }

  /// Lets the bloc take in what came and look again, as a second passing.
  Future<RecordingState> tick(RecordingBloc bloc) async {
    await pumpEventQueue();
    ticks.add(null);
    await pumpEventQueue();
    return bloc.state;
  }

  setUpAll(() async {
    alice = (await SodiumAccountCrypto().newAccount('alice password')).keys;
  });

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('recording');
    file = File('${folder.path}/recording.txt');
    platform = FakeRecorderPlatform()..now = start;
    workouts = await workoutsOf(alice);
    ticks = StreamController<void>.broadcast();
  });

  tearDown(() async {
    for (final bloc in opened) {
      await bloc.close();
    }
    opened.clear();
    for (final held in keys) {
      held.dispose();
    }
    keys.clear();
    await ticks.close();
    await folder.delete(recursive: true);
  });

  test('a run asks for location, notifications and the step detector, and '
      'records into the file, pausing by steps', () async {
    final bloc = await open();
    expect(bloc.state.phase, RecordingPhase.idle);

    await withClock(Clock.fixed(start), () async {
      bloc.add(const RecordingEventStartRequested(Activity.running));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
    });

    expect(platform.asked, [
      {
        RecorderPermission.location,
        RecorderPermission.notifications,
        RecorderPermission.activity,
      },
    ]);
    expect(platform.started.single.path, file.path);
    expect(platform.started.single.autoPause, AutoPauseBy.steps);
    expect(platform.notices.single.title, 'running');
  });

  test(
    'a ride pauses by speed and asks for no step detector; without '
    'auto-pause a walk still asks for it, its steps its cadence (D48)',
    () async {
      final bloc = await open();
      bloc.add(const RecordingEventStartRequested(Activity.cycling));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
      bloc.add(const RecordingEventStopRequested());
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.stopped);
      bloc.add(const RecordingEventDiscardRequested());
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.idle);

      bloc.add(
        const RecordingEventStartRequested(Activity.walking, autoPause: false),
      );
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

      expect(platform.asked, [
        {RecorderPermission.location, RecorderPermission.notifications},
        {
          RecorderPermission.location,
          RecorderPermission.notifications,
          RecorderPermission.activity,
        },
      ]);
      expect(platform.started.map((s) => s.autoPause), [
        AutoPauseBy.bike,
        null,
      ]);
    },
  );

  test('without location a GPS activity starts not, and says why', () async {
    platform.allows = {RecorderPermission.notifications};
    final bloc = await open();

    bloc.add(const RecordingEventStartRequested(Activity.running));
    final state = await bloc.stream.firstWhere((s) => s.locationRefused);

    expect(state.phase, RecordingPhase.idle);
    expect(platform.started, isEmpty);
  });

  test('refused notifications and steps leave it recording', () async {
    platform.allows = {RecorderPermission.location};
    final bloc = await open();

    bloc.add(const RecordingEventStartRequested(Activity.running));
    await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

    expect(platform.started, hasLength(1));
  });

  test('a service that began after the app listened, its header written to '
      'the file alone, is followed all the same (D65)', () async {
    platform.beginsLate = true;
    var now = start;
    await withClock(Clock(() => now), () async {
      final bloc = await open();
      bloc.add(const RecordingEventStartRequested(Activity.walking));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
      await pumpEventQueue();

      platform
        ..begin()
        ..now = start.add(const Duration(seconds: 1))
        ..write('p @ 0 0 500 -')
        ..now = start.add(const Duration(seconds: 30))
        ..write('p @ ${(100 * 89.932).round()} 0 500 -');
      now = start.add(const Duration(seconds: 30));
      final live = (await tick(bloc)).live!;

      expect(live.distanceMetres, 100);
      expect(live.movingTime, const Duration(seconds: 30));
      expect(platform.notices.last.text, '100 m');

      // What comes after is taken in once, as it comes.
      platform
        ..now = start.add(const Duration(seconds: 60))
        ..write('p @ ${(200 * 89.932).round()} 0 500 -');
      now = start.add(const Duration(seconds: 60));
      expect((await tick(bloc)).live!.distanceMetres, 200);
    });
  });

  test('it follows the service: distance, an automatic pause, a pause by '
      'hand, and shows each change in the notification', () async {
    var now = start;
    await withClock(Clock(() => now), () async {
      final bloc = await open();
      bloc.add(const RecordingEventStartRequested(Activity.running));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

      platform
        ..now = start.add(const Duration(seconds: 1))
        ..write('p @ 0 0 500 -')
        ..now = start.add(const Duration(seconds: 30))
        ..write('p @ ${(100 * 89.932).round()} 0 500 -');
      now = start.add(const Duration(seconds: 30));
      final live = (await tick(bloc)).live!;
      expect(live.distanceMetres, 100);
      expect(live.movingTime, const Duration(seconds: 30));
      expect(platform.notices.last.text, '100 m');

      platform.write('pause @ auto');
      expect((await tick(bloc)).live!.autoPaused, isTrue);
      expect(platform.notices.last.title, 'running paused');

      bloc.add(const RecordingEventResumeRequested());
      await tick(bloc);
      bloc.add(const RecordingEventPauseRequested());
      await tick(bloc);

      expect(platform.byHand, [false, true]);
      expect(bloc.state.live!.paused, isTrue);
      expect(bloc.state.live!.autoPaused, isFalse);
    });
  });

  test("samples and the sensors' readings show with the next second, not "
      'each as it comes; a pause at once', () async {
    await withClock(
      Clock.fixed(start.add(const Duration(seconds: 5))),
      () async {
        final bloc = await open();
        bloc.add(const RecordingEventStartRequested(Activity.cycling));
        await bloc.stream.firstWhere(
          (s) => s.phase == RecordingPhase.recording,
        );
        await pumpEventQueue();
        final shown = <RecordingState>[];
        final watching = bloc.stream.listen(shown.add);

        for (var s = 1; s <= 5; s++) {
          platform
            ..now = start.add(Duration(seconds: s))
            ..write('p @ ${s * 500} 0 500 -')
            ..write('h @ 140')
            ..write('w @ ${s * 2}')
            ..write('c @ 90')
            ..write('pw @ 200')
            ..write('r @ 24.0 $s ${s * 4} 200');
        }
        await pumpEventQueue();
        expect(shown, isEmpty);
        await tick(bloc);
        expect(shown, hasLength(1));
        expect(shown.single.live!.cadence, 90);
        expect(shown.single.live!.watts, 200);

        platform.write('pause @ manual');
        await pumpEventQueue();
        expect(shown, hasLength(2));
        expect(shown.last.live!.paused, isTrue);
        await watching.cancel();
      },
    );
  });

  test('stopped, it is saved as a workout with its series, and the file '
      'goes', () async {
    final bloc = await open();
    bloc.add(const RecordingEventStartRequested(Activity.running));
    await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
    platform
      ..write('p @ 0 0 500 -')
      ..now = start.add(const Duration(seconds: 60))
      ..write('p @ ${(200 * 89.932).round()} 0 500 -')
      ..write('h @ 140');

    bloc.add(const RecordingEventStopRequested());
    final stopped = await bloc.stream.firstWhere(
      (s) => s.phase == RecordingPhase.stopped,
    );
    expect(stopped.recording!.finished, isTrue);

    bloc.add(const RecordingEventSaveRequested());
    await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.idle);

    final saved = (await workouts.all()).single;
    expect(saved.content!.activity, Activity.running);
    expect(saved.content!.distanceMetres, 200);
    expect(
      (await workouts.series(saved.id)).map((c) => c.kind),
      containsAll([SeriesKind.position, SeriesKind.heartRate]),
    );
    expect(file.existsSync(), isFalse);
    expect(bloc.state.lastActivity, Activity.running);
  });

  test('discarded, nothing is saved and the file goes', () async {
    final bloc = await open();
    bloc.add(const RecordingEventStartRequested(Activity.running));
    await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
    bloc.add(const RecordingEventStopRequested());
    await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.stopped);

    bloc.add(const RecordingEventDiscardRequested());
    await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.idle);

    expect(await workouts.all(), isEmpty);
    expect(file.existsSync(), isFalse);
  });

  test('a device without the keys saves nothing, and keeps the file to try '
      'again', () async {
    workouts = await workoutsOf(null);
    final bloc = await open();
    bloc.add(const RecordingEventStartRequested(Activity.running));
    await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
    bloc.add(const RecordingEventStopRequested());
    await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.stopped);

    bloc.add(const RecordingEventSaveRequested());
    final failed = await bloc.stream.firstWhere((s) => s.saveFailed);

    expect(failed.phase, RecordingPhase.stopped);
    expect(file.existsSync(), isTrue);
    expect(await workouts.all(), isEmpty);
  });

  test('a file cut off is found as it opens, and saved up to its last '
      'sample', () async {
    file.writeAsStringSync(
      'taygete-recording 1 cycling ${start.millisecondsSinceEpoch}\n'
      'p ${start.millisecondsSinceEpoch} 0 0 500 -\n'
      'h ${start.add(const Duration(minutes: 32)).millisecondsSinceEpoch} 120\n'
      'p 17',
    );

    final bloc = await open();
    expect(bloc.state.phase, RecordingPhase.cutOff);
    expect(
      bloc.state.recording!.lastSampleAt,
      start.add(const Duration(minutes: 32)),
    );

    bloc.add(const RecordingEventSaveRequested());
    await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.idle);

    final saved = (await workouts.all()).single.content!;
    expect(saved.activity, Activity.cycling);
    expect(saved.endedAt, start.add(const Duration(minutes: 32)));
    expect(file.existsSync(), isFalse);
  });

  test("a file stopped but not saved is offered again; one it can't read "
      'is thrown away', () async {
    file.writeAsStringSync(
      'taygete-recording 1 walking ${start.millisecondsSinceEpoch}\n'
      'end ${start.add(const Duration(minutes: 5)).millisecondsSinceEpoch}\n',
    );
    expect((await open()).state.phase, RecordingPhase.stopped);

    file.writeAsStringSync('nothing of ours\n');
    expect((await open()).state.phase, RecordingPhase.idle);
    expect(file.existsSync(), isFalse);
  });

  test('a recording still running as the app comes back is followed from '
      'its start', () async {
    file.writeAsStringSync(
      'taygete-recording 1 running ${start.millisecondsSinceEpoch}\n'
      'p ${start.millisecondsSinceEpoch} 0 0 500 -\n',
    );
    platform.runOn(file.path);

    final bloc = await open();
    expect(bloc.state.phase, RecordingPhase.recording);
    platform
      ..now = start.add(const Duration(seconds: 30))
      ..write('p @ ${(100 * 89.932).round()} 0 500 -');

    expect((await tick(bloc)).live!.distanceMetres, 100);
    expect(platform.started, isEmpty);
  });

  test('the activity last recorded is the one chosen next', () async {
    await workouts.save(
      WorkoutContent(
        activity: Activity.hiking,
        startedAt: start,
        endedAt: start.add(const Duration(hours: 2)),
      ),
      const [],
    );

    expect((await open()).state.lastActivity, Activity.hiking);
  });

  group('the strap (D27)', () {
    const polar = KnownDevice(
      address: 'A0:9E:1A:00:00:01',
      name: 'Polar H10 1234',
    );

    test("one chosen is remembered in the person's folder, and used as a "
        'recording starts', () async {
      final bloc = await open();
      expect(bloc.state.strap, isNull);
      bloc.add(const RecordingEventDeviceChosen(DeviceKind.strap, polar));
      await bloc.stream.firstWhere((s) => s.strap == polar);

      expect((await open()).state.strap, polar);
      bloc.add(const RecordingEventStartRequested(Activity.running));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
      expect(platform.started.single.strap, polar.address);
    });

    test(
      'switched off for a workout, it is left out of that one alone',
      () async {
        final bloc = await open();
        bloc.add(const RecordingEventDeviceChosen(DeviceKind.strap, polar));
        await bloc.stream.firstWhere((s) => s.strap == polar);

        bloc.add(
          const RecordingEventStartRequested(Activity.running, useStrap: false),
        );
        await bloc.stream.firstWhere(
          (s) => s.phase == RecordingPhase.recording,
        );

        expect(platform.started.single.strap, isNull);
        expect(bloc.state.strap, polar);
      },
    );

    test('forgotten, none is used', () async {
      final bloc = await open();
      bloc.add(const RecordingEventDeviceChosen(DeviceKind.strap, polar));
      await bloc.stream.firstWhere((s) => s.strap == polar);
      bloc.add(const RecordingEventDeviceForgotten(DeviceKind.strap));
      await bloc.stream.firstWhere((s) => s.strap == null);

      expect((await open()).state.strap, isNull);
      bloc.add(const RecordingEventStartRequested(Activity.cycling));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
      expect(platform.started.single.strap, isNull);
    });
  });

  group('the Loop (D41)', () {
    tearDown(() => loop = null);

    test("a recording starts with the person's Loop, strap or not, and "
        'without one where they have none', () async {
      final bloc = await open();
      bloc.add(const RecordingEventStartRequested(Activity.running));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
      bloc.add(const RecordingEventStopRequested());
      await bloc.stream.firstWhere((s) => s.phase != RecordingPhase.recording);
      bloc.add(const RecordingEventDiscardRequested());
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.idle);

      loop = 'A1';
      bloc.add(
        const RecordingEventStartRequested(Activity.running, useStrap: false),
      );
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

      expect(platform.started.map((s) => s.loop), [null, 'A1']);
    });
  });

  group('a plan (D42)', () {
    const plan = PlanContent(
      name: 'Tabata',
      blocks: [
        PlanBlock(
          steps: [
            PlanStep(
              kind: StepKind.work,
              end: EndAfterTime(Duration(seconds: 20)),
            ),
          ],
          repeat: 8,
        ),
      ],
    );

    test('one chosen goes to the recorder as it takes it; none, nothing '
        'goes', () async {
      final bloc = await open();
      bloc.add(const RecordingEventStartRequested(Activity.running));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
      bloc.add(const RecordingEventStopRequested());
      await bloc.stream.firstWhere((s) => s.phase != RecordingPhase.recording);
      bloc.add(const RecordingEventDiscardRequested());
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.idle);

      bloc.add(
        const RecordingEventStartRequested(Activity.running, plan: plan),
      );
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

      expect(platform.started.map((s) => s.plan), [
        null,
        {'name': 'Tabata'},
      ]);
    });

    test('Lap goes to the recorder', () async {
      final bloc = await open();
      bloc.add(
        const RecordingEventStartRequested(Activity.running, plan: plan),
      );
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

      bloc.add(const RecordingEventLapRequested());
      await pumpEventQueue();

      expect(platform.laps, 1);
    });

    test('its steps show as the recorder writes them', () async {
      final bloc = await open();
      bloc.add(
        const RecordingEventStartRequested(Activity.running, plan: plan),
      );
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

      platform
        ..write(
          'plan @ {"schemaVersion":1,"name":"Tabata","blocks":[{"repeat":8,'
          '"steps":[{"kind":"work","end":{"by":"time","seconds":20}}]}]}',
        )
        ..write('step @ 0');
      final state = await tick(bloc);

      expect(state.live?.plan?.index, 0);
      expect(state.live?.plan?.count, 8);
    });
  });

  test("the bike's sensors chosen go to the recorder on a ride, not on a "
      'run, and are remembered (D49)', () async {
    var bloc = await open();
    const sensor = KnownDevice(address: 'AA:01', name: 'Speed');
    const meter = KnownDevice(address: 'AA:02', name: 'Power');
    bloc
      ..add(const RecordingEventDeviceChosen(DeviceKind.speedSensor, sensor))
      ..add(const RecordingEventDeviceChosen(DeviceKind.powerMeter, meter));
    await bloc.stream.firstWhere((s) => s.powerMeter != null);
    await bloc.close();

    bloc = await open();
    expect(bloc.state.speedSensor, sensor);
    expect(bloc.state.powerMeter, meter);
    Future<void> record(Activity activity) async {
      bloc.add(RecordingEventStartRequested(activity));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
      bloc.add(const RecordingEventStopRequested());
      await bloc.stream.firstWhere((s) => s.phase != RecordingPhase.recording);
      bloc.add(const RecordingEventDiscardRequested());
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.idle);
    }

    await record(Activity.cycling);
    await record(Activity.running);

    expect(platform.started.first.speedSensor, 'AA:01');
    expect(platform.started.first.powerMeter, 'AA:02');
    expect(platform.started.last.speedSensor, isNull);
    expect(platform.started.last.powerMeter, isNull);
  });

  test("a ride's GPS measures the speed sensor's wheel, which the next ride "
      'starts with; one typed stays (D49)', () async {
    final bloc = await open();
    bloc.add(
      const RecordingEventDeviceChosen(
        DeviceKind.speedSensor,
        KnownDevice(address: 'AA:01'),
      ),
    );
    await bloc.stream.firstWhere((s) => s.speedSensor != null);
    bloc.add(const RecordingEventStartRequested(Activity.cycling));
    await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
    expect(platform.started.single.wheelMm, defaultWheelMm);
    platform.write('wheelsize @ 2105');
    // 2.5 km in 500 s, the wheel turning 1190 times: a 2.1 m wheel.
    for (var s = 0; s <= 500; s += 10) {
      platform
        ..now = start.add(Duration(seconds: s))
        ..write('p @ ${(s * 5 * 89.932).round()} 0 500 -')
        ..write('w @ ${(s * 2.38).round()}');
    }
    bloc.add(const RecordingEventStopRequested());
    await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.stopped);
    bloc.add(const RecordingEventSaveRequested());
    final saved = await bloc.stream.firstWhere(
      (s) => s.phase == RecordingPhase.idle,
    );

    expect(saved.speedSensor!.wheelMm, closeTo(2100, 5));
    expect(saved.speedSensor!.wheelTyped, isFalse);
    bloc.add(const RecordingEventWheelSet(2096));
    final typed = await bloc.stream.firstWhere(
      (s) => s.speedSensor?.wheelTyped ?? false,
    );
    expect(typed.speedSensor!.wheelMm, 2096);
    bloc.add(const RecordingEventStartRequested(Activity.cycling));
    await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
    expect(platform.started.last.wheelMm, 2096);
  });

  test('announcements go to the recorder where switched on (D49)', () async {
    final bloc = await open();
    Future<void> record(Activity activity, {required bool announce}) async {
      bloc.add(RecordingEventStartRequested(activity, announce: announce));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
      bloc.add(const RecordingEventStopRequested());
      await bloc.stream.firstWhere((s) => s.phase != RecordingPhase.recording);
      bloc.add(const RecordingEventDiscardRequested());
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.idle);
    }

    await record(Activity.cycling, announce: true);
    await record(Activity.cycling, announce: false);

    expect(platform.started.first.announce, {'activity': 'cycling'});
    expect(platform.started.last.announce, isNull);
  });

  group('music (D48)', () {
    const model = CadenceModel(intercept: 150, slope: 8, usual: 172);
    const plan = PlanContent(
      name: 'Tempo',
      blocks: [
        PlanBlock(
          steps: [
            PlanStep(
              kind: StepKind.work,
              end: EndAfterTime(Duration(minutes: 20)),
            ),
          ],
        ),
      ],
    );

    setUp(() {
      music = (choice, activity) => choice == MusicChoice.off
          ? null
          : (
              music: {'choice': choice.name, 'activity': activity.name},
              cadence: model,
            );
    });

    test("what was chosen goes to the recorder, and a run's plan asks its "
        'steps for cadences by the model; off, nothing plays', () async {
      final bloc = await open();
      bloc.add(
        const RecordingEventStartRequested(
          Activity.running,
          plan: plan,
          music: MusicChoice.metronome,
        ),
      );
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
      bloc.add(const RecordingEventStopRequested());
      await bloc.stream.firstWhere((s) => s.phase != RecordingPhase.recording);
      bloc.add(const RecordingEventDiscardRequested());
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.idle);

      bloc.add(
        const RecordingEventStartRequested(Activity.running, plan: plan),
      );
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

      expect(platform.started.first.music, {
        'choice': 'metronome',
        'activity': 'running',
      });
      expect(platform.started.first.plan, {'name': 'Tempo', 'cadence': 172});
      expect(platform.started.last.music, isNull);
      expect(platform.started.last.plan, {'name': 'Tempo'});
    });

    test('a walk plays, but its plan asks for no cadence: the model is '
        "a run's", () async {
      final bloc = await open();
      bloc.add(
        const RecordingEventStartRequested(
          Activity.walking,
          plan: plan,
          music: MusicChoice.music,
        ),
      );
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

      expect(platform.started.single.music, isNotNull);
      expect(platform.started.single.plan, {'name': 'Tempo'});
    });
  });

  group('a route (D45)', () {
    const route = RouteContent(
      name: 'Park',
      profile: RouteProfile.run,
      waypoints: [LatLng(50, 10), LatLng(50.005, 10)],
      planned: RouteGeometry(
        points: [LatLng(50, 10), LatLng(50.005, 10)],
        distanceMetres: 556,
      ),
    );

    test('one chosen goes to the recorder as it takes it, for the activity '
        'recorded; none, nothing goes', () async {
      final bloc = await open();
      bloc.add(const RecordingEventStartRequested(Activity.running));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);
      bloc.add(const RecordingEventStopRequested());
      await bloc.stream.firstWhere((s) => s.phase != RecordingPhase.recording);
      bloc.add(const RecordingEventDiscardRequested());
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.idle);

      bloc.add(
        const RecordingEventStartRequested(Activity.cycling, route: route),
      );
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

      expect(platform.started.map((s) => s.route), [
        null,
        {'name': 'Park', 'activity': 'cycling'},
      ]);
    });
  });

  group('the rower (D28)', () {
    const rower = KnownDevice(address: 'C4:00:00:00:00:01', name: 'MRK-950R');

    test('a row asks for nearby devices and notifications, records with the '
        'rower, and pauses by its strokes', () async {
      final bloc = await open();
      bloc.add(const RecordingEventDeviceChosen(DeviceKind.rower, rower));
      await bloc.stream.firstWhere((s) => s.rower == rower);

      bloc.add(const RecordingEventStartRequested(Activity.indoorRowing));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

      expect(platform.asked.single, {
        RecorderPermission.bluetooth,
        RecorderPermission.notifications,
      });
      expect(platform.started.single.rower, rower.address);
      expect(platform.started.single.autoPause, AutoPauseBy.strokes);
      expect((await open()).state.rower, rower);
    });

    test('a ride indoors asks for no location, starts without GPS or a route, '
        'and waits for no sensor (D66)', () async {
      final bloc = await open();
      bloc.add(const RecordingEventStartRequested(Activity.indoorCycling));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

      // The activity's permission is what lets Android keep it running
      // where nothing else gives the service a type.
      expect(platform.asked.single, {
        RecorderPermission.activity,
        RecorderPermission.notifications,
      });
      expect(platform.started.single.autoPause, isNull);
      expect(platform.started.single.route, isNull);
    });

    test("a ride indoors takes the bike's sensors, as a ride outdoors does "
        '(D66)', () async {
      final bloc = await open();
      bloc.add(
        const RecordingEventDeviceChosen(DeviceKind.powerMeter, rower),
      );
      await bloc.stream.firstWhere((s) => s.powerMeter == rower);
      bloc.add(const RecordingEventStartRequested(Activity.indoorCycling));
      await bloc.stream.firstWhere((s) => s.phase == RecordingPhase.recording);

      expect(platform.started.single.powerMeter, rower.address);
    });

    test(
      'without the activity permission a ride indoors starts not (D66)',
      () async {
        final bloc = await open();
        platform.allows = {RecorderPermission.notifications};
        bloc.add(const RecordingEventStartRequested(Activity.indoorCycling));
        await bloc.stream.firstWhere((s) => s.activityRefused);

        expect(platform.started, isEmpty);
        expect(bloc.state.phase, RecordingPhase.idle);
      },
    );

    test(
      'without a rower, or without nearby devices, a row starts not',
      () async {
        final bloc = await open();
        bloc.add(const RecordingEventStartRequested(Activity.indoorRowing));
        await bloc.stream.firstWhere((s) => s.rowerMissing);
        expect(platform.started, isEmpty);

        bloc.add(const RecordingEventDeviceChosen(DeviceKind.rower, rower));
        await bloc.stream.firstWhere((s) => s.rower == rower);
        platform.allows = {RecorderPermission.notifications};
        bloc.add(const RecordingEventStartRequested(Activity.indoorRowing));
        await bloc.stream.firstWhere((s) => s.bluetoothRefused);

        expect(platform.started, isEmpty);
        expect(bloc.state.phase, RecordingPhase.idle);
      },
    );

    test('a rower forgotten is gone', () async {
      final bloc = await open();
      bloc.add(const RecordingEventDeviceChosen(DeviceKind.rower, rower));
      await bloc.stream.firstWhere((s) => s.rower == rower);
      bloc.add(const RecordingEventDeviceForgotten(DeviceKind.rower));
      await bloc.stream.firstWhere((s) => s.rower == null);

      expect((await open()).state.rower, isNull);
    });
  });
}
