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
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// One JSON file of a release.
abstract class ReleaseItem
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ReleaseItem._({
    required this.path,
    required this.json,
  });

  factory ReleaseItem({
    required String path,
    required String json,
  }) = _ReleaseItemImpl;

  factory ReleaseItem.fromJson(Map<String, dynamic> jsonSerialization) {
    return ReleaseItem(
      path: jsonSerialization['path'] as String,
      json: jsonSerialization['json'] as String,
    );
  }

  /// Its path in the release.
  String path;

  /// Its content.
  String json;

  /// Returns a shallow copy of this [ReleaseItem]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ReleaseItem copyWith({
    String? path,
    String? json,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ReleaseItem',
      'path': path,
      'json': json,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ReleaseItem',
      'path': path,
      'json': json,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _ReleaseItemImpl extends ReleaseItem {
  _ReleaseItemImpl({
    required String path,
    required String json,
  }) : super._(
         path: path,
         json: json,
       );

  /// Returns a shallow copy of this [ReleaseItem]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ReleaseItem copyWith({
    String? path,
    String? json,
  }) {
    return ReleaseItem(
      path: path ?? this.path,
      json: json ?? this.json,
    );
  }
}
