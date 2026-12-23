import 'dart:typed_data';

import 'package:halkyone_enhydra_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';

/// The schema of a sitting's payload this app writes and reads.
const sittingSchemaVersion = 1;

/// [sitting] as its row's payload, before sealing.
ByteData encodeSitting(Sitting sitting) => encodeJson(sittingSchemaVersion, {
  'practiceId': ?sitting.practiceId,
  'startedAt': sitting.startedAt.toUtc().toIso8601String(),
  'offsetMinutes': sitting.offsetMinutes,
  'plannedSeconds': sitting.plannedSeconds,
  'satSeconds': sitting.satSeconds,
});

/// The sitting [payload] holds, opened; null for a newer schema or one it
/// can't read.
Sitting? decodeSitting(ByteData payload) => decodeJson(
  payload,
  version: sittingSchemaVersion,
  name: 'Sitting',
  read: (json) => Sitting(
    practiceId: json['practiceId'] as String?,
    startedAt: DateTime.parse(json['startedAt']! as String).toUtc(),
    offsetMinutes: json['offsetMinutes']! as int,
    plannedSeconds: json['plannedSeconds']! as int,
    satSeconds: json['satSeconds']! as int,
  ),
);
