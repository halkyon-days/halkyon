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

/// An invitation by @handle as the person it waits for sees it (ADR 0049,
/// D1): for them, or for their agent (D4), to join or decline. It names no
/// studyset: before joining they hold no key to read its title (D7).
abstract class SharedSpaceInvitationInfo
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SharedSpaceInvitationInfo._({
    required this.id,
    required this.space,
    required this.kind,
    required this.role,
    this.invitedBy,
    required this.inviterName,
    required this.invitedAt,
    this.agent,
  });

  factory SharedSpaceInvitationInfo({
    required _isc.UuidValue id,
    required _isc.UuidValue space,
    required String kind,
    required _igsxp9el.SharedSpaceRole role,
    String? invitedBy,
    required String inviterName,
    required DateTime invitedAt,
    String? agent,
  }) = _SharedSpaceInvitationInfoImpl;

  factory SharedSpaceInvitationInfo.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SharedSpaceInvitationInfo(
      id: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      space: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['space']),
      kind: jsonSerialization['kind'] as String,
      role: _igsxp9el.SharedSpaceRole.fromJson(
        (jsonSerialization['role'] as String),
      ),
      invitedBy: jsonSerialization['invitedBy'] as String?,
      inviterName: jsonSerialization['inviterName'] as String,
      invitedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['invitedAt'],
      ),
      agent: jsonSerialization['agent'] as String?,
    );
  }

  /// What names it in `join` and `decline`.
  _isc.UuidValue id;

  /// The space it invites to.
  _isc.UuidValue space;

  /// What the space holds, in the host's words (`studyset`).
  String kind;

  /// The role joining gives.
  _igsxp9el.SharedSpaceRole role;

  /// The inviter's handle; null without a public profile.
  String? invitedBy;

  /// The inviter's display name; empty without one.
  String inviterName;

  DateTime invitedAt;

  /// The handle of the caller's agent it invites, where it invites one
  /// (D4); null where it invites the caller.
  String? agent;

  /// Returns a shallow copy of this [SharedSpaceInvitationInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SharedSpaceInvitationInfo copyWith({
    _isc.UuidValue? id,
    _isc.UuidValue? space,
    String? kind,
    _igsxp9el.SharedSpaceRole? role,
    String? invitedBy,
    String? inviterName,
    DateTime? invitedAt,
    String? agent,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceInvitationInfo',
      'id': id.toJson(),
      'space': space.toJson(),
      'kind': kind,
      'role': role.toJson(),
      if (invitedBy != null) 'invitedBy': invitedBy,
      'inviterName': inviterName,
      'invitedAt': invitedAt.toJson(),
      if (agent != null) 'agent': agent,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.SharedSpaceInvitationInfo',
      'id': id.toJson(),
      'space': space.toJson(),
      'kind': kind,
      'role': role.toJson(),
      if (invitedBy != null) 'invitedBy': invitedBy,
      'inviterName': inviterName,
      'invitedAt': invitedAt.toJson(),
      if (agent != null) 'agent': agent,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SharedSpaceInvitationInfoImpl extends SharedSpaceInvitationInfo {
  _SharedSpaceInvitationInfoImpl({
    required _isc.UuidValue id,
    required _isc.UuidValue space,
    required String kind,
    required _igsxp9el.SharedSpaceRole role,
    String? invitedBy,
    required String inviterName,
    required DateTime invitedAt,
    String? agent,
  }) : super._(
         id: id,
         space: space,
         kind: kind,
         role: role,
         invitedBy: invitedBy,
         inviterName: inviterName,
         invitedAt: invitedAt,
         agent: agent,
       );

  /// Returns a shallow copy of this [SharedSpaceInvitationInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SharedSpaceInvitationInfo copyWith({
    _isc.UuidValue? id,
    _isc.UuidValue? space,
    String? kind,
    _igsxp9el.SharedSpaceRole? role,
    Object? invitedBy = _Undefined,
    String? inviterName,
    DateTime? invitedAt,
    Object? agent = _Undefined,
  }) {
    return SharedSpaceInvitationInfo(
      id: id ?? this.id,
      space: space ?? this.space,
      kind: kind ?? this.kind,
      role: role ?? this.role,
      invitedBy: invitedBy is String? ? invitedBy : this.invitedBy,
      inviterName: inviterName ?? this.inviterName,
      invitedAt: invitedAt ?? this.invitedAt,
      agent: agent is String? ? agent : this.agent,
    );
  }
}
