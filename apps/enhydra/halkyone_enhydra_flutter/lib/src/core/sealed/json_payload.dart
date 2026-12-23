import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

/// [json] as a row's payload, before sealing: UTF-8 JSON naming its
/// schema's [version] (ADR 0038, D7).
ByteData encodeJson(int version, Map<String, Object?> json) =>
    ByteData.sublistView(
      Uint8List.fromList(
        utf8.encode(jsonEncode({'schemaVersion': version, ...json})),
      ),
    );

/// What [read] makes of the JSON [payload] holds; null for a payload of a
/// schema newer than [version], one that is no JSON object, or one [read]
/// can't read (it throws), each logged under [name]: a row is never read
/// half.
T? decodeJson<T>(
  ByteData payload, {
  required int version,
  required String name,
  required T Function(Map<String, Object?> json) read,
}) {
  try {
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(payload)),
    ) as Map<String, Object?>;
    final schema = json['schemaVersion']! as int;
    if (schema > version) {
      log('A $name of schema $schema skipped', name: name);
      return null;
    }
    return read(json);
  } on Object catch (error) {
    log("A $name's payload not read: $error", name: name);
    return null;
  }
}
