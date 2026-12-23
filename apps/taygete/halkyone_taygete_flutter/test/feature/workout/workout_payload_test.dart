import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

void main() {
  final run = WorkoutContent(
    activity: Activity.running,
    startedAt: DateTime.utc(2026, 10, 28, 7, 30),
    endedAt: DateTime.utc(2026, 10, 28, 8, 12, 5),
    name: 'Along the river',
    notes: 'Windy.',
    distanceMetres: 8240,
    movingTime: const Duration(minutes: 40, seconds: 12),
  );

  test('a workout comes back as it was written', () {
    expect(decodeWorkout(encodeWorkout(run)), run);
    const minimal = Activity.indoorRowing;
    final row = WorkoutContent(
      activity: minimal,
      startedAt: run.startedAt,
      endedAt: run.endedAt,
    );
    expect(decodeWorkout(encodeWorkout(row)), row);
  });

  test('its JSON names the activity and keeps times in UTC milliseconds', () {
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(encodeWorkout(run))),
    ) as Map<String, Object?>;

    expect(json['schemaVersion'], 1);
    expect(json['activity'], 'running');
    expect(json['startedAt'], run.startedAt.millisecondsSinceEpoch);
    expect(json['movingMs'], 2412000);
  });

  test("a workout of a newer schema, an activity this app doesn't know or a "
      'blank payload is skipped', () {
    ByteData of(Map<String, Object?> json) =>
        ByteData.sublistView(Uint8List.fromList(utf8.encode(jsonEncode(json))));

    expect(
      decodeWorkout(
        of({
          'schemaVersion': 2,
          'activity': 'running',
          'startedAt': 0,
          'endedAt': 0,
        }),
      ),
      isNull,
    );
    expect(
      decodeWorkout(
        of({
          'schemaVersion': 1,
          'activity': 'swimming',
          'startedAt': 0,
          'endedAt': 0,
        }),
      ),
      isNull,
    );
    expect(decodeWorkout(ByteData(0)), isNull);
  });

  test('an imported workout keeps the app it came from, and its name and '
      'notes edited', () {
    final imported = WorkoutContent(
      activity: Activity.indoorRowing,
      startedAt: run.startedAt,
      endedAt: run.endedAt,
      origin: const WorkoutOrigin(
        app: 'com.vescape.christopeit',
        appName: 'Christopeit Connect',
        sessionId: 'hc-1',
      ),
    );

    expect(decodeWorkout(encodeWorkout(imported)), imported);
    expect(imported.withText(name: 'Intervals').origin, imported.origin);
  });

  test('a workout run with a plan keeps its name, its highest heart rate and '
      'its steps as run (D43)', () {
    final intervals = WorkoutContent(
      activity: Activity.running,
      startedAt: run.startedAt,
      endedAt: run.endedAt,
      plan: WorkoutPlan(
        name: '4×4',
        maxHeartRate: 190,
        laps: [
          WorkoutLap(
            step: PlanStep(
              kind: StepKind.work,
              end: const EndAfterTime(Duration(minutes: 4)),
              target: Target.zone(4),
            ),
            rounds: 4,
            startedAt: run.startedAt,
            endedAt: run.startedAt.add(const Duration(minutes: 4, seconds: 9)),
            movingTime: const Duration(minutes: 4),
            metres: 1012,
          ),
          WorkoutLap(
            step: const PlanStep(kind: StepKind.recovery, end: EndWithLap()),
            rounds: 4,
            startedAt: run.startedAt.add(
              const Duration(minutes: 4, seconds: 9),
            ),
            endedAt: run.endedAt,
            movingTime: const Duration(minutes: 3),
          ),
        ],
      ),
    );

    expect(decodeWorkout(encodeWorkout(intervals)), intervals);
    expect(intervals.withText(name: 'Hard').plan, intervals.plan);
  });

  test("a lap it can't read is left out, the rest kept", () {
    final json = jsonDecode(
      utf8.decode(
        Uint8List.sublistView(
          encodeWorkout(
            WorkoutContent(
              activity: Activity.running,
              startedAt: run.startedAt,
              endedAt: run.endedAt,
              plan: WorkoutPlan(
                name: 'Laps',
                laps: [
                  WorkoutLap(
                    step: const PlanStep(
                      kind: StepKind.work,
                      end: EndWithLap(),
                    ),
                    startedAt: run.startedAt,
                    endedAt: run.endedAt,
                    movingTime: const Duration(minutes: 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ) as Map<String, Object?>;
    final plan = json['plan']! as Map<String, Object?>;
    plan['laps'] = [
      {
        'step': {'kind': 'sprint'},
      },
      ...plan['laps']! as List<Object?>,
    ];

    final read = decodeWorkout(
      ByteData.sublistView(utf8.encode(jsonEncode(json))),
    )!;

    expect(read.plan?.laps, hasLength(1));
  });
}
