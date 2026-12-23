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

/// A member of a shared space, or someone invited who hasn't joined yet,
/// as the space's members see them: by their public profile, never by
/// their account's ID.
abstract class SharedSpaceMemberInfo
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SharedSpaceMemberInfo._({
    required this.id,
    this.handle,
    required this.displayName,
    required this.role,
    this.joinedAt,
    required this.invited,
    required this.you,
    bool? byEmail,
    bool? agent,
    this.avatarUrl,
  }) : byEmail = byEmail ?? false,
       agent = agent ?? false;

  factory SharedSpaceMemberInfo({
    required _isc.UuidValue id,
    String? handle,
    required String displayName,
    required _igsxp9el.SharedSpaceRole role,
    DateTime? joinedAt,
    required bool invited,
    required bool you,
    bool? byEmail,
    bool? agent,
    String? avatarUrl,
  }) = _SharedSpaceMemberInfoImpl;

  factory SharedSpaceMemberInfo.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SharedSpaceMemberInfo(
      id: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      handle: jsonSerialization['handle'] as String?,
      displayName: jsonSerialization['displayName'] as String,
      role: _igsxp9el.SharedSpaceRole.fromJson(
        (jsonSerialization['role'] as String),
      ),
      joinedAt: jsonSerialization['joinedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['joinedAt']),
      invited: _isc.BoolJsonExtension.fromJson(jsonSerialization['invited']),
      you: _isc.BoolJsonExtension.fromJson(jsonSerialization['you']),
      byEmail: jsonSerialization['byEmail'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['byEmail']),
      agent: jsonSerialization['agent'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['agent']),
      avatarUrl: jsonSerialization['avatarUrl'] as String?,
    );
  }

  /// What names them in calls about the space: their membership, or the
  /// invitation while it waits.
  _isc.UuidValue id;

  /// Their handle; null without a public profile.
  String? handle;

  /// Their display name; empty without one.
  String displayName;

  _igsxp9el.SharedSpaceRole role;

  /// When they joined; null while invited.
  DateTime? joinedAt;

  /// Whether the invitation waits for them to join or decline (ADR
  /// 0049, D1).
  bool invited;

  /// Whether this is the caller.
  bool you;

  /// Whether this is an invitation mailed to an address (D38), which the
  /// space's members never see: neither handle nor name.
  bool byEmail;

  /// Whether it is an agent (ADR 0044, D6, D45), never the Owner.
  bool agent;

  /// Where their public profile's avatar is, a PNG; null for none (ADR
  /// 0049, D5).
  String? avatarUrl;

  /// Returns a shallow copy of this [SharedSpaceMemberInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SharedSpaceMemberInfo copyWith({
    _isc.UuidValue? id,
    String? handle,
    String? displayName,
    _igsxp9el.SharedSpaceRole? role,
    DateTime? joinedAt = const _isc.$UndefinedDateTime(),
    bool? invited,
    bool? you,
    bool? byEmail,
    bool? agent,
    String? avatarUrl,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceMemberInfo',
      'id': id.toJson(),
      if (handle != null) 'handle': handle,
      'displayName': displayName,
      'role': role.toJson(),
      if (joinedAt != null) 'joinedAt': joinedAt?.toJson(),
      'invited': invited,
      'you': you,
      'byEmail': byEmail,
      'agent': agent,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.SharedSpaceMemberInfo',
      'id': id.toJson(),
      if (handle != null) 'handle': handle,
      'displayName': displayName,
      'role': role.toJson(),
      if (joinedAt != null) 'joinedAt': joinedAt?.toJson(),
      'invited': invited,
      'you': you,
      'byEmail': byEmail,
      'agent': agent,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SharedSpaceMemberInfoImpl extends SharedSpaceMemberInfo {
  _SharedSpaceMemberInfoImpl({
    required _isc.UuidValue id,
    String? handle,
    required String displayName,
    required _igsxp9el.SharedSpaceRole role,
    DateTime? joinedAt,
    required bool invited,
    required bool you,
    bool? byEmail,
    bool? agent,
    String? avatarUrl,
  }) : super._(
         id: id,
         handle: handle,
         displayName: displayName,
         role: role,
         joinedAt: joinedAt,
         invited: invited,
         you: you,
         byEmail: byEmail,
         agent: agent,
         avatarUrl: avatarUrl,
       );

  /// Returns a shallow copy of this [SharedSpaceMemberInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SharedSpaceMemberInfo copyWith({
    _isc.UuidValue? id,
    Object? handle = _Undefined,
    String? displayName,
    _igsxp9el.SharedSpaceRole? role,
    DateTime? joinedAt = const _isc.$UndefinedDateTime(),
    bool? invited,
    bool? you,
    bool? byEmail,
    bool? agent,
    Object? avatarUrl = _Undefined,
  }) {
    return SharedSpaceMemberInfo(
      id: id ?? this.id,
      handle: handle is String? ? handle : this.handle,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      joinedAt: joinedAt is _isc.UndefinedSentinel ? this.joinedAt : joinedAt,
      invited: invited ?? this.invited,
      you: you ?? this.you,
      byEmail: byEmail ?? this.byEmail,
      agent: agent ?? this.agent,
      avatarUrl: avatarUrl is String? ? avatarUrl : this.avatarUrl,
    );
  }
}
