import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';

// A tag's content as its synced row stores it (see core/content/payload).
//
// Schema 1 holds the name and the colour; schema 2 adds `origin` (decided
// 2026-10-13): `jellyfin` for a tag the app made for where words were met on
// Jellyfin, written only for such a tag, so older apps still read the
// others; and since 2026-10-16 `jellyfin`, what such a tag stands for
// (`ids`, `part`), within schema 2 all the same: a deliberate exception to
// ADR 0002's rule 3, as raising the schema would hide every new Jellyfin tag
// from apps that read schema 2, while an app that rewrites the tag only
// drops it, and the tag is found by its name again.

/// The newest schema this app writes.
const tagSchemaVersion = 2;

/// Encodes a tag's [content] into its payload, the name as a [tidyTagName].
///
/// A tag made [fromJellyfin] is written in schema 2, any other in schema 1.
ByteData encodeTagPayload(
  TagContent content, {
  bool fromJellyfin = false,

  /// What a tag made for Jellyfin stands for.
  JellyfinTagId? jellyfinId,
}) => encodePayload(fromJellyfin ? 2 : 1, {
  'name': tidyTagName(content.name),
  'color': content.colorName,
  if (fromJellyfin) 'origin': 'jellyfin',
  if (jellyfinId != null && fromJellyfin)
    'jellyfin': {
      'ids': jellyfinId.ids,
      'part': ?jellyfinId.part,
    },
});

/// What the tag in [payload] stands for, made for Jellyfin; null for a tag
/// that doesn't say, and for anything it can't read.
JellyfinTagId? tagPayloadJellyfinId(ByteData payload) {
  try {
    return switch (decodePayload(
      payload,
      newestSchema: tagSchemaVersion,
    )['jellyfin']) {
      {'ids': final Map<String, Object?> ids} && final Map<String, Object?> json
          when ids.isNotEmpty =>
        JellyfinTagId(
          ids: {
            for (final MapEntry(:key, :value) in ids.entries)
              if (value is String && value.isNotEmpty) key: value,
          },
          part: switch (json['part']) {
            final String part => part,
            _ => null,
          },
        ),
      _ => null,
    };
  } on FormatException {
    return null;
  }
}

/// Whether the tag in [payload] was made for where words were met on
/// Jellyfin; false for anything it can't read.
bool tagPayloadFromJellyfin(ByteData payload) {
  try {
    return decodePayload(payload, newestSchema: tagSchemaVersion)['origin'] ==
        'jellyfin';
  } on FormatException {
    return false;
  }
}

/// Decodes a tag's payload, the name as a [tidyTagName] whoever wrote it.
/// Names from before tags kept their case are in lowercase.
///
/// Throws a [FormatException] for anything else, including content written
/// by a newer app version in a schema this one doesn't know.
TagContent decodeTagPayload(ByteData payload) {
  final json = decodePayload(payload, newestSchema: tagSchemaVersion);
  if (json case {'name': final String name, 'color': final String color}) {
    final tidy = tidyTagName(name);
    if (tidy.isNotEmpty) {
      return (name: tidy, colorName: color);
    }
  }
  throw const FormatException('Not a tag payload.');
}
