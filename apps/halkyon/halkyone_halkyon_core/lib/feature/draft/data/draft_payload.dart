import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';

// A draft's pack as its file holds it (Halkyon's ADR 0065, D4), UTF-8 JSON,
// schema 1: the shared `studyset` it is for, its new `items` by their paths
// below it, its `changes` ({kind, id, basedOn, payload?, container?,
// position?}) and its `removals` ({kind, id}). Sealed with the shared
// studyset's key where it is private, as any of its files.

/// The schema this app writes.
const draftSchemaVersion = 1;

/// A pack's media type, as its asset row names it.
const draftMediaType = 'application/vnd.halkyon.draft+json';

/// [pack] as its file holds it.
Uint8List encodeDraftPack(DraftPack pack) => utf8.encode(
  jsonEncode({
    'schemaVersion': draftSchemaVersion,
    'studyset': pack.studysetId,
    'items': pack.items,
    'changes': [
      for (final change in pack.changes)
        {
          'kind': change.kind.name,
          'id': change.id,
          'basedOn': [...change.basedOn],
          'payload': ?change.payload,
          'container': ?change.container,
          'position': ?change.position,
        },
    ],
    'removals': [
      for (final removal in pack.removals)
        {'kind': removal.kind.name, 'id': removal.id},
    ],
  }),
);

/// The pack [bytes] hold. Throws a [FormatException] for one this app
/// can't read whole: a newer schema, or an item, change or removal it
/// doesn't know, as a draft is taken whole or not at all (D7).
DraftPack decodeDraftPack(Uint8List bytes) {
  final json = switch (jsonDecode(utf8.decode(bytes))) {
    final Map<String, Object?> json => json,
    _ => throw const FormatException('Not a draft.'),
  };
  if (json
      case {
        'schemaVersion': final int schema,
        'studyset': final String studysetId,
      }
      when schema <= draftSchemaVersion) {
    DraftItemKind kindOf(Object? name) => switch (name) {
      final String name =>
        DraftItemKind.values.asNameMap()[name] ??
            (throw FormatException('A kind of item not known.', name)),
      _ => throw const FormatException('An item without its kind.'),
    };
    final pack = DraftPack(
      studysetId: studysetId,
      items: {
        for (final MapEntry(:key, :value) in _map(json['items']).entries)
          key: switch (value) {
            final Map<String, Object?> item => item,
            _ => throw FormatException('Not an item.', key),
          },
      },
      changes: [
        for (final change in _list(json['changes']))
          switch (change) {
            {
              'kind': final kind,
              'id': final String id,
              'basedOn': final List<Object?> basedOn,
            } =>
              DraftChange(
                kind: kindOf(kind),
                id: id,
                basedOn: _strings(basedOn),
                payload: switch (change['payload']) {
                  null => null,
                  final Map<String, Object?> payload => payload,
                  _ => throw const FormatException('Not a payload.'),
                },
                container: _optional(change['container']),
                position: _optional(change['position']),
              ),
            _ => throw const FormatException('Not a change.'),
          },
      ],
      removals: [
        for (final removal in _list(json['removals']))
          switch (removal) {
            {'kind': final kind, 'id': final String id} => DraftRemoval(
              kind: kindOf(kind),
              id: id,
            ),
            _ => throw const FormatException('Not a removal.'),
          },
      ],
    );
    // Every path names an item it knows.
    draftItemsOf(pack);
    return pack;
  }
  throw const FormatException('Not a draft this app reads.');
}

Map<String, Object?> _map(Object? json) => switch (json) {
  null => const {},
  final Map<String, Object?> map => map,
  _ => throw const FormatException('Not an object.'),
};

List<Object?> _list(Object? json) => switch (json) {
  null => const [],
  final List<Object?> list => list,
  _ => throw const FormatException('Not a list.'),
};

String? _optional(Object? json) => switch (json) {
  null => null,
  final String text => text,
  _ => throw const FormatException('Not text.'),
};

Set<String> _strings(List<Object?> json) => {
  for (final value in json)
    if (value case final String text)
      text
    else
      throw const FormatException('Not a revision.'),
};
