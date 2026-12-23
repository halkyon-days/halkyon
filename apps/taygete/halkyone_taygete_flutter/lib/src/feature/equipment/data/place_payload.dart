import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';

/// The schema of a place's payload this app writes and reads.
const placeSchemaVersion = 1;

/// [content] as its row's payload, before sealing (ADR 0034): UTF-8 JSON,
/// every weight in grams, what is counted by weight as `[grams, count]`
/// pairs, the heaviest first.
ByteData encodePlace(PlaceContent content) => ByteData.sublistView(
  Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'schemaVersion': placeSchemaVersion,
        'name': content.name,
        'items': [
          for (final item in content.items)
            {
              'kind': item.kind.name,
              'name': ?item.name,
              'count': item.count,
              'grams': ?item.grams,
              'gramsUpTo': ?item.gramsUpTo,
              if (item.weights.isNotEmpty)
                'weights': [
                  for (final grams
                      in item.weights.keys.toList()
                        ..sort((a, b) => b.compareTo(a)))
                    [grams, item.weights[grams]],
                ],
            },
        ],
      }),
    ),
  ),
);

/// The place [payload] holds, opened; null for one of a newer schema or
/// one it can't read. An item of a kind it doesn't know is left out, as is
/// a weight that isn't one.
PlaceContent? decodePlace(ByteData payload) {
  try {
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(payload)),
    ) as Map<String, Object?>;
    final version = json['schemaVersion']! as int;
    if (version > placeSchemaVersion) {
      log('A place of schema $version skipped', name: 'Place');
      return null;
    }
    return PlaceContent(
      name: json['name']! as String,
      items: [
        for (final item in json['items']! as List<Object?>)
          if (item case final Map<String, Object?> fields
              when EquipmentKind.values.asNameMap()[fields['kind']] != null)
            EquipmentItem(
              kind: EquipmentKind.values.byName(fields['kind']! as String),
              name: fields['name'] as String?,
              count: switch (fields['count']) {
                final int count when count > 0 => count,
                _ => 1,
              },
              grams: switch (fields['grams']) {
                final int grams when grams > 0 => grams,
                _ => null,
              },
              gramsUpTo: switch ((fields['grams'], fields['gramsUpTo'])) {
                (final int from, final int upTo) when upTo > from => upTo,
                _ => null,
              },
              weights: {
                for (final pair in fields['weights'] as List<Object?>? ?? [])
                  if (pair case [final int grams, final int count]
                      when grams > 0 && count > 0)
                    grams: count,
              },
            ),
      ],
    );
  } on Object catch (error) {
    log('A place not read: ${error.runtimeType}', name: 'Place');
    return null;
  }
}
