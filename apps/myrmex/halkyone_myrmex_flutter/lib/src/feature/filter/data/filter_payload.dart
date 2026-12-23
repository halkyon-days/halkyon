import 'dart:typed_data';

import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/filter/model/saved_filter.dart';
import 'package:halkyone_ui/halkyone_ui.dart';

/// The schema of a filter's payload this app writes and reads.
const filterSchemaVersion = 1;

/// [content] as its row's payload, before sealing.
ByteData encodeFilter(FilterContent content) =>
    encodeJson(filterSchemaVersion, {
      'name': content.name,
      'query': content.query,
      'description': ?writeNote(content.description),
      'color': ?content.color?.name,
      if (content.favorite) 'favorite': true,
      'position': content.position,
    });

/// The filter [payload] holds, opened; null for one it can't read.
FilterContent? decodeFilter(ByteData payload) => decodeJson(
  payload,
  version: filterSchemaVersion,
  name: 'Filter',
  read: (json) => FilterContent(
    name: json['name']! as String,
    query: json['query']! as String,
    description: readNote(json['description']),
    color: PaletteColor.byName(json['color'] as String?),
    favorite: json['favorite'] as bool? ?? false,
    position: (json['position'] as num?)?.toDouble() ?? 0,
  ),
);
