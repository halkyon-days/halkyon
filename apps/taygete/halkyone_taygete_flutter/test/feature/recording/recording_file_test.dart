import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recording_file.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

/// The file the recorder appends to (ADR 0030, D18): a sample a line, read
/// back whole, a line cut short dropped.
void main() {
  final start = DateTime.utc(2026, 10, 28, 7, 30);
  int at(int seconds) =>
      start.add(Duration(seconds: seconds)).millisecondsSinceEpoch;
  final header = 'taygete-recording 1 running ${at(0)}\n';

  test("the bike's sensors read: the wheel, the crank, the watts and their "
      'states (D49)', () {
    final recording = readRecording(
      '$header'
      'csc ${at(0)} connected\n'
      'wheelsize ${at(0)} 2105\n'
      'power ${at(0)} connecting\n'
      'w ${at(1)} 3\n'
      'c ${at(1)} 88\n'
      'pw ${at(2)} 240\n'
      'pw ${at(3)} x\n',
    )!;

    DateTime time(int seconds) => start.add(Duration(seconds: seconds));
    expect(recording.wheel, [Reading(time: time(1), value: 3)]);
    expect(recording.wheelMm, 2105);
    expect(recording.pedalling, [Reading(time: time(1), value: 88)]);
    expect(recording.power, [Reading(time: time(2), value: 240)]);
    expect(recording.speedSensors, [
      LinkMark(time: time(0), state: LinkState.connected),
    ]);
    expect(recording.powerMeters, [
      LinkMark(time: time(0), state: LinkState.connecting),
    ]);
  });

  test("the barometer's pressure reads in tenths of a pascal (D49)", () {
    final recording = readRecording(
      '$header'
      'b ${at(5)} 1001234\n'
      'b ${at(10)} x\n'
      'b ${at(15)} 1001200\n',
    )!;

    expect(recording.pressures, [
      Pressure(
        time: start.add(const Duration(seconds: 5)),
        decipascals: 1001234,
      ),
      Pressure(
        time: start.add(const Duration(seconds: 15)),
        decipascals: 1001200,
      ),
    ]);
  });

  test('a finished recording reads with every sample, in its order', () {
    final recording = readRecording(
      '$header'
      'p ${at(1)} 525200000 134050000 450 3400\n'
      'h ${at(1)} 121\n'
      's ${at(2)}\n'
      'pause ${at(3)} auto\n'
      'resume ${at(9)} auto\n'
      'p ${at(10)} 525201000 134051000 2900 -\n'
      'pause ${at(11)} manual\n'
      'resume ${at(12)} manual\n'
      'end ${at(20)}\n',
    );

    expect(
      recording,
      Recording(
        activity: Activity.running,
        startedAt: start,
        fixes: [
          Fix(
            time: start.add(const Duration(seconds: 1)),
            latE7: 525200000,
            lonE7: 134050000,
            accuracyCm: 450,
            altitudeCm: 3400,
          ),
          Fix(
            time: start.add(const Duration(seconds: 10)),
            latE7: 525201000,
            lonE7: 134051000,
            accuracyCm: 2900,
          ),
        ],
        heartRates: [
          HeartRate(time: start.add(const Duration(seconds: 1)), bpm: 121),
        ],
        steps: [start.add(const Duration(seconds: 2))],
        pauses: [
          PauseMark(time: start.add(const Duration(seconds: 3)), auto: true),
          PauseMark(
            time: start.add(const Duration(seconds: 9)),
            paused: false,
            auto: true,
          ),
          PauseMark(time: start.add(const Duration(seconds: 11))),
          PauseMark(
            time: start.add(const Duration(seconds: 12)),
            paused: false,
          ),
        ],
        endedAt: start.add(const Duration(seconds: 20)),
      ),
    );
    expect(recording!.finished, isTrue);
  });

  test('a recording cut off is unfinished, its last line dropped where it '
      'was cut short', () {
    final recording = readRecording(
      '$header'
      'p ${at(1)} 525200000 134050000 450 -\n'
      'h ${at(4)} 130\n'
      'p ${at(5)} 5252',
    )!;

    expect(recording.finished, isFalse);
    expect(recording.endedAt, isNull);
    expect(recording.fixes, hasLength(1));
    expect(recording.lastSampleAt, start.add(const Duration(seconds: 4)));
  });

  test("a line it can't read is skipped, the rest kept", () {
    final recording = readRecording(
      '$header'
      'p ${at(1)} 525200000 134050000 450 -\n'
      'p ${at(2)} north east 450 -\n'
      'cadence ${at(3)} 88\n'
      'h ${at(4)}\n'
      'h ${at(5)} 140\n',
    )!;

    expect(recording.fixes, hasLength(1));
    expect(recording.heartRates, [
      HeartRate(time: start.add(const Duration(seconds: 5)), bpm: 140),
    ]);
  });

  test('a file without its header, of a newer version or an activity this '
      "app doesn't know, is no recording", () {
    expect(readRecording(''), isNull);
    expect(readRecording('p ${at(1)} 525200000 134050000 450 -\n'), isNull);
    expect(
      readRecording('taygete-recording 2 running ${at(0)}\n'),
      isNull,
    );
    expect(
      readRecording('taygete-recording 1 skating ${at(0)}\n'),
      isNull,
    );
  });

  test('a recording just begun has no sample and was last seen as it '
      'started', () {
    final recording = readRecording(header)!;

    expect(recording.fixes, isEmpty);
    expect(recording.lastSampleAt, start);
  });

  test("the strap's state is read beside its heart rates (D27)", () {
    final recording = readRecording(
      '$header'
      'strap ${at(0)} connecting\n'
      'strap ${at(3)} connected\n'
      'h ${at(4)} 128\n'
      'strap ${at(9)} lost\n'
      'strap ${at(9)} sideways\n',
    )!;

    DateTime time(int seconds) => start.add(Duration(seconds: seconds));
    expect(recording.straps, [
      LinkMark(time: time(0), state: LinkState.connecting),
      LinkMark(time: time(3), state: LinkState.connected),
      LinkMark(time: time(9), state: LinkState.lost),
    ]);
    expect(recording.heartRates.single.bpm, 128);
  });

  test("the Loop's state is read beside the heart rates (D41)", () {
    final recording = readRecording(
      '$header'
      'loop ${at(0)} connecting\n'
      'loop ${at(2)} connected\n'
      'h ${at(3)} 120\n'
      'loop ${at(8)} lost\n',
    )!;

    DateTime time(int seconds) => start.add(Duration(seconds: seconds));
    expect(recording.loops, [
      LinkMark(time: time(0), state: LinkState.connecting),
      LinkMark(time: time(2), state: LinkState.connected),
      LinkMark(time: time(8), state: LinkState.lost),
    ]);
    expect(recording.straps, isEmpty);
    expect(recording.heartRates.single.bpm, 120);
  });

  test("the rower's frames and state are read (D28)", () {
    final recording = readRecording(
      '$header'
      'rower ${at(0)} connected\n'
      'r ${at(1)} 25.5 6 18 100\n'
      'r ${at(2)} - - 21 -\n',
    )!;

    DateTime time(int seconds) => start.add(Duration(seconds: seconds));
    expect(recording.rowers, [
      LinkMark(time: time(0), state: LinkState.connected),
    ]);
    expect(recording.rowing, [
      RowingSample(
        time: time(1),
        strokeRate: 25.5,
        strokes: 6,
        metres: 18,
        watts: 100,
      ),
      RowingSample(time: time(2), metres: 21),
    ]);
  });

  test("a plan run reads with its steps' starts and its end (D42); a step "
      'mark it cannot read is skipped', () {
    final recording = readRecording(
      '$header'
      'plan ${at(0)} {"schemaVersion":1,"name":"4 x 4","offTargetCues":true,'
      '"blocks":[{"repeat":2,"steps":[{"kind":"work","end":'
      '{"by":"time","seconds":240},"target":{"kind":"heartZone","low":4,'
      '"high":4}}]}]}\n'
      'step ${at(0)} 0\n'
      'step ${at(240)} 1\n'
      'step ${at(241)} soon\n'
      'step ${at(480)} done\n',
    )!;

    expect(
      recording.plan,
      PlanContent(
        name: '4 x 4',
        blocks: [
          PlanBlock(
            repeat: 2,
            steps: [
              PlanStep(
                kind: StepKind.work,
                end: const EndAfterTime(Duration(minutes: 4)),
                target: Target.zone(4),
              ),
            ],
          ),
        ],
      ),
    );
    expect(recording.planSteps, [
      StepMark(time: start, index: 0),
      StepMark(time: start.add(const Duration(seconds: 240)), index: 1),
      StepMark(time: start.add(const Duration(seconds: 480))),
    ]);
  });

  test('a recording without a plan has none', () {
    final recording = readRecording(
      '$header'
      'end ${at(5)}\n',
    )!;

    expect(recording.plan, isNull);
    expect(recording.planSteps, isEmpty);
  });

  test('a route followed reads with its guidance (D45); a mark it cannot '
      'read is skipped', () {
    const route = RouteContent(
      name: 'Park',
      profile: RouteProfile.run,
      waypoints: [LatLng(50, 10), LatLng(50.005, 10)],
      planned: RouteGeometry(
        points: [LatLng(50, 10), LatLng(50.005, 10)],
        distanceMetres: 556,
        hints: [TurnHint(index: 1, kind: TurnKind.left, metres: 0)],
      ),
    );
    final payload = base64Encode(encodeRoute(route).buffer.asUint8List());
    final recording = readRecording(
      '$header'
      'route ${at(0)} $payload\n'
      'guide ${at(1)} next 0\n'
      'guide ${at(2)} turn 0\n'
      'guide ${at(3)} off 60 90\n'
      'guide ${at(4)} off far\n'
      'guide ${at(5)} on\n'
      'guide ${at(6)} arrived\n'
      'guide ${at(7)} lost\n',
    )!;
    DateTime time(int seconds) => start.add(Duration(seconds: seconds));

    expect(recording.route, route);
    expect(recording.guidance, [
      GuideMark(time: time(1), kind: GuideKind.next),
      GuideMark(time: time(2), kind: GuideKind.turn),
      GuideMark(time: time(3), kind: GuideKind.off, metres: 60, bearing: 90),
      GuideMark(time: time(5), kind: GuideKind.on),
      GuideMark(time: time(6), kind: GuideKind.arrived),
    ]);
  });

  test('a recording without a route has none, nor guidance', () {
    final recording = readRecording(
      '$header'
      'route ${at(0)} not-base64!\n'
      'end ${at(5)}\n',
    )!;

    expect(recording.route, isNull);
    expect(recording.guidance, isEmpty);
  });
}
