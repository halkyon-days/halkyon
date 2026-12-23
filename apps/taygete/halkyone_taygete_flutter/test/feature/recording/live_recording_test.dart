import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/live_recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/live_recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

/// What the recording screen shows as it records (ADR 0030, D21).
void main() {
  final start = DateTime.utc(2026, 10, 28, 7, 30);
  DateTime at(int seconds) => start.add(Duration(seconds: seconds));
  Fix north(int seconds, int metres, {int accuracyCm = 500}) => Fix(
    time: at(seconds),
    latE7: (metres * 89.932).round(),
    lonE7: 0,
    accuracyCm: accuracyCm,
  );

  test('before a fix precise enough it waits for GPS, the clock running '
      'from Start', () {
    final live = liveOf(
      Recording(
        activity: Activity.running,
        startedAt: start,
        fixes: [north(3, 0, accuracyCm: 4500)],
      ),
      at(10),
    );

    expect(live.waitingForGps, isTrue);
    expect(live.accuracyMetres, 45);
    expect(live.movingTime, const Duration(seconds: 10));
    expect(live.distanceMetres, 0);
    expect(live.pace, isNull);
  });

  test('a minute without any fix, from Start or since the last, says GPS is '
      'silent (D65); a row never', () {
    Recording run(List<Fix> fixes) =>
        Recording(activity: Activity.walking, startedAt: start, fixes: fixes);

    expect(liveOf(run([]), at(59)).gpsSilent, isFalse);
    expect(liveOf(run([]), at(60)).gpsSilent, isTrue);
    expect(liveOf(run([north(30, 0)]), at(89)).gpsSilent, isFalse);
    expect(liveOf(run([north(30, 0)]), at(90)).gpsSilent, isTrue);
    expect(
      liveOf(
        Recording(activity: Activity.indoorRowing, startedAt: start),
        at(600),
      ).gpsSilent,
      isFalse,
    );
  });

  test('moving, it shows the distance and the pace of the last 30 seconds', () {
    final live = liveOf(
      Recording(
        activity: Activity.running,
        startedAt: start,
        fixes: [
          north(0, 0),
          // Slow at first, then 100 m in 30 s: 5:00/km.
          north(60, 100),
          north(70, 133),
          north(100, 233),
        ],
      ),
      at(100),
    );

    expect(live.waitingForGps, isFalse);
    expect(live.accuracyMetres, 5);
    expect(live.distanceMetres, 233);
    expect(live.pace!.inSeconds, closeTo(300, 2));
    expect(live.kmh, closeTo(12, 0.1));
  });

  test('paused, it says whether Taygete paused by itself, and the pause '
      "isn't moving time", () {
    final auto = liveOf(
      Recording(
        activity: Activity.cycling,
        startedAt: start,
        fixes: [north(0, 0), north(10, 100)],
        pauses: [PauseMark(time: at(20), auto: true)],
      ),
      at(50),
    );
    final byHand = liveOf(
      Recording(
        activity: Activity.cycling,
        startedAt: start,
        pauses: [
          PauseMark(time: at(5), auto: true),
          PauseMark(time: at(6), paused: false),
          PauseMark(time: at(20)),
        ],
      ),
      at(50),
    );

    expect(auto.paused, isTrue);
    expect(auto.autoPaused, isTrue);
    expect(auto.movingTime, const Duration(seconds: 20));
    expect(auto.pace, isNull);
    expect(byHand.paused, isTrue);
    expect(byHand.autoPaused, isFalse);
    expect(byHand.movingTime, const Duration(seconds: 19));
  });

  test('an activity without GPS never waits for it', () {
    final live = liveOf(
      Recording(activity: Activity.indoorRowing, startedAt: start),
      at(10),
    );

    expect(live.waitingForGps, isFalse);
    expect(live.distanceMetres, isNull);
  });

  group('with a strap (D27)', () {
    Recording withStrap(List<LinkMark> straps, List<HeartRate> rates) =>
        Recording(
          activity: Activity.running,
          startedAt: start,
          straps: straps,
          heartRates: rates,
        );

    test('connected, it shows the last heart rate while it is fresh', () {
      final recording = withStrap(
        [
          LinkMark(time: at(0), state: LinkState.connecting),
          LinkMark(time: at(2), state: LinkState.connected),
        ],
        [HeartRate(time: at(9), bpm: 131), HeartRate(time: at(10), bpm: 134)],
      );

      expect(liveOf(recording, at(11)).strap, LinkState.connected);
      expect(liveOf(recording, at(11)).bpm, 134);
      // Nothing for more than 5 s: no figure rather than an old one.
      expect(liveOf(recording, at(16)).bpm, isNull);
    });

    test('connecting or lost, it shows no heart rate', () {
      final connecting = withStrap([
        LinkMark(time: at(0), state: LinkState.connecting),
      ], const []);
      final lost = withStrap(
        [
          LinkMark(time: at(0), state: LinkState.connected),
          LinkMark(time: at(10), state: LinkState.lost),
        ],
        [HeartRate(time: at(10), bpm: 140)],
      );

      expect(liveOf(connecting, at(5)).strap, LinkState.connecting);
      expect(liveOf(connecting, at(5)).bpm, isNull);
      expect(liveOf(lost, at(10)).strap, LinkState.lost);
      expect(liveOf(lost, at(10)).bpm, isNull);
    });

    test('lost, the Loop sending gives the heart rate in its place (D41)', () {
      final recording = Recording(
        activity: Activity.running,
        startedAt: start,
        straps: [
          LinkMark(time: at(0), state: LinkState.connected),
          LinkMark(time: at(10), state: LinkState.lost),
        ],
        loops: [LinkMark(time: at(1), state: LinkState.connected)],
        heartRates: [HeartRate(time: at(12), bpm: 138)],
      );

      final live = liveOf(recording, at(13));
      expect(live.strap, LinkState.lost);
      expect(live.loop, LinkState.connected);
      expect(live.bpm, 138);
    });

    test('without one, it has no strap', () {
      final live = liveOf(withStrap(const [], const []), at(5));

      expect(live.strap, isNull);
      expect(live.bpm, isNull);
    });
  });

  group('on the rower (D28)', () {
    test('it shows the metres, the split per 500 m of the last 30 s, the '
        'stroke rate and the watts', () {
      final live = liveOf(
        Recording(
          activity: Activity.indoorRowing,
          startedAt: start,
          rowers: [LinkMark(time: at(0), state: LinkState.connected)],
          rowing: [
            RowingSample(time: at(0), metres: 0, strokes: 0),
            // Slow at first, then 100 m in 24 s: 2:00 a 500 m.
            RowingSample(time: at(60), metres: 150),
            RowingSample(time: at(70), metres: 192),
            RowingSample(
              time: at(84),
              metres: 250,
              strokeRate: 26,
              strokes: 30,
              watts: 203,
            ),
          ],
        ),
        at(85),
      );

      expect(live.rower, LinkState.connected);
      expect(live.distanceMetres, 250);
      expect(live.split!.inSeconds, closeTo(120, 2));
      expect(live.strokeRate, 26);
      expect(live.watts, 203);
      expect(live.waitingForGps, isFalse);
    });

    test('the stroke rate and the watts go once they are old', () {
      final live = liveOf(
        Recording(
          activity: Activity.indoorRowing,
          startedAt: start,
          rowing: [RowingSample(time: at(0), strokeRate: 26, watts: 200)],
        ),
        at(10),
      );

      expect(live.strokeRate, isNull);
      expect(live.watts, isNull);
    });
  });

  group('with a plan (D42)', () {
    const work = PlanStep(
      kind: StepKind.work,
      end: EndAfterTime(Duration(minutes: 1)),
    );
    const recovery = PlanStep(
      kind: StepKind.recovery,
      end: EndAfterDistance(200),
    );
    const cooldown = PlanStep(kind: StepKind.coolDown, end: EndWithLap());
    const plan = PlanContent(
      name: 'Short',
      blocks: [
        PlanBlock(steps: [work, recovery], repeat: 2),
        PlanBlock(steps: [cooldown]),
      ],
    );

    test('a timed step shows its moving time left, pauses left out, and '
        'the step after it', () {
      final live = liveOf(
        Recording(
          activity: Activity.running,
          startedAt: start,
          plan: plan,
          planSteps: [StepMark(time: at(0), index: 0)],
          pauses: [
            PauseMark(time: at(10)),
            PauseMark(time: at(20), paused: false),
          ],
        ),
        at(40),
      );

      expect(
        live.plan,
        const LivePlan(
          name: 'Short',
          step: (step: work, round: 1, rounds: 2),
          count: 5,
          timeLeft: Duration(seconds: 30),
          next: (step: recovery, round: 1, rounds: 2),
        ),
      );
    });

    test('a measured step shows the metres left since it started', () {
      final live = liveOf(
        Recording(
          activity: Activity.running,
          startedAt: start,
          plan: plan,
          fixes: [north(55, 0), north(60, 20), north(80, 120)],
          planSteps: [
            StepMark(time: at(0), index: 0),
            StepMark(time: at(60), index: 1),
          ],
        ),
        at(80),
      ).plan!;

      expect(live.index, 1);
      expect(live.metresLeft, 100);
      expect(live.timeLeft, isNull);
    });

    test('a step ending with a lap tap has nothing left to count, and the '
        'last has none after it', () {
      final live = liveOf(
        Recording(
          activity: Activity.running,
          startedAt: start,
          plan: plan,
          planSteps: [StepMark(time: at(300), index: 4)],
        ),
        at(320),
      ).plan!;

      expect(live.step, (step: cooldown, round: 1, rounds: 1));
      expect((live.timeLeft, live.metresLeft, live.next), (null, null, null));
    });

    test('done, it has no step; without a plan, or before its first step, '
        'there is none', () {
      Recording recording({
        PlanContent? plan,
        List<StepMark> steps = const [],
      }) => Recording(
        activity: Activity.running,
        startedAt: start,
        plan: plan,
        planSteps: steps,
      );

      expect(
        liveOf(
          recording(
            plan: plan,
            steps: [StepMark(time: at(400))],
          ),
          at(410),
        ).plan,
        const LivePlan(name: 'Short', index: 5, count: 5),
      );
      expect(liveOf(recording(plan: plan), at(1)).plan, isNull);
      expect(
        liveOf(recording(steps: [StepMark(time: at(0), index: 0)]), at(1)).plan,
        isNull,
      );
    });
  });

  group('following a route (D45)', () {
    const left = TurnHint(index: 1, kind: TurnKind.left, metres: 700);
    const right = TurnHint(index: 2, kind: TurnKind.right, metres: 0);
    const route = RouteContent(
      name: 'Park',
      profile: RouteProfile.run,
      waypoints: [LatLng(0, 0), LatLng(0.009, 0.009)],
      planned: RouteGeometry(
        // North for 1 km, then east.
        points: [LatLng(0, 0), LatLng(0.0089932, 0), LatLng(0.0089932, 0.009)],
        distanceMetres: 2000,
        hints: [left, right],
      ),
    );
    Recording following(List<GuideMark> guidance) => Recording(
      activity: Activity.running,
      startedAt: start,
      fixes: [north(0, 0), north(60, 300)],
      route: route,
      guidance: guidance,
    );

    test('it shows the next turn, how far it is as the crow flies, and the '
        'track so far with the heading', () {
      final live = liveOf(
        following([GuideMark(time: at(1), kind: GuideKind.next)]),
        at(60),
      );

      expect(
        live.route,
        const LiveRoute(route: route, next: left, metresToNext: 700),
      );
      expect(live.track, hasLength(2));
      expect(live.heading, closeTo(0, 0.5));
    });

    test('off the route, the way back shows until it rejoins; past the last '
        'turn none shows; at its end, it says so', () {
      final off = liveOf(
        following([
          GuideMark(time: at(1), kind: GuideKind.next),
          GuideMark(time: at(30), kind: GuideKind.off, metres: 80, bearing: 45),
        ]),
        at(60),
      ).route!;
      expect((off.offMetres, off.offBearing), (80, 45));

      final back = liveOf(
        following([
          GuideMark(time: at(30), kind: GuideKind.off, metres: 80, bearing: 45),
          GuideMark(time: at(50), kind: GuideKind.on),
          GuideMark(time: at(51), kind: GuideKind.next, index: 2),
          GuideMark(time: at(55), kind: GuideKind.arrived),
        ]),
        at(60),
      ).route!;
      expect(back.offMetres, isNull);
      expect(back.next, isNull);
      expect(back.arrived, isTrue);
    });

    test('without a route there is none, the track shown all the same', () {
      final live = liveOf(
        Recording(
          activity: Activity.running,
          startedAt: start,
          fixes: [north(0, 0), north(10, 50, accuracyCm: 5000), north(60, 300)],
        ),
        at(60),
      );

      expect(live.route, isNull);
      // The fix too imprecise to count is left out (D20).
      expect(live.track, hasLength(2));
    });
  });

  test("a ride's sensors give its cadence and watts while fresh (D49)", () {
    final ride = Recording(
      activity: Activity.cycling,
      startedAt: at(0),
      speedSensors: [LinkMark(time: at(0), state: LinkState.connected)],
      pedalling: [Reading(time: at(8), value: 88)],
      power: [Reading(time: at(9), value: 240)],
    );

    final live = liveOf(ride, at(10));
    expect(live.bikeSensors, isTrue);
    expect(live.cadence, 88);
    expect(live.watts, 240);
    final later = liveOf(ride, at(20));
    expect(later.cadence, isNull);
    expect(later.watts, isNull);
    expect(
      liveOf(
        Recording(activity: Activity.cycling, startedAt: at(0)),
        at(1),
      ).bikeSensors,
      isFalse,
    );
  });

  group('a ride indoors (D66)', () {
    test('waits for no GPS and warns of none, and shows no distance without '
        'a sensor', () {
      final live = liveOf(
        Recording(activity: Activity.indoorCycling, startedAt: at(0)),
        at(600),
      );
      expect(usesGps(Activity.indoorCycling), isFalse);
      expect(live.waitingForGps, isFalse);
      expect(live.gpsSilent, isFalse);
      expect(live.distanceMetres, isNull);
      expect(live.movingTime, const Duration(seconds: 600));
    });

    test("shows the distance a wheel's sensor gives", () {
      final live = liveOf(
        Recording(
          activity: Activity.indoorCycling,
          startedAt: at(0),
          speedSensors: [LinkMark(time: at(0), state: LinkState.connected)],
          wheelMm: 2000,
          wheel: [
            Reading(time: at(0), value: 0),
            Reading(time: at(100), value: 500),
          ],
        ),
        at(100),
      );
      expect(live.distanceMetres, 1000);
      expect(live.bikeSensors, isTrue);
    });
  });
}
