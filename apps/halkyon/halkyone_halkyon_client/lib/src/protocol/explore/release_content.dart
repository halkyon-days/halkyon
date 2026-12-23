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
import 'package:halkyone_halkyon_client/src/protocol/protocol.dart'
    as _it1aqsy8;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../explore/release_item.dart' as _i335gjz4;

/// A release's content, to make a copy of or take into one: its files of
/// JSON by path, as the release holds them, and the files their content
/// names, each fetched on its own (`ExploreEndpoint.file`).
abstract class ReleaseContent
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ReleaseContent._({
    required this.publicId,
    required this.version,
    required this.items,
    required this.files,
  });

  factory ReleaseContent({
    required _isc.UuidValue publicId,
    required int version,
    required List<_i335gjz4.ReleaseItem> items,
    required List<String> files,
  }) = _ReleaseContentImpl;

  factory ReleaseContent.fromJson(Map<String, dynamic> jsonSerialization) {
    return ReleaseContent(
      publicId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['publicId'],
      ),
      version: jsonSerialization['version'] as int,
      items: _it1aqsy8.Protocol().deserialize<List<_i335gjz4.ReleaseItem>>(
        jsonSerialization['items'],
      ),
      files: _it1aqsy8.Protocol().deserialize<List<String>>(
        jsonSerialization['files'],
      ),
    );
  }

  _isc.UuidValue publicId;

  int version;

  /// Every JSON file of the release (`studyset.json`, `cards/<id>.json`, …).
  List<_i335gjz4.ReleaseItem> items;

  /// The files the content names, by SHA-256: `files.json` describes them.
  List<String> files;

  /// Returns a shallow copy of this [ReleaseContent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ReleaseContent copyWith({
    _isc.UuidValue? publicId,
    int? version,
    List<_i335gjz4.ReleaseItem>? items,
    List<String>? files,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ReleaseContent',
      'publicId': publicId.toJson(),
      'version': version,
      'items': items.toJson(valueToJson: (v) => v.toJson()),
      'files': files.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ReleaseContent',
      'publicId': publicId.toJson(),
      'version': version,
      'items': items.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'files': files.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _ReleaseContentImpl extends ReleaseContent {
  _ReleaseContentImpl({
    required _isc.UuidValue publicId,
    required int version,
    required List<_i335gjz4.ReleaseItem> items,
    required List<String> files,
  }) : super._(
         publicId: publicId,
         version: version,
         items: items,
         files: files,
       );

  /// Returns a shallow copy of this [ReleaseContent]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ReleaseContent copyWith({
    _isc.UuidValue? publicId,
    int? version,
    List<_i335gjz4.ReleaseItem>? items,
    List<String>? files,
  }) {
    return ReleaseContent(
      publicId: publicId ?? this.publicId,
      version: version ?? this.version,
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
      files: files ?? this.files.map((e0) => e0).toList(),
    );
  }
}
