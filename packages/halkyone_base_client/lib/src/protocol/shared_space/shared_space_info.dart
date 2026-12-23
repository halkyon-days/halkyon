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

import '../shared_space/shared_space_role.dart' as _igsxp9el;

/// A shared space as its member sees it.
abstract class SharedSpaceInfo
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SharedSpaceInfo._({
    required this.id,
    required this.kind,
    required this.role,
    required this.createdAt,
    bool? isNew,
    this.sharedBy,
  }) : isNew = isNew ?? false;

  factory SharedSpaceInfo({
    required _isc.UuidValue id,
    required String kind,
    required _igsxp9el.SharedSpaceRole role,
    required DateTime createdAt,
    bool? isNew,
    String? sharedBy,
  }) = _SharedSpaceInfoImpl;

  factory SharedSpaceInfo.fromJson(Map<String, dynamic> jsonSerialization) {
    return SharedSpaceInfo(
      id: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      kind: jsonSerialization['kind'] as String,
      role: _igsxp9el.SharedSpaceRole.fromJson(
        (jsonSerialization['role'] as String),
      ),
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      isNew: jsonSerialization['isNew'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['isNew']),
      sharedBy: jsonSerialization['sharedBy'] as String?,
    );
  }

  /// The sync engine's space.
  _isc.UuidValue id;

  /// What it holds, in the host's words.
  String kind;

  /// The caller's role in it.
  _igsxp9el.SharedSpaceRole role;

  DateTime createdAt;

  /// Whether the caller hasn't seen it since someone else made them a
  /// member (D40).
  bool isNew;

  /// The handle of whoever made the caller a member, while it [isNew];
  /// null without a public profile, or otherwise.
  String? sharedBy;

  /// Returns a shallow copy of this [SharedSpaceInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SharedSpaceInfo copyWith({
    _isc.UuidValue? id,
    String? kind,
    _igsxp9el.SharedSpaceRole? role,
    DateTime? createdAt,
    bool? isNew,
    String? sharedBy,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceInfo',
      'id': id.toJson(),
      'kind': kind,
      'role': role.toJson(),
      'createdAt': createdAt.toJson(),
      'isNew': isNew,
      if (sharedBy != null) 'sharedBy': sharedBy,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.SharedSpaceInfo',
      'id': id.toJson(),
      'kind': kind,
      'role': role.toJson(),
      'createdAt': createdAt.toJson(),
      'isNew': isNew,
      if (sharedBy != null) 'sharedBy': sharedBy,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SharedSpaceInfoImpl extends SharedSpaceInfo {
  _SharedSpaceInfoImpl({
    required _isc.UuidValue id,
    required String kind,
    required _igsxp9el.SharedSpaceRole role,
    required DateTime createdAt,
    bool? isNew,
    String? sharedBy,
  }) : super._(
         id: id,
         kind: kind,
         role: role,
         createdAt: createdAt,
         isNew: isNew,
         sharedBy: sharedBy,
       );

  /// Returns a shallow copy of this [SharedSpaceInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SharedSpaceInfo copyWith({
    _isc.UuidValue? id,
    String? kind,
    _igsxp9el.SharedSpaceRole? role,
    DateTime? createdAt,
    bool? isNew,
    Object? sharedBy = _Undefined,
  }) {
    return SharedSpaceInfo(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      isNew: isNew ?? this.isNew,
      sharedBy: sharedBy is String? ? sharedBy : this.sharedBy,
    );
  }
}
