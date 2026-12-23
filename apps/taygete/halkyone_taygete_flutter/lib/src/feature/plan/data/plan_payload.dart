import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The schema of a plan's payload this app writes and reads.
const planSchemaVersion = 1;

/// [content] as its row's payload, before sealing: UTF-8 JSON, a step's end
/// as `{by: time, seconds}`, `{by: distance, metres}` or `{by: lap}`.
ByteData encodePlan(PlanContent content) => ByteData.sublistView(
  Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'schemaVersion': planSchemaVersion,
        'name': content.name,
        'activity': ?content.activity?.name,
        'offTargetCues': content.offTargetCues,
        'blocks': [
          for (final block in content.blocks)
            {
              'repeat': block.repeat,
              'steps': [for (final step in block.steps) planStepJson(step)],
            },
        ],
      }),
    ),
  ),
);

/// [step] as JSON, as a plan's payload and the recorder take it.
Map<String, Object?> planStepJson(PlanStep step) => {
  'kind': step.kind.name,
  'end': switch (step.end) {
    EndAfterTime(:final time) => {'by': 'time', 'seconds': time.inSeconds},
    EndAfterDistance(:final metres) => {'by': 'distance', 'metres': metres},
    EndWithLap() => {'by': 'lap'},
  },
  if (step.target case final target?)
    'target': {
      'kind': target.kind.name,
      'low': target.low,
      'high': target.high,
    },
};

/// The plan [payload] holds, opened; null for one of a newer schema or one
/// it can't read. A step it can't read is left out; a target it doesn't
/// know is none.
PlanContent? decodePlan(ByteData payload) {
  try {
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(payload)),
    ) as Map<String, Object?>;
    final version = json['schemaVersion']! as int;
    if (version > planSchemaVersion) {
      log('A plan of schema $version skipped', name: 'Plan');
      return null;
    }
    return PlanContent(
      name: json['name']! as String,
      activity: Activity.values.asNameMap()[json['activity']],
      offTargetCues: json['offTargetCues'] as bool? ?? true,
      blocks: [
        for (final block in json['blocks']! as List<Object?>)
          if (block
              case {
                'repeat': final int repeat,
                'steps': final List<Object?> steps,
              }
              when repeat > 0)
            PlanBlock(
              repeat: repeat,
              steps: [for (final step in steps) ?planStepOf(step)],
            ),
      ],
    );
  } on Object catch (error) {
    log('A plan not read: ${error.runtimeType}', name: 'Plan');
    return null;
  }
}

/// The step [json] holds, as [planStepJson] writes it; null where it can't
/// read it.
PlanStep? planStepOf(Object? json) {
  if (json is! Map<String, Object?>) {
    return null;
  }
  final kind = StepKind.values.asNameMap()[json['kind']];
  final end = switch (json['end']) {
    {'by': 'time', 'seconds': final int seconds} when seconds > 0 =>
      EndAfterTime(Duration(seconds: seconds)),
    {'by': 'distance', 'metres': final int metres} when metres > 0 =>
      EndAfterDistance(metres),
    {'by': 'lap'} => const EndWithLap(),
    _ => null,
  };
  if (kind == null || end == null) {
    return null;
  }
  return PlanStep(
    kind: kind,
    end: end,
    target: switch (json['target']) {
      {
        'kind': final String name,
        'low': final num low,
        'high': final num high,
      }
          when TargetKind.values.asNameMap()[name] != null =>
        Target(
          TargetKind.values.byName(name),
          low.toDouble(),
          high.toDouble(),
        ),
      _ => null,
    },
  );
}
