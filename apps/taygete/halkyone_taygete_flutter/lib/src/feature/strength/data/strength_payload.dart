import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise_catalogue.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_done.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';

/// The schema of a strength plan's payload this app writes and reads.
const strengthPlanSchemaVersion = 1;

/// [exercise] as JSON: whole, the catalogue's too, so that an app that
/// doesn't know its id yet can still do it.
Map<String, Object?> exerciseJson(Exercise exercise) => {
  'id': ?exercise.id,
  'name': ?exercise.name,
  if (exercise.needs.isNotEmpty)
    'needs': [for (final need in exercise.needs) need.name],
  'load': exercise.load.name,
  'pattern': exercise.pattern.name,
  if (exercise.timed) 'timed': true,
};

/// The exercise [json] holds: the catalogue's as this app knows it, else as
/// written; null where it can't be read. A need this app doesn't know is
/// left out.
Exercise? exerciseOf(Object? json) {
  if (json is! Map<String, Object?>) {
    return null;
  }
  if (json['id'] case final String id) {
    if (catalogued(id) case final known?) {
      return known;
    }
  }
  final load = ExerciseLoad.values.asNameMap()[json['load']];
  final pattern = MovementPattern.values.asNameMap()[json['pattern']];
  final id = json['id'] as String?;
  final name = json['name'] as String?;
  if (load == null || pattern == null || (id == null && name == null)) {
    return null;
  }
  return Exercise(
    id: id,
    name: name,
    needs: [
      for (final need in json['needs'] as List<Object?>? ?? const [])
        ?ExerciseNeed.values.asNameMap()[need],
    ],
    load: load,
    pattern: pattern,
    timed: json['timed'] == true,
  );
}

int? _positive(Object? value) => value is int && value > 0 ? value : null;

/// [content] as its row's payload, before sealing (ADR 0035, D5): UTF-8
/// JSON, rests in seconds, weights in grams.
ByteData encodeStrengthPlan(StrengthPlanContent content) =>
    ByteData.sublistView(
      Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'schemaVersion': strengthPlanSchemaVersion,
            'name': content.name,
            'blocks': [
              for (final block in content.blocks)
                {
                  'restS': block.rest.inSeconds,
                  if (block.restBetween > Duration.zero)
                    'restBetweenS': block.restBetween.inSeconds,
                  'exercises': [
                    for (final planned in block.exercises)
                      {
                        'exercise': exerciseJson(planned.exercise),
                        'sets': [
                          for (final set in planned.sets)
                            {
                              'reps': ?set.reps,
                              'seconds': ?set.seconds,
                              'grams': ?set.grams,
                            },
                        ],
                      },
                  ],
                },
            ],
          }),
        ),
      ),
    );

/// The strength plan [payload] holds, opened; null for one of a newer
/// schema or one it can't read. An exercise it can't read is left out with
/// its sets, and a block left without any.
StrengthPlanContent? decodeStrengthPlan(ByteData payload) {
  if (payload.lengthInBytes == 0) {
    return null;
  }
  try {
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(payload)),
    ) as Map<String, Object?>;
    final version = json['schemaVersion']! as int;
    if (version > strengthPlanSchemaVersion) {
      log('A strength plan of schema $version skipped', name: 'Strength');
      return null;
    }
    return StrengthPlanContent(
      name: json['name']! as String,
      blocks: [
        for (final block in json['blocks']! as List<Object?>)
          if (block case final Map<String, Object?> block)
            if (_exercisesOf(block['exercises']) case final exercises
                when exercises.isNotEmpty)
              StrengthBlock(
                exercises: exercises,
                rest: Duration(seconds: _positive(block['restS']) ?? 0),
                restBetween: Duration(
                  seconds: _positive(block['restBetweenS']) ?? 0,
                ),
              ),
      ],
    );
  } on Object catch (error) {
    log('A strength plan not read: ${error.runtimeType}', name: 'Strength');
    return null;
  }
}

List<PlannedExercise> _exercisesOf(Object? json) => [
  for (final planned in json is List<Object?> ? json : const <Object?>[])
    if (planned case {
      'exercise': final Object exercise,
      'sets': final List<Object?> sets,
    })
      if (exerciseOf(exercise) case final exercise?)
        PlannedExercise(
          exercise: exercise,
          sets: [
            for (final set in sets)
              if (set case final Map<String, Object?> set)
                StrengthSet(
                  reps: _positive(set['reps']),
                  seconds: _positive(set['seconds']),
                  grams: _positive(set['grams']),
                ),
          ],
        ),
];

/// [strength] as JSON, as a workout's payload keeps it.
Map<String, Object?> workoutStrengthJson(WorkoutStrength strength) => {
  'planName': ?strength.planName,
  'placeName': ?strength.placeName,
  'sets': [for (final set in strength.sets) doneSetJson(set)],
};

/// [set] as JSON, its time in UTC milliseconds.
Map<String, Object?> doneSetJson(DoneSet set) => {
  'exercise': exerciseJson(set.exercise),
  'reps': ?set.reps,
  'seconds': ?set.seconds,
  'grams': ?set.grams,
  'at': set.doneAt.toUtc().millisecondsSinceEpoch,
};

/// The set [json] holds; null where it can't be read.
DoneSet? doneSetOf(Object? json) => switch (json) {
  {'exercise': final Object exercise, 'at': final int at} &&
      final Map<String, Object?> set =>
    switch (exerciseOf(exercise)) {
      final exercise? => DoneSet(
        exercise: exercise,
        reps: _positive(set['reps']),
        seconds: _positive(set['seconds']),
        grams: _positive(set['grams']),
        doneAt: DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
      ),
      null => null,
    },
  _ => null,
};

/// What a strength workout's [json] holds; a set it can't read left out.
WorkoutStrength? workoutStrengthOf(Object? json) => switch (json) {
  {'sets': final List<Object?> sets} && final Map<String, Object?> strength =>
    WorkoutStrength(
      planName: strength['planName'] as String?,
      placeName: strength['placeName'] as String?,
      sets: [for (final set in sets) ?doneSetOf(set)],
    ),
  _ => null,
};
