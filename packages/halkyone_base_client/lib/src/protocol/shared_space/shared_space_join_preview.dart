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

/// What a link to join a shared space says before anyone joins (ADR 0044,
/// D39): what it holds and as whom, and who invites, never its content's
/// names, which are sealed.
abstract class SharedSpaceJoinPreview
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  SharedSpaceJoinPreview._({
    required this.kind,
    required this.role,
    required this.byEmail,
    this.inviterHandle,
    required this.inviterName,
    this.lapsesAt,
    required this.member,
  });

  factory SharedSpaceJoinPreview({
    required String kind,
    required _igsxp9el.SharedSpaceRole role,
    required bool byEmail,
    String? inviterHandle,
    required String inviterName,
    DateTime? lapsesAt,
    required bool member,
  }) = _SharedSpaceJoinPreviewImpl;

  factory SharedSpaceJoinPreview.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SharedSpaceJoinPreview(
      kind: jsonSerialization['kind'] as String,
      role: _igsxp9el.SharedSpaceRole.fromJson(
        (jsonSerialization['role'] as String),
      ),
      byEmail: _isc.BoolJsonExtension.fromJson(jsonSerialization['byEmail']),
      inviterHandle: jsonSerialization['inviterHandle'] as String?,
      inviterName: jsonSerialization['inviterName'] as String,
      lapsesAt: jsonSerialization['lapsesAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['lapsesAt']),
      member: _isc.BoolJsonExtension.fromJson(jsonSerialization['member']),
    );
  }

  /// What the space holds, in the host's words.
  String kind;

  /// The role joining gives.
  _igsxp9el.SharedSpaceRole role;

  /// Whether it is an invitation mailed to an address, which joining
  /// proves with a mailed code (D37); else the space's own link.
  bool byEmail;

  /// The handle of who invites: whoever mailed it, or the space's Owner
  /// for its link; null without a public profile.
  String? inviterHandle;

  /// Their display name; empty without one.
  String inviterName;

  /// When a mailed invitation lapses; null for a link.
  DateTime? lapsesAt;

  /// Whether the caller is a member already; false for nobody signed in.
  bool member;

  /// Returns a shallow copy of this [SharedSpaceJoinPreview]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SharedSpaceJoinPreview copyWith({
    String? kind,
    _igsxp9el.SharedSpaceRole? role,
    bool? byEmail,
    String? inviterHandle,
    String? inviterName,
    DateTime? lapsesAt = const _isc.$UndefinedDateTime(),
    bool? member,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceJoinPreview',
      'kind': kind,
      'role': role.toJson(),
      'byEmail': byEmail,
      if (inviterHandle != null) 'inviterHandle': inviterHandle,
      'inviterName': inviterName,
      if (lapsesAt != null) 'lapsesAt': lapsesAt?.toJson(),
      'member': member,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.SharedSpaceJoinPreview',
      'kind': kind,
      'role': role.toJson(),
      'byEmail': byEmail,
      if (inviterHandle != null) 'inviterHandle': inviterHandle,
      'inviterName': inviterName,
      if (lapsesAt != null) 'lapsesAt': lapsesAt?.toJson(),
      'member': member,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SharedSpaceJoinPreviewImpl extends SharedSpaceJoinPreview {
  _SharedSpaceJoinPreviewImpl({
    required String kind,
    required _igsxp9el.SharedSpaceRole role,
    required bool byEmail,
    String? inviterHandle,
    required String inviterName,
    DateTime? lapsesAt,
    required bool member,
  }) : super._(
         kind: kind,
         role: role,
         byEmail: byEmail,
         inviterHandle: inviterHandle,
         inviterName: inviterName,
         lapsesAt: lapsesAt,
         member: member,
       );

  /// Returns a shallow copy of this [SharedSpaceJoinPreview]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SharedSpaceJoinPreview copyWith({
    String? kind,
    _igsxp9el.SharedSpaceRole? role,
    bool? byEmail,
    Object? inviterHandle = _Undefined,
    String? inviterName,
    DateTime? lapsesAt = const _isc.$UndefinedDateTime(),
    bool? member,
  }) {
    return SharedSpaceJoinPreview(
      kind: kind ?? this.kind,
      role: role ?? this.role,
      byEmail: byEmail ?? this.byEmail,
      inviterHandle: inviterHandle is String?
          ? inviterHandle
          : this.inviterHandle,
      inviterName: inviterName ?? this.inviterName,
      lapsesAt: lapsesAt is _isc.UndefinedSentinel ? this.lapsesAt : lapsesAt,
      member: member ?? this.member,
    );
  }
}
