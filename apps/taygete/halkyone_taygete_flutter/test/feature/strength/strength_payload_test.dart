import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_session_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise_catalogue.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_done.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_session.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_payload.dart';

import 'strength_fixtures.dart';

ByteData _bytes(Object json) =>
    ByteData.sublistView(Uint8List.fromList(utf8.encode(jsonEncode(json))));

const sandbag = Exercise(
  name: 'Sandbag carry',
  load: ExerciseLoad.body,
  pattern: MovementPattern.carry,
  timed: true,
);

/// Strength plans', workouts' and a session's JSON (ADR 0035, D3, D5, D6).
void main() {
  test("a plan reads back as written, the person's own exercise too", () {
    final mine = plan.copyWith(
      blocks: [
        ...plan.blocks,
        const StrengthBlock(
          exercises: [
            PlannedExercise(
              exercise: sandbag,
              sets: [StrengthSet(seconds: 60)],
            ),
          ],
          rest: Duration(minutes: 2),
        ),
      ],
    );
    expect(decodeStrengthPlan(encodeStrengthPlan(mine)), mine);
  });

  test("an exercise this app doesn't know by its id is done as written; "
      "one it can't read is left out with its sets, and a block left empty "
      'with it', () {
    final read = decodeStrengthPlan(
      _bytes({
        'schemaVersion': 1,
        'name': 'New',
        'blocks': [
          {
            'restS': 60,
            'exercises': [
              {
                'exercise': {
                  'id': 'zercherSquat',
                  'needs': ['barbell', 'sled'],
                  'load': 'barbell',
                  'pattern': 'squat',
                },
                'sets': [
                  {'reps': 5, 'grams': 60000},
                ],
              },
            ],
          },
          {
            'restS': 60,
            'exercises': [
              {
                'exercise': {'id': 'x', 'load': 'sled', 'pattern': 'squat'},
                'sets': [
                  {'reps': 5},
                ],
              },
            ],
          },
        ],
      }),
    );
    expect(
      read,
      const StrengthPlanContent(
        name: 'New',
        blocks: [
          StrengthBlock(
            exercises: [
              PlannedExercise(
                exercise: Exercise(
                  id: 'zercherSquat',
                  needs: [ExerciseNeed.barbell],
                  load: ExerciseLoad.barbell,
                  pattern: MovementPattern.squat,
                ),
                sets: [StrengthSet(reps: 5, grams: 60000)],
              ),
            ],
            rest: Duration(minutes: 1),
          ),
        ],
      ),
    );
  });

  test('a newer schema, and what is no plan, read as none', () {
    expect(
      decodeStrengthPlan(_bytes({'schemaVersion': 2, 'name': 'x'})),
      isNull,
    );
    expect(decodeStrengthPlan(_bytes([1])), isNull);
    expect(decodeStrengthPlan(ByteData(0)), isNull);
  });

  test('a strength workout keeps its sets within workout schema 1', () {
    final start = DateTime.utc(2026, 11, 2, 18);
    final workout = StrengthSession(plan: plan, startedAt: start)
        .withDone(
          DoneSet(
            exercise: catalogued('backSquat')!,
            reps: 5,
            grams: 60000,
            doneAt: start.add(const Duration(minutes: 1)),
          ),
          start,
        )
        .toWorkout(start.add(const Duration(minutes: 30)));
    final payload = encodeWorkout(workout);
    expect(
      (jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>)['schemaVersion'],
      1,
    );
    expect(decodeWorkout(payload), workout);
  });

  test('a session under way reads back whole, and one naming a set its plan '
      "doesn't have reads as none", () {
    final start = DateTime.utc(2026, 11, 2, 18);
    final session =
        StrengthSession(plan: plan, placeName: 'Home', startedAt: start)
            .withDone(
              DoneSet(
                exercise: catalogued('backSquat')!,
                reps: 5,
                grams: 60000,
                doneAt: start,
              ),
              start,
            )
            .withSkipped()
            .withSwap(1, 1, catalogued('pikePushUp')!);
    final json = jsonDecode(jsonEncode(sessionJson(session)));
    expect(sessionOf(json), session);

    (json as Map<String, Object?>)['skipped'] = [
      [7, 0, 0],
    ];
    expect(sessionOf(json), isNull);
  });

  test('the store keeps the session until it is cleared', () async {
    final store = StrengthSessionStore();
    final session = StrengthSession(
      plan: plan,
      startedAt: DateTime.utc(2026, 11, 2),
    );
    expect(store.read(), isNull);
    await store.write(session);
    expect(store.read(), session);
    await store.clear();
    expect(store.read(), isNull);
  });
}
