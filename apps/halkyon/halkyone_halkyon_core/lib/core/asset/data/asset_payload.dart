import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/content/payload.dart';

// A file's content as its synced asset row stores it (see core/content/payload);
// the hash, media type and size are columns of their own.
//
// Schema 1 holds the name the file came with.
// Schema 2 adds, for a file of a private studyset (ADR 0019), `plain`: the
// SHA-256 of the file before it was sealed, which the row's own hash, of
// the sealed file, doesn't tell; it lives only in this payload, sealed too.

/// The schema this app writes for a readable file.
const assetSchemaVersion = 1;

/// The newest schema this app reads.
const _newestAssetSchema = 2;

/// What a file's payload holds.
typedef AssetFileInfo = ({String fileName, String? plainSha256});

/// Encodes a file's [fileName] into its payload; for a sealed file also the
/// SHA-256 of what was sealed ([plainSha256]).
ByteData encodeAssetPayload({
  required String fileName,
  String? plainSha256,
}) => plainSha256 == null
    ? encodePayload(assetSchemaVersion, {'fileName': fileName})
    : encodePayload(2, {'fileName': fileName, 'plain': plainSha256});

/// Decodes a file's payload into the name it came with.
///
/// Throws a [FormatException] for anything else, including content written
/// by a newer app version in a schema this one doesn't know.
String decodeAssetPayload(ByteData payload) =>
    decodeAssetInfo(payload).fileName;

/// Decodes a file's payload: the name it came with, and for a sealed file
/// the SHA-256 of what was sealed.
///
/// Throws a [FormatException] as [decodeAssetPayload] does.
AssetFileInfo decodeAssetInfo(ByteData payload) {
  final json = decodePayload(payload, newestSchema: _newestAssetSchema);
  if (json case {'fileName': final String fileName}) {
    return (
      fileName: fileName,
      plainSha256: switch (json['plain']) {
        final String plain => plain,
        _ => null,
      },
    );
  }
  throw const FormatException('Not a file payload.');
}
