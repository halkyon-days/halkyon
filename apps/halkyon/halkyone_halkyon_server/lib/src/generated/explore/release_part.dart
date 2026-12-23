/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:halkyone_halkyon_server/src/generated/protocol.dart'
    as _ig104ati;
import 'package:serverpod/serverpod.dart' as _is;

import '../explore/release_item.dart' as _i335gjz4;

/// A part of a release's content (decided 2026-10-16): a large release, a
/// language's thousands of words, is given out in parts, each well within
/// a request's time on a phone. Its JSON files from where asked, in the
/// order of their paths, how many the release holds, and the files their
/// content names.
abstract class ReleasePart
    implements _is.SerializableModel, _is.ProtocolSerialization {
  ReleasePart._({
    required this.publicId,
    required this.version,
    required this.total,
    required this.items,
    required this.files,
  });

  factory ReleasePart({
    required _is.UuidValue publicId,
    required int version,
    required int total,
    required List<_i335gjz4.ReleaseItem> items,
    required List<String> files,
  }) = _ReleasePartImpl;

  factory ReleasePart.fromJson(Map<String, dynamic> jsonSerialization) {
    return ReleasePart(
      publicId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['publicId'],
      ),
      version: jsonSerialization['version'] as int,
      total: jsonSerialization['total'] as int,
      items: _ig104ati.Protocol().deserialize<List<_i335gjz4.ReleaseItem>>(
        jsonSerialization['items'],
      ),
      files: _ig104ati.Protocol().deserialize<List<String>>(
        jsonSerialization['files'],
      ),
    );
  }

  _is.UuidValue publicId;

  int version;

  /// How many JSON files the release holds in all.
  int total;

  /// The JSON files of this part, in the order of their paths.
  List<_i335gjz4.ReleaseItem> items;

  /// The files the content names, by SHA-256: `files.json` describes them.
  List<String> files;

  /// Returns a shallow copy of this [ReleasePart]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ReleasePart copyWith({
    _is.UuidValue? publicId,
    int? version,
    int? total,
    List<_i335gjz4.ReleaseItem>? items,
    List<String>? files,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ReleasePart',
      'publicId': publicId.toJson(),
      'version': version,
      'total': total,
      'items': items.toJson(valueToJson: (v) => v.toJson()),
      'files': files.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ReleasePart',
      'publicId': publicId.toJson(),
      'version': version,
      'total': total,
      'items': items.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'files': files.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _ReleasePartImpl extends ReleasePart {
  _ReleasePartImpl({
    required _is.UuidValue publicId,
    required int version,
    required int total,
    required List<_i335gjz4.ReleaseItem> items,
    required List<String> files,
  }) : super._(
         publicId: publicId,
         version: version,
         total: total,
         items: items,
         files: files,
       );

  /// Returns a shallow copy of this [ReleasePart]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ReleasePart copyWith({
    _is.UuidValue? publicId,
    int? version,
    int? total,
    List<_i335gjz4.ReleaseItem>? items,
    List<String>? files,
  }) {
    return ReleasePart(
      publicId: publicId ?? this.publicId,
      version: version ?? this.version,
      total: total ?? this.total,
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
      files: files ?? this.files.map((e0) => e0).toList(),
    );
  }
}
