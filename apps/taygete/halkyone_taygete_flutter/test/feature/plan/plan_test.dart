import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// Interval plans (ADR 0030, D42): steps in repeat blocks, each ending after
/// a time, a distance or a lap tap, and aiming at a target.
void main() {
  final fourByFour = PlanContent(
    name: '4×4',
    activity: Activity.running,
    blocks: [
      const PlanBlock(
        steps: [
          PlanStep(
            kind: StepKind.warmUp,
            end: EndAfterTime(Duration(minutes: 10)),
          ),
        ],
      ),
      PlanBlock(
        repeat: 4,
        steps: [
          PlanStep(
            kind: StepKind.work,
            end: const EndAfterTime(Duration(minutes: 4)),
            target: Target.zone(4),
          ),
          const PlanStep(
            kind: StepKind.recovery,
            end: EndAfterDistance(400),
            target: Target(TargetKind.pace, 330, 390),
          ),
        ],
      ),
      const PlanBlock(
        steps: [PlanStep(kind: StepKind.coolDown, end: EndWithLap())],
      ),
    ],
  );

  ByteData bytes(Object json) =>
      ByteData.sublistView(Uint8List.fromList(utf8.encode(jsonEncode(json))));

  test("a plan's rounds are spelled out in the order they run", () {
    final run = fourByFour.run;

    expect(run, hasLength(10));
    expect(run.first.step.kind, StepKind.warmUp);
    expect(
      [for (final s in run.skip(1).take(8)) s.round],
      [
        1, 1, 2, 2, 3, 3, 4, 4, //
      ],
    );
    expect(run.last.step.end, const EndWithLap());
    expect(fourByFour.timed, const Duration(minutes: 26));
    expect(fourByFour.metres, 1600);
  });

  test('the zones are 50–60 % up to 90–100 % of the highest rate', () {
    expect(heartZone(1, 190), (low: 95, high: 114));
    expect(heartZone(4, 190), (low: 152, high: 171));
    expect(heartZone(5, 190), (low: 171, high: 190));
  });

  test('a plan sealed reads back as it was', () {
    expect(decodePlan(encodePlan(fourByFour)), fourByFour);
  });

  test('a plan of a newer schema, or none, is not read', () {
    expect(
      decodePlan(
        bytes({'schemaVersion': 2, 'name': 'x', 'blocks': <Object>[]}),
      ),
      isNull,
    );
    expect(decodePlan(bytes({'name': 'x'})), isNull);
  });

  test('a step it cannot read is left out, a target it does not know is '
      'none', () {
    final plan = decodePlan(
      bytes({
        'schemaVersion': 1,
        'name': 'odd',
        'blocks': [
          {
            'repeat': 2,
            'steps': [
              {
                'kind': 'work',
                'end': {'by': 'time', 'seconds': 30},
                'target': {'kind': 'lactate', 'low': 1, 'high': 2},
              },
              {
                'kind': 'sprint',
                'end': {'by': 'lap'},
              },
              {
                'kind': 'recovery',
                'end': {'by': 'time', 'seconds': 0},
              },
            ],
          },
          {'repeat': 0, 'steps': <Object>[]},
        ],
      }),
    )!;

    expect(plan.blocks, [
      const PlanBlock(
        repeat: 2,
        steps: [
          PlanStep(
            kind: StepKind.work,
            end: EndAfterTime(Duration(seconds: 30)),
          ),
        ],
      ),
    ]);
    expect(plan.offTargetCues, isTrue);
    expect(plan.activity, isNull);
  });
}
