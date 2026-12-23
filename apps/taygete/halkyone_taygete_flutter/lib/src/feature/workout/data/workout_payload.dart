import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/data/weather_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The schema of a workout's payload this app writes and reads.
const workoutSchemaVersion = 1;

/// [content] as its row's payload, before sealing: UTF-8 JSON, times in UTC
/// milliseconds; a plan's steps as a plan's payload writes them.
ByteData encodeWorkout(WorkoutContent content) => ByteData.sublistView(
  Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'schemaVersion': workoutSchemaVersion,
        'activity': content.activity.name,
        'startedAt': content.startedAt.toUtc().millisecondsSinceEpoch,
        'endedAt': content.endedAt.toUtc().millisecondsSinceEpoch,
        'name': ?content.name,
        'notes': ?content.notes,
        'distanceMetres': ?content.distanceMetres,
        'movingMs': ?content.movingTime?.inMilliseconds,
        if (content.origin case final origin?)
          'origin': {
            'app': origin.app,
            'appName': ?origin.appName,
            'sessionId': origin.sessionId,
          },
        if (content.plan case final plan?)
          'plan': {
            'name': plan.name,
            'maxHeartRate': ?plan.maxHeartRate,
            'laps': [
              for (final lap in plan.laps)
                {
                  'step': planStepJson(lap.step),
                  'round': lap.round,
                  'rounds': lap.rounds,
                  'startedAt': lap.startedAt.toUtc().millisecondsSinceEpoch,
                  'endedAt': lap.endedAt.toUtc().millisecondsSinceEpoch,
                  'movingMs': lap.movingTime.inMilliseconds,
                  'metres': ?lap.metres,
                },
            ],
          },
        // A strength workout's sets (ADR 0035, D6), within schema 1: an app
        // that doesn't know the activity skips the workout whole.
        if (content.strength case final strength?)
          'strength': workoutStrengthJson(strength),
        // The weather over it (ADR 0036, D3), within schema 1: an older app
        // leaves it out.
        if (content.weather case final weather?)
          'weather': workoutWeatherJson(weather),
      }),
    ),
  ),
);

/// The workout [payload] holds, opened; null for a blank one (a row being
/// deleted), one of a newer schema or an activity this app doesn't know, or
/// one it can't read.
WorkoutContent? decodeWorkout(ByteData payload) {
  if (payload.lengthInBytes == 0) {
    return null;
  }
  try {
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(payload)),
    ) as Map<String, Object?>;
    final version = json['schemaVersion']! as int;
    if (version > workoutSchemaVersion) {
      log('A workout of schema $version skipped', name: 'Workouts');
      return null;
    }
    final activity = Activity.values.asNameMap()[json['activity']];
    if (activity == null) {
      log(
        'A workout of activity ${json['activity']} skipped',
        name: 'Workouts',
      );
      return null;
    }
    DateTime time(String key) =>
        DateTime.fromMillisecondsSinceEpoch(json[key]! as int, isUtc: true);
    final movingMs = json['movingMs'] as int?;
    return WorkoutContent(
      activity: activity,
      startedAt: time('startedAt'),
      endedAt: time('endedAt'),
      name: json['name'] as String?,
      notes: json['notes'] as String?,
      distanceMetres: json['distanceMetres'] as int?,
      movingTime: movingMs == null ? null : Duration(milliseconds: movingMs),
      origin: switch (json['origin']) {
        {'app': final String app, 'sessionId': final String sessionId} &&
            final origin =>
          WorkoutOrigin(
            app: app,
            appName: origin['appName'] as String?,
            sessionId: sessionId,
          ),
        _ => null,
      },
      plan: switch (json['plan']) {
        {'name': final String name, 'laps': final List<Object?> laps} &&
            final plan =>
          WorkoutPlan(
            name: name,
            maxHeartRate: plan['maxHeartRate'] as int?,
            laps: [for (final lap in laps) ?_lapOf(lap)],
          ),
        _ => null,
      },
      strength: workoutStrengthOf(json['strength']),
      weather: workoutWeatherOf(json['weather']),
    );
  } on Object catch (error) {
    log('A workout not read: ${error.runtimeType}', name: 'Workouts');
    return null;
  }
}

/// The lap [json] holds; null for one it can't read, which is left out.
WorkoutLap? _lapOf(Object? json) => switch (json) {
  {
    'step': final Object step,
    'round': final int round,
    'rounds': final int rounds,
    'startedAt': final int startedAt,
    'endedAt': final int endedAt,
    'movingMs': final int movingMs,
  } =>
    switch (planStepOf(step)) {
      final step? => WorkoutLap(
        step: step,
        round: round,
        rounds: rounds,
        startedAt: DateTime.fromMillisecondsSinceEpoch(startedAt, isUtc: true),
        endedAt: DateTime.fromMillisecondsSinceEpoch(endedAt, isUtc: true),
        movingTime: Duration(milliseconds: movingMs),
        metres: json['metres'] as int?,
      ),
      null => null,
    },
  _ => null,
};
