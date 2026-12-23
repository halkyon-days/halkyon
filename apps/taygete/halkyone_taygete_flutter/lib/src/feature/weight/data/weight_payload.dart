import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/weight/model/weight.dart';

/// The schema of a weight's payload this app writes and reads.
const weightSchemaVersion = 1;

/// [content] as its row's payload, before sealing (ADR 0030, D64): UTF-8
/// JSON, the weight in grams, its time in UTC.
ByteData encodeWeight(WeightContent content) => ByteData.sublistView(
  Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'schemaVersion': weightSchemaVersion,
        'at': content.at.toUtc().toIso8601String(),
        'grams': (content.kilograms * 1000).round(),
        if (content.source != WeightSource.own) 'source': content.source.name,
        'healthId': ?content.healthId,
        'app': ?content.app,
      }),
    ),
  ),
);

/// The weight [payload] holds, opened; null for one of a newer schema or
/// one it can't read.
WeightContent? decodeWeight(ByteData payload) {
  try {
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(payload)),
    ) as Map<String, Object?>;
    final version = json['schemaVersion']! as int;
    if (version > weightSchemaVersion) {
      log('A weight of schema $version skipped', name: 'Weight');
      return null;
    }
    final grams = json['grams']! as int;
    if (grams <= 0) {
      return null;
    }
    return WeightContent(
      at: DateTime.parse(json['at']! as String).toUtc(),
      kilograms: grams / 1000,
      source: switch (json['source']) {
        final String name =>
          WeightSource.values.asNameMap()[name] ?? WeightSource.own,
        _ => WeightSource.own,
      },
      healthId: json['healthId'] as String?,
      app: json['app'] as String?,
    );
  } on Object catch (error) {
    log('A weight not read: ${error.runtimeType}', name: 'Weight');
    return null;
  }
}
