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

/// Someone in a thread, as their public profile shows them.
abstract class FeedbackPerson
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FeedbackPerson._({
    required this.handle,
    required this.displayName,
    this.avatarUrl,
    this.agentOf,
  });

  factory FeedbackPerson({
    required String handle,
    required String displayName,
    String? avatarUrl,
    String? agentOf,
  }) = _FeedbackPersonImpl;

  factory FeedbackPerson.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedbackPerson(
      handle: jsonSerialization['handle'] as String,
      displayName: jsonSerialization['displayName'] as String,
      avatarUrl: jsonSerialization['avatarUrl'] as String?,
      agentOf: jsonSerialization['agentOf'] as String?,
    );
  }

  String handle;

  String displayName;

  String? avatarUrl;

  /// For an agent (Halkyon's ADR 0044, D45), its owner's handle; null for a
  /// person. What the agent suggests is marked as a language model's once
  /// taken (the developer's, 18 Nov 2026).
  String? agentOf;

  /// Returns a shallow copy of this [FeedbackPerson]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedbackPerson copyWith({
    String? handle,
    String? displayName,
    String? avatarUrl,
    String? agentOf,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedbackPerson',
      'handle': handle,
      'displayName': displayName,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      if (agentOf != null) 'agentOf': agentOf,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedbackPerson',
      'handle': handle,
      'displayName': displayName,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      if (agentOf != null) 'agentOf': agentOf,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedbackPersonImpl extends FeedbackPerson {
  _FeedbackPersonImpl({
    required String handle,
    required String displayName,
    String? avatarUrl,
    String? agentOf,
  }) : super._(
         handle: handle,
         displayName: displayName,
         avatarUrl: avatarUrl,
         agentOf: agentOf,
       );

  /// Returns a shallow copy of this [FeedbackPerson]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedbackPerson copyWith({
    String? handle,
    String? displayName,
    Object? avatarUrl = _Undefined,
    Object? agentOf = _Undefined,
  }) {
    return FeedbackPerson(
      handle: handle ?? this.handle,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl is String? ? avatarUrl : this.avatarUrl,
      agentOf: agentOf is String? ? agentOf : this.agentOf,
    );
  }
}
