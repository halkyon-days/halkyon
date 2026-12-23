import 'dart:convert';
import 'dart:typed_data';

// The content payload of synced rows: UTF-8 JSON with a `schemaVersion`. A new
// content field raises the version instead of migrating a synced table, which
// would lock older app versions out of syncing (ADR 0002, rule 3).

/// The payload deleted content keeps, blanked before it is deleted (ADR 0002,
/// rule 2).
final redactedPayload = ByteData(0);

/// [json] as a payload in [schemaVersion].
ByteData encodePayload(int schemaVersion, Map<String, Object?> json) =>
    ByteData.sublistView(
      utf8.encode(jsonEncode({'schemaVersion': schemaVersion, ...json})),
    );

/// The JSON in [payload], its `schemaVersion` included.
///
/// Throws a [FormatException] for anything else, including a schema newer
/// than [newestSchema]: content written by a newer app version.
Map<String, Object?> decodePayload(
  ByteData payload, {
  required int newestSchema,
}) {
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(Uint8List.sublistView(payload)));
  } on FormatException {
    throw const FormatException('Not a content payload.');
  }
  if (json case {'schemaVersion': final int version}) {
    if (version > newestSchema) {
      throw FormatException(
        'Content in schema $version, but this app only knows schemas up to '
        '$newestSchema.',
      );
    }
    return json as Map<String, Object?>;
  }
  throw const FormatException('Not a content payload.');
}
